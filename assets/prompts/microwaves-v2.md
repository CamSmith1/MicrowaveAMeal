You are the 3D prop artist for the Roblox game "Microwave a Meal". Do not use tools or write files. Reply with ONLY one luau code block containing the complete file.

Below is the current Microwaves.luau. Rewrite it with the SAME module contract, helper style and geometry contract (hollow cavity, exactly one each of parts named Glass, Handle, Screen, Turntable, Lamp; same Screen position; food space clear; front faces -Z; no coplanar faces; 14-36 parts each), but these ten microwaves, in this order, each with an unmistakable silhouette and palette. Reuse the existing details where they fit.
 1 "Student Flat" - yellowed plastic, a dial with no numbers, a brown stain on top
 2 "Family Kitchen" - clean white, covered in colourful fridge magnets
 3 "Office Break Room" - grey box, yellow passive-aggressive sticky note
 4 "Petrol Station" - red, with a small cream pie-warmer box on the left side showing two pies
 5 "Restaurant" - stainless steel, visibly heavier and wider trim (still within 7.4 wide), chef's vents
 6 "Industrial" - yellow, hazard stripes, big bolts
 7 "Laboratory" - white and cyan, antenna with cyan cube on top
 8 "Nuclear" - olive, green neon glow, yellow/black trefoil disc on top
 9 "Plasma" - dark purple with pink neon, floating pink slabs/rings
 10 "Black Hole" - near-black, violet glow, black sphere and small floating cubes/debris

Current file:
--!strict

type Shape = "Block" | "Cylinder" | "Ball" | "Wedge"

type Part = {
	Name: string,
	Shape: Shape,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material,
	Transparency: number?,
}

type Model = {
	Name: string,
	Parts: { Part },
}

local list: { Model } = {}
local parts: { Part } = {}

local M = Enum.Material
local metal = M.Metal
local glow = M.Neon

local black = "171825"
local silver = "C2CBD6"
local ivory = "FFF0C7"
local gold = "FFB725"
local ice = "39F7FF"
local lime = "89FF38"

local function start(name: string)
	parts = {}
	table.insert(list, {
		Name = name,
		Parts = parts,
	})
end

-- Position, size, material, shape, Z rotation, Y rotation, transparency.
local function p(
	name: string,
	c: string,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	d: number,
	m: Enum.Material?,
	s: Shape?,
	roll: number?,
	yaw: number?,
	t: number?
)
	table.insert(parts, {
		Name = name,
		Shape = s or "Block",
		Size = Vector3.new(w, h, d),
		CFrame = CFrame.new(x, y, z)
			* CFrame.Angles(0, math.rad(yaw or 0), math.rad(roll or 0)),
		Color = Color3.fromHex(c),
		Material = m or M.SmoothPlastic,
		Transparency = t,
	})
end

local function disc(
	name: string,
	c: string,
	x: number,
	y: number,
	z: number,
	height: number,
	diameter: number,
	m: Enum.Material?
)
	p(name, c, x, y, z, height, diameter, diameter, m, "Cylinder", 90)
end

local function ball(
	name: string,
	c: string,
	x: number,
	y: number,
	z: number,
	diameter: number,
	m: Enum.Material?
)
	p(name, c, x, y, z, diameter, diameter, diameter, m, "Ball")
end

-- The cavity is centred at X = 0.6.
-- Turntable top is Y = 0.7.
-- Reserved food volume:
-- X = -0.6 to 1.8
-- Y = 0.7 to 2.4
-- Z = -1.2 to 1.2
local function shell(
	name: string,
	body: string,
	accent: string,
	m: Enum.Material?,
	light: string?
)
	start(name)

	-- Hollow enclosure.
	p("Base", body, 0, 0.25, 0, 6, 0.5, 4, m)
	p("Roof", body, 0, 3.4, 0, 6, 0.4, 4, m)
	p("Back", body, 0.6, 1.85, 1.82, 4.2, 2.7, 0.36, m)
	p("Wall", body, 2.85, 1.85, 0, 0.3, 2.7, 4, m)
	p("Console", body, -2.25, 1.85, 0, 1.5, 2.7, 4, m)

	-- Door and display.
	p("Glass", "95BCCD", 0.6, 1.85, -1.94, 4.2, 2.7, 0.12, M.Glass, nil, nil, nil, 0.55)
	p("Screen", "090F1B", -2.25, 2.66, -2.07, 1.38, 0.78, 0.14)

	-- Interior.
	disc("Turntable", silver, 0.6, 0.6, 0, 0.2, 2.6, metal)
	p("Lamp", light or ivory, 0.6, 3.12, 0, 1.2, 0.16, 0.46, glow)

	-- Door furniture.
	for i = -1, 1, 2 do
		p("Rail", accent, 0.6, 1.85 + i * 1.22, -2.08, 4.18, 0.26, 0.16, m)
		p("Mount", accent, -1.24, 1.85 + i * 0.77, -2.15, 0.24, 0.24, 0.3, m)
	end

	p("Handle", accent, -1.24, 1.85, -2.4, 0.2, 1.94, 0.2, m)
