# Microwave a Meal

You stand in front of a microwave and wait for dinner. That is the game.

**Wait** (Heat) → **level up** (Flavour) → **Dinner Rush** (Tips) → **Mystery Meal** → **Overload** (rebirth), then back to your own kitchen, permanently stronger. At 1, 3, 6, 10, 15, 21, 28, 36 and 45 rebirths that kitchen turns into the next theme by itself, from Student Flat to Black Hole. Spare Tips go on kitchen upgrades (this run) or on Food Buddies and Aromas (forever).

## Open it in Roblox Studio

1. In this folder run `rojo serve` (port **34872**, the Rojo default; stop any other Rojo server first).
2. In Studio open a **new Baseplate** place, then Plugins → Rojo. Keep the default `localhost` and **34872**, and press Connect.
3. Press Play. The map is built when the game starts, so the place looks empty until then.

## Before publishing

- Set max players to **8** (one kitchen each; `KITCHEN_COUNT` in Config).
- The art is packed into scripts and drawn with `EditableImage`; published games need the **Allow Mesh / Image APIs** setting. Or upload `assets/images/*.png` and paste the ids into `src/shared/AssetIds.luau`. Without either, the game falls back to emoji.
- Game passes are off until you create them and paste their ids into `Config.Passes`.
- Saves use ProfileStore. Unpublished places keep progress in memory only; Studio uses a separate store from live players.
- `assets/images/game_icon.png` and `thumbnail.png` are for the store page.

## Tuning (all in `src/shared/Config.luau`)

- Players quit before the first Overload: lower `Density` for rebirth 0.
- Nobody runs the Dinner Rush: raise `MYSTERY_RUNS` from 3.5 to 5.
- Nobody spins: lower the `Machines` costs before touching odds.
- Late rebirths drag: lower the later `Density` values. Do not raise microwave multipliers.

## Where things are

| Path | What |
|---|---|
| `src/shared/Config.luau` | every number, formula and map position |
| `src/shared/Models/` | microwaves, kitchen themes, food, buddies and decor (made with Codex) |
| `assets/images/` | source art (made with Codex); run `npm run images` in `tools/` after changing it |
| `src/server/` | rules, map, saves, spins |
| `src/server/Libs/ProfileStore.luau` | third-party save library by loleris (MAD STUDIO) |
| `src/client/` | HUD, menus, microwaves, customers, buddies, explosions |
| `tests/run-playtest.ps1` | plays the whole loop in a separate Studio window with short timers |

## Sound

- Music: six bossa nova tracks by APMOfficial, from the library Roblox licenses for any experience. Change the list or volume in `src/client/Music.luau`. Players switch it on or off with the MUSIC button, and the choice is saved.
- Microwave (door, keypad, hum, sizzle, popping, ding, done beeps) and Overload: ProSoundEffects, listed with volumes in `src/client/Sounds.luau`.
- Footsteps: "Foot Stomp 1-7" by ProSoundEffects, same kind of licence. Volume and pitch per floor type are in `src/client/Footsteps.luau`.
