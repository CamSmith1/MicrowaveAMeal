// Packs assets/images/*.png into Luau modules (src/shared/Images) so Rojo can sync the art.
// Format: 256-colour RGBA palette + PackBits run-length indices, both base64.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import sharp from "sharp";

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), "..");
const input = path.join(root, "assets", "images");
const output = path.join(root, "src", "shared", "Images");
const SOURCE_LIMIT = 199_000; // Studio refuses script sources of 200k characters
const NOT_IN_GAME = new Set(["game_icon", "thumbnail"]);

const maxSide = (name) =>
  name === "logo" ? 420 : name.startsWith("icon_") ? 128 : name.startsWith("tex_") || name.startsWith("poster_") ? 256 : name === "window_view" ? 320 : 192;

function quantise(rgba, count) {
  const pixels = new Map();
  for (let i = 0; i < rgba.length; i += 4) {
    const a = rgba[i + 3];
    // Transparent pixels borrow the outline colour so filtering leaves no pale fringe.
    const c = a < 8 ? [62, 34, 24, 0] : [rgba[i] & 0xfc, rgba[i + 1] & 0xfc, rgba[i + 2] & 0xfc, a > 247 ? 255 : a & 0xf0];
    const key = ((c[0] << 24) | (c[1] << 16) | (c[2] << 8) | c[3]) >>> 0;
    const hit = pixels.get(key);
    if (hit) hit.n++;
    else pixels.set(key, { c, n: 1 });
    rgba.key ??= new Uint32Array(rgba.length / 4);
    rgba.key[i / 4] = key;
  }
  // Median cut, always splitting the box with the most colour error.
  const measure = (items) => {
    const lo = [255, 255, 255, 255], hi = [0, 0, 0, 0];
    let n = 0;
    for (const { c, n: k } of items) {
      n += k;
      for (let j = 0; j < 4; j++) { lo[j] = Math.min(lo[j], c[j]); hi[j] = Math.max(hi[j], c[j]); }
    }
    let axis = 0;
    for (let j = 1; j < 4; j++) if (hi[j] - lo[j] > hi[axis] - lo[axis]) axis = j;
    return { items, n, axis, score: (hi[axis] - lo[axis]) * Math.sqrt(n) };
  };
  const boxes = [measure([...pixels.values()])];
  while (boxes.length < count) {
    boxes.sort((a, b) => b.score - a.score);
    const box = boxes[0];
    if (box.items.length < 2) break;
    box.items.sort((a, b) => a.c[box.axis] - b.c[box.axis]);
    let seen = 0, cut = 0;
    while (cut < box.items.length - 1 && seen < box.n / 2) seen += box.items[cut++].n;
    boxes.splice(0, 1, measure(box.items.slice(0, cut)), measure(box.items.slice(cut)));
  }
  const palette = Buffer.alloc(boxes.length * 4);
  boxes.forEach((box, index) => {
    for (let j = 0; j < 4; j++)
      palette[index * 4 + j] = Math.round(box.items.reduce((s, { c, n }) => s + c[j] * n, 0) / box.n);
    for (const item of box.items) item.index = index;
  });
  return { palette, indices: Uint8Array.from(rgba.key, (key) => pixels.get(key).index) };
}

function packBits(data) {
  const out = [];
  for (let i = 0; i < data.length; ) {
    let run = 1;
    while (run < 129 && i + run < data.length && data[i + run] === data[i]) run++;
    if (run >= 3) {
      out.push(run + 126, data[i]);
      i += run;
      continue;
    }
    const start = i;
    while (i < data.length && i - start < 128 && !(data[i] === data[i + 1] && data[i] === data[i + 2])) i++;
    out.push(i - start - 1, ...data.subarray(start, i));
  }
  return Buffer.from(out);
}

fs.rmSync(output, { recursive: true, force: true });
fs.mkdirSync(output, { recursive: true });
for (const file of fs.readdirSync(input).filter((f) => f.endsWith(".png"))) {
  const name = path.basename(file, ".png");
  if (NOT_IN_GAME.has(name)) continue;
  let side = maxSide(name);
  for (;;) {
    let image = sharp(path.join(input, file)).ensureAlpha();
    if (!name.startsWith("tex_")) image = sharp(await image.trim({ threshold: 8 }).png().toBuffer());
    const { data, info } = await image
      .resize(side, side, { fit: "inside" })
      .raw()
      .toBuffer({ resolveWithObject: true });
    const { palette, indices } = quantise(data, 256);
    const source =
      `-- Generated from assets/images/${file} by tools/pack-images.mjs\n` +
      `return {\n\tWidth = ${info.width},\n\tHeight = ${info.height},\n` +
      `\tPalette = "${palette.toString("base64")}",\n\tData = "${packBits(indices).toString("base64")}",\n}\n`;
    if (source.length > SOURCE_LIMIT) {
      side = Math.floor(side * 0.9);
      continue;
    }
    fs.writeFileSync(path.join(output, `${name}.luau`), source);
    console.log(`${name}: ${info.width}x${info.height}, ${Math.round(source.length / 1024)} KB`);
    break;
  }
}