end

local function dial(c: string, diameter: number)
	p("Dial", c, -2.25, 1.4, -2.18, 0.36, diameter, diameter, metal, "Cylinder", 0, 90)
	p("Index", black, -2.32, 1.4 + diameter * 0.25, -2.4, 0.08, diameter * 0.33, 0.08, nil, nil, 20)
end

-- 1. Dorm Dinger
-- Yellowed plastic, battered corners and improvised repairs.

shell("Dorm Dinger", "BDA778", "796648")
dial("BDAD88", 0.7)

p("Dent", "87744D", 1.8, 3.39, -2.04, 0.68, 0.13, 0.08, nil, "Wedge", 8)
p("DentShadow", "69583F", 1.52, 3.34, -2.09, 0.23, 0.07, 0.06, nil, nil, -12)

for i = -1, 1, 2 do
	p("Tape", "BCB9A9", 2.69, 1.85 + i * 1.23, -2.22, 0.32, 1, 0.12, nil, nil, i * 27)
	p("Grime", "786034", i * 0.85, 0.21, -2.04, 0.32, 0.12, 0.08, nil, nil, i * 10)
end

p("Note", "FFE55E", 1.91, 2.55, -2.06, 0.69, 0.68, 0.12, nil, nil, -9)
p("Scribble", "83512A", 1.9, 2.59, -2.16, 0.48, 0.07, 0.08, nil, nil, -9)
p("Scribble", "83512A", 1.82, 2.44, -2.16, 0.29, 0.055, 0.08, nil, nil, -9)
p("Patch", "A69E84", -1.73, 3.65, 0.57, 0.58, 0.1, 1.74, nil, nil, 0, 19)
p("Rust", "8C5938", 3.045, 0.87, 0.94, 0.09, 0.42, 0.56, nil, nil, 8)

-- 2. Breakroom Beeper
-- Institutional white plastic and an excessive eighteen-key keypad.

shell("Breakroom Beeper", "ECEEF0", "858D99")

for i = -1, 1 do
	for j = 0, 5 do
		local keyColor = if j == 0
			then (if i == -1 then "72AC8B" else "ED705B")
			else silver

		p("Key", keyColor, -2.25 + i * 0.42, 0.66 + j * 0.276, -2.08, 0.34, 0.2, 0.16)
	end
end

for i = 0, 4 do
	p("Vent", black, 3.04, 2.95 - i * 0.27, 0, 0.08, 0.12, 2.7)
end

p("OfficeBadge", "76818D", 2.26, 0.65, -2.205, 0.55, 0.13, 0.09, metal)
p("StatusLED", "87E5A1", -2.25, 3.35, -2.05, 0.19, 0.09, 0.1, glow)

-- 3. Retro Rocket
-- Turquoise enamel, cream trim and swept rocket fins.

shell("Retro Rocket", "20B5AC", ivory, metal)
dial(ivory, 0.9)

for i = -1, 1, 2 do
	p("Fin", "29CEC1", i * 3.21, 2.59, 0.15, 0.42, 3.64, 3.4, metal, "Wedge")
	p("Chrome", silver, i * 3.47, 2.04, 0.49, 0.1, 0.18, 2.7, metal)
	ball("TailLight", "FF5543", i * 3.21, 4.22, 1.74, 0.5, glow)

	p("ChromeBumper", silver, 0, 1.8 + i * 1.57, -2.13, 6.16, 0.2, 0.2, metal, "Cylinder")
	p("SidePod", ivory, i * 3.19, 1.1, 0.07, 2.75, 0.48, 0.48, metal, "Cylinder", 0, 90)
	p("PodCap", silver, i * 3.19, 1.1, -1.37, 0.13, 0.52, 0.52, metal, "Cylinder", 0, 90)
end

p("HoodOrnament", silver, 0.6, 3.76, -0.46, 0.18, 0.32, 1.49, metal, "Wedge")
ball("OrnamentTip", ivory, 0.6, 3.86, -0.98, 0.27, metal)
p("CreamBand", ivory, 0, 3.65, 0.54, 5.87, 0.1, 0.39, metal)

-- 4. Chrome Crisper
-- Polished steel, oversized mechanical dial and industrial heat sinks.

shell("Chrome Crisper", "ABB6C4", silver, metal)
dial(silver, 1.28)

for i = -1, 1, 2 do
	p("Bumper", silver, 0, 1.8 + i * 1.57, -2.13, 6.16, 0.24, 0.24, metal, "Cylinder")

	for j = 0, 4 do
		p("HeatSink", "636B7B", i * 3.13, 1.86, j * 0.57 - 0.96, 0.26, 2.45, 0.23, metal)
	end
end

for j = -2, 2 do
	local angle = math.rad(j * 30)

	p(
		"DialTick",
		"394451",
		-2.25 + math.sin(angle) * 0.69,
		1.4 + math.cos(angle) * 0.69,
		-2.105,
		0.055,
		0.11,
		0.09,
		metal,
		nil,
		-j * 30
	)
end

p("SteelCrown", "E2E8EC", 0, 3.69, 0, 5.83, 0.18, 3.8, metal)
p("Inset", "798595", 0, 3.82, 0.23, 4.97, 0.08, 2.79, metal)
p("DialHub", "E8EDF1", -2.25, 1.4, -2.415, 0.11, 0.32, 0.32, metal, "Cylinder", 0, 90)

-- 5. Turbo Toaster
-- Racing red, twin stripes, quad exhausts and a rear spoiler.

shell("Turbo Toaster", "DA2432", black, metal)
dial("ED4938", 0.82)

for i = -1, 1, 2 do
	p("Stripe", ivory, i * 0.35, 3.64, 0, 0.42, 0.08, 4.12)
	p("FrontStripe", ivory, i * 0.35, 3.4, -2.05, 0.42, 0.4, 0.1)
	p("LowerStripe", ivory, i * 0.35, 0.25, -2.05, 0.42, 0.5, 0.1)
	p("Strut", black, i * 2, 3.95, 1.33, 0.19, 0.7, 0.32, metal)

	for j = 0, 1 do
		p("Pipe", silver, i * 3.22, 1 + j * 0.65, 0.45, 3, 0.54, 0.54, metal, "Cylinder", 0, 90)
		p("Bore", black, i * 3.22, 1 + j * 0.65, -1.1, 0.1, 0.39, 0.39, nil, "Cylinder", 0, 90)
	end

	p("WingEnd", "A41121", i * 3.43, 4.45, 1.33, 0.16, 0.58, 1.21, metal)
	p("AirIntake", black, i * 3.09, 2.65, 0.19, 0.18, 0.62, 1.81, metal)
end

p("Spoiler", "E72B38", 0, 4.43, 1.33, 6.95, 0.26, 0.91, metal)
p("SpoilerTrim", ivory, 0, 4.61, 1.33, 6.67, 0.1, 0.22, metal)
p("Ignition", "FFBA21", -2.25, 0.68, -2.1, 0.55, 0.2, 0.2, glow)

-- 6. Golden Nuker
-- Gold containment vessel, hazard tape and a stepped cooling tower.

shell("Golden Nuker", gold, black, metal)
dial(gold, 0.92)

disc("Tower", gold, 0.6, 4, 0, 0.8, 2.3, metal)
disc("Neck", "88602B", 0.6, 4.8, 0, 0.8, 1.7, metal)
disc("Rim", gold, 0.6, 5.34, 0, 0.28, 2.14, metal)
disc("SteamVent", black, 0.6, 5.52, 0, 0.08, 1.68)
disc("Reactor", "FFE85A", 0.6, 5.58, 0, 0.04, 1.21, glow)

for j = -3, 3 do
	p("Warning", gold, 0.6 + j * 0.54, 0.63, -2.21, 0.24, 0.29, 0.1, metal, nil, 30)
end

for i = -1, 1, 2 do
	p("Reinforcement", "C17A09", i * 3.12, 1.8, 0, 0.24, 3.52, 3.51, metal)
	p("GoldTrim", "FFE27A", i * 3.29, 1.8, 0, 0.1, 3.29, 0.37, metal)
	disc("CoolantTank", black, i * 2.16, 4.03, 0.58, 0.86, 0.85, metal)
	disc("TankCap", gold, i * 2.16, 4.54, 0.58, 0.16, 0.95, metal)
end

p("EmergencyButton", "FF391B", -2.25, 0.65, -2.13, 0.26, 0.41, 0.41, glow, "Cylinder", 0, 90)

-- 7. Plasma Plater
-- Twin exposed plasma coils and a violet energy chassis.

shell("Plasma Plater", "211A42", "AC46FF", metal, ice)
dial(ice, 0.84)

for i = -1, 1, 2 do
	disc("Core", "6630AB", i * 3.44, 2, 0, 3, 0.94, metal)

	for j = 0, 5 do
		local coilColor = if j % 2 == 0 then ice else "CA48FF"
		disc("Coil", coilColor, i * 3.44, 0.8 + j * 0.48, 0, 0.21, 1.18, glow)
	end

	disc("CoilCap", "332859", i * 3.44, 3.63, 0, 0.26, 1.05, metal)
	ball("Terminal", ice, i * 3.44, 3.94, 0, 0.48, glow)
	p("Conduit", "9C46FA", i * 2.68, 3.72, 0, 1.32, 0.24, 0.32, glow)
end

p("EnergyStrip", ice, 0.6, 0.64, -2.215, 3.7, 0.09, 0.11, glow)
p("EnergyStrip", "D24AFF", 0.6, 3.07, -2.215, 3.7, 0.09, 0.11, glow)
disc("Capacitor", "43256E", 0, 3.82, 0.52, 0.44, 1.29, metal)
disc("Charge", ice, 0, 4.1, 0.52, 0.12, 1.05, glow)

-- 8. Haunted Hummer
-- Crooked timber, bat ears, spectral eyes and a tooth-lined door.

shell("Haunted Hummer", "422639", "78504A", M.Wood, lime)
dial(lime, 0.7)

for i = -1, 1, 2 do
	p("Ear", "29172C", i * 2.36, 4, 0, 0.84, 2, 1.24, M.Wood, "Wedge", -i * 19, i * 90)
	p("Brace", "613B31", i * 3.17, 1.85, 0, 0.34, 3.25, 1, M.Wood, nil, i * 5)
	p("Eye", lime, i * 1.03, 3.42, -2.075, 0.78, 0.18, 0.15, glow, nil, i * 15)
	p("Pupil", "172313", i * 1.03, 3.42, -2.19, 0.09, 0.23, 0.08, nil, nil, i * 15)
	p("Plank", "59372F", i * 1.31, 3.72, 0.27, 2.62, 0.24, 3.36, M.Wood, nil, i * 4)
end

for j = 0, 6 do
	local length = if j == 0 or j == 6 then 0.67 else 0.43

	p(
		"Fang",
		ivory,
		-0.74 + j * 0.49,
		2.95 - length / 2,
		-2.14,
		0.37,
		length,
		0.19,
		nil,
		"Wedge",
		180
	)
end

for j = 0, 4 do
	p("Tooth", "E6D6A7", -0.43 + j * 0.55, 0.91, -2.14, 0.32, 0.36, 0.19, nil, "Wedge")
end

p("GhostLight", lime, -2.25, 0.69, -2.1, 0.67, 0.12, 0.2, glow)
p("RottenPatch", "2E1924", 3.06, 1.07, 1.19, 0.12, 0.55, 0.67, M.Wood, nil, 12)

-- 9. Black Hole Box
-- Obsidian slabs surrounded by a tilted, segmented accretion ring.

shell("Black Hole Box", "080712", "332946", M.Slate, "FF7922")
dial("FF7922", 0.86)

for i = -1, 1, 2 do
	p("Slab", "171221", i * 3.34, 1.99, 0, 0.42, 3.98, 4.35, M.Slate)
end

for j = 0, 19 do
	local a = j * math.pi / 10
	local ringColor = if j % 3 == 0 then "FFCA53" else "FF5815"

	p(
		"Orbit",
		ringColor,
		4.6 * math.sin(a),
		1.74 - 1.43 * math.cos(a),
		-3.46 * math.cos(a),
		0.99,
		0.18,
		0.35,
		glow,
		nil,
		0,
		-18 * j
	)
end

p("SingularityBase", "281A37", 0, 3.75, 0, 4.71, 0.3, 3.24, M.Slate)
ball("Singularity", "030307", 0, 4.49, 0, 1.54, M.SmoothPlastic)

-- 10. The Big Bang
-- White celestial housing, golden rays and floating planets.

shell("The Big Bang", "FFFAEE", gold, metal, ice)
dial(gold, 1)

for i = -1, 1, 2 do
	for j = -2, 2 do
		p(
			"Ray",
			gold,
			i * 3.46,
			2.2 + j * 0.71,
			0.4,
			1.66,
			0.27,
			0.34,
			metal,
			nil,
			i * j * 21
		)
	end
end

ball("Sun", "FFE570", 0, 4.52, 0, 1.1, glow)
ball("Ocean", ice, -2.1, 4.64, 0.24, 0.94)
ball("Mars", "FF7049", 2.24, 4.21, -0.6, 0.69)
disc("Rings", gold, -2.1, 4.64, 0.24, 0.11, 1.6, metal)

for j = 0, 3 do
	p("Star", ivory, 0, 4.52, 0, 2.04, 0.15, 0.18 + j * 0.07, glow, nil, j * 45)
end

ball("Moon", "E9DFFF", 2.94, 4.93, -0.19, 0.38, glow)
ball("Satellite", "C47AFF", -3.03, 4.04, -0.73, 0.41, glow)

for i = -1, 1, 2 do
	p("CelestialTrim", "FFF1A4", 0, 1.8 + i * 1.58, -2.11, 5.92, 0.14, 0.22, glow)
	ball("StarTip", "FFF3B0", i * 4.35, 2.2, 0.4, 0.39, glow)
end

return list
