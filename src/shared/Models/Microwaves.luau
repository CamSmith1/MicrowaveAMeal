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
local pink = "FF48C8"
local violet = "A052FF"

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

local function faceDisc(
	name: string,
	c: string,
	x: number,
	y: number,
	z: number,
	depth: number,
	diameter: number,
	m: Enum.Material?
)
	p(name, c, x, y, z, depth, diameter, diameter, m, "Cylinder", 0, 90)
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
-- Front faces -Z. The viewer's left is +X.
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
	faceDisc("Dial", c, -2.25, 1.4, -2.18, 0.36, diameter, metal)
	p("Index", black, -2.32, 1.4 + diameter * 0.25, -2.4, 0.08, diameter * 0.33, 0.08, nil, nil, 20)
end

-- 1. Student Flat
-- Sun-yellowed plastic, a numberless timer and an old coffee stain.

shell("Student Flat", "D8C58D", "93805A")
dial("E9D9A8", 1.03)

faceDisc("DialHub", "B5A16F", -2.25, 1.4, -2.405, 0.09, 0.34)
p("PushButton", "A49265", -2.25, 0.61, -2.11, 0.94, 0.19, 0.22)

-- Overlapping, differently raised discs form an uneven dried spill.
disc("CoffeeStain", "87502A", 0.99, 3.614, -0.43, 0.028, 1.56)
disc("CoffeeStain", "976037", 1.53, 3.619, -0.13, 0.038, 0.88)
disc("CoffeeStain", "A16B3D", 0.48, 3.622, -0.89, 0.044, 0.49)
disc("StainCentre", "B38A53", 0.96, 3.632, -0.42, 0.016, 1.15)
disc("CoffeeDrop", "87502A", 1.99, 3.615, -0.87, 0.03, 0.23)
disc("CoffeeDrop", "976037", 2.24, 3.612, -0.63, 0.024, 0.13)

p("Dent", "A38B57", 1.81, 3.4, -2.045, 0.68, 0.13, 0.09, nil, "Wedge", 8)
p("DentShadow", "786034", 1.53, 3.34, -2.12, 0.23, 0.07, 0.06, nil, nil, -12)

for i = -1, 1, 2 do
	p("Tape", "C1B9A1", 2.69, 1.85 + i * 1.23, -2.23, 0.32, 0.89, 0.14, nil, nil, i * 27)
	p("Grime", "98743D", i * 0.85, 0.21, -2.04, 0.32, 0.12, 0.08, nil, nil, i * 10)
end

p("Patch", "B4A683", -1.73, 3.65, 0.57, 0.58, 0.1, 1.74, nil, nil, 0, 19)
p("Rust", "8C5938", 3.045, 0.87, 0.94, 0.09, 0.42, 0.56, nil, nil, 8)

-- 2. Family Kitchen
-- White enamel, soft blue trim and a collection of souvenir magnets.

shell("Family Kitchen", "F9FAF7", "A9C5D5")
dial("E4EDF1", 0.84)

p("StartButton", "67C891", -2.51, 0.72, -2.1, 0.43, 0.24, 0.2)
p("StopButton", "FA8075", -1.99, 0.72, -2.1, 0.43, 0.24, 0.2)

-- A little house straddles the upper door trim.
p("HouseMagnet", "FF7363", 2.13, 3.29, -2.27, 0.57, 0.48, 0.22)
p("HouseRoof", "DA354C", 2.13, 3.61, -2.29, 0.49, 0.49, 0.26, nil, nil, 45)
p("HouseWindow", ivory, 2.13, 3.28, -2.415, 0.18, 0.19, 0.07)

-- A flower magnet with four bright petals.
for j = 0, 3 do
	local a = j * math.pi / 2
	faceDisc("Petal", "FF86B4", 1.96 + math.cos(a) * 0.2, 0.63 + math.sin(a) * 0.2, -2.255, 0.19, 0.3)
end

faceDisc("FlowerCentre", "FFD344", 1.96, 0.63, -2.39, 0.1, 0.28)

p("Magnet", "38CDBB", -0.39, 3.4, -2.105, 0.68, 0.31, 0.21, nil, nil, -13)
p("Magnet", "FFAD37", 0.49, 3.38, -2.12, 0.36, 0.36, 0.24, nil, nil, 19)
faceDisc("Magnet", "7974EF", -2.31, 3.4, -2.11, 0.22, 0.37)
p("Magnet", "48A5FF", -0.2, 0.31, -2.13, 0.55, 0.29, 0.26, nil, nil, 10)
faceDisc("Magnet", "FF655B", 0.73, 0.63, -2.26, 0.2, 0.35)

-- Magnets continue around the visible side.
p("SideMagnet", "FFD242", 3.1, 2.69, -0.68, 0.2, 0.6, 0.57)
p("SideMagnet", "5CD298", 3.12, 1.87, 0.45, 0.24, 0.44, 0.83)
p("SideMagnet", "F279A5", 3.09, 1.04, -0.91, 0.18, 0.52, 0.51)

-- 3. Office Break Room
-- Grey institutional casing, membrane keypad and an angry sticky note.

shell("Office Break Room", "969CA3", "535B65")

for i = -1, 1 do
	for j = 0, 2 do
		local keyColor = if j == 0
			then (if i == -1 then "79A28C" else "C56F65")
			else "D5D9DC"

		p("Key", keyColor, -2.25 + i * 0.42, 0.84 + j * 0.48, -2.08, 0.34, 0.32, 0.16)
	end
end

for j = 0, 3 do
	p("Vent", "343B43", 3.04, 2.91 - j * 0.27, 0, 0.08, 0.12, 2.7)
end

-- Crooked yellow note with an underlined warning and exclamation mark.
p("StickyNote", "FFE451", 1.85, 2.41, -2.095, 1.28, 1.16, 0.19, nil, nil, -8)
p("StickyEdge", "EBC238", 1.91, 2.89, -2.21, 1.26, 0.13, 0.04, nil, nil, -8)
p("Scribble", "604329", 1.95, 2.62, -2.22, 0.83, 0.075, 0.06, nil, nil, -8)
p("Scribble", "604329", 2.02, 2.43, -2.225, 0.65, 0.07, 0.07, nil, nil, -8)
p("Underline", "C44732", 1.99, 2.26, -2.23, 0.73, 0.065, 0.08, nil, nil, -8)
p("Exclamation", "C44732", 1.43, 2.29, -2.24, 0.09, 0.37, 0.1, nil, nil, -8)
faceDisc("ExclamationDot", "C44732", 1.39, 2.01, -2.24, 0.1, 0.105)

p("AssetTag", "D6DBDB", -2.25, 3.37, -2.045, 1.01, 0.23, 0.09, metal)

-- 4. Petrol Station
-- Red convenience-store microwave with a heated pie cabinet on the left.

shell("Petrol Station", "DA2632", "8D1825", metal, "FFD47A")
dial("F4E4BC", 0.91)

p("BrandBand", ivory, 0, 3.4, -2.075, 5.88, 0.19, 0.15)
p("StartButton", "FFB335", -2.25, 0.65, -2.115, 0.82, 0.22, 0.23, glow)

-- Narrow cream warmer with two illuminated shelves.
p("WarmerBase", "E9D5A4", 3.84, 0.29, -0.52, 1.68, 0.58, 2.86, metal)
p("WarmerRoof", ivory, 3.84, 3.01, -0.52, 1.68, 0.36, 2.86, metal)
p("WarmerBack", "D6BC87", 3.84, 1.7, 0.81, 1.68, 2.24, 0.2, metal)
p("WarmerWall", ivory, 4.6, 1.7, -0.62, 0.16, 2.24, 2.66, metal)
p("WarmerPost", ivory, 3.08, 1.7, -1.87, 0.16, 2.24, 0.16, metal)
p("WarmerWindow", "FFD889", 3.84, 1.7, -1.9, 1.36, 2.24, 0.1, M.Glass, nil, nil, nil, 0.73)
p("WarmerShelf", silver, 3.84, 1.66, -0.61, 1.35, 0.1, 2.31, metal)
p("WarmerLight", "FFB633", 3.84, 2.76, -0.93, 1.19, 0.14, 1.42, glow)
p("WarmerSign", "C33126", 3.84, 3.02, -2.015, 1.47, 0.22, 0.13)

for j = 0, 1 do
	local y = 0.68 + j * 1.13

	disc("PieTin", "AEB3B7", 3.84, y, -1.15, 0.2, 1.02, metal)
	disc("PieCrust", "C77929", 3.84, y + 0.17, -1.15, 0.14, 1.16)
	disc("PieTop", "F0AF46", 3.84, y + 0.29, -1.15, 0.1, 0.93)
	p("PieScore", "A75C22", 3.84, y + 0.355, -1.15, 0.55, 0.03, 0.09, nil, nil, 0, 32)
end

-- 5. Restaurant
-- Brushed stainless steel, substantial framing and a raised extraction hood.

shell("Restaurant", "AAB5BF", "E2E8EC", metal, "FFF4D9")
dial(silver, 1.21)

for i = -1, 1, 2 do
	p("SteelCheek", "909EAA", i * 3.27, 1.8, 0, 0.54, 3.6, 3.94, metal)
	p("CornerTrim", "D9E1E7", i * 3.31, 1.8, -2.095, 0.62, 3.56, 0.25, metal)
	p("Bumper", "D4DDE4", 0, 1.8 + i * 1.57, -2.14, 6.02, 0.32, 0.28, metal)
	p("SteelGrip", "788691", i * 3.58, 1.8, -0.04, 0.08, 2.98, 2.94, metal)
end

p("HoodBase", "CAD3DB", 0, 3.75, 0, 7.28, 0.3, 4.12, metal)
p("Extractor", "85939F", 0, 4.08, 0.23, 5.94, 0.36, 3.17, metal)
p("HoodLip", "E4EBF0", 0, 4.31, 0.23, 6.12, 0.1, 3.36, metal)

for j = -3, 3 do
	p("ChefVent", "34404C", j * 0.76, 4.395, 0.22, 0.43, 0.07, 2.62, metal)
end

p("DialHub", "E8EDF1", -2.25, 1.4, -2.415, 0.11, 0.32, 0.32, metal, "Cylinder", 0, 90)
p("PowerLED", "91F5BB", -2.25, 0.625, -2.09, 0.51, 0.11, 0.18, glow)

-- 6. Industrial
-- Safety-yellow armour, diagonal warning bands and oversized fasteners.

shell("Industrial", "F5B914", "25292C", metal, "FFE695")
dial("E9A70C", 0.94)

for i = -1, 1, 2 do
	p("Armour", "D9960B", i * 3.23, 1.8, 0, 0.46, 3.6, 3.86, metal)
	p("Guard", "30353A", i * 3.23, 1.8, -2.065, 0.46, 3.6, 0.27, metal)

	for j = -1, 1, 2 do
		local y = 1.8 + j * 1.39
		faceDisc("Bolt", "BBC3C9", i * 3.23, y, -2.285, 0.17, 0.37, metal)
		p("BoltSlot", "41474D", i * 3.23, y, -2.395, 0.23, 0.065, 0.05, metal, nil, i * j * 35)
	end
end

p("HazardBand", "25292C", 0, 3.4, -2.1, 5.96, 0.4, 0.2, metal)

for j = -3, 3 do
	p("HazardStripe", "FFCE21", j * 0.76, 3.4, -2.25, 0.36, 0.42, 0.1, metal, nil, 31)
end

-- 7. Laboratory
-- Sterile white housing, cyan instrumentation and a cube-tipped antenna.

shell("Laboratory", "EDF6FA", "36C9DD", metal, ice)
dial("A9E8EF", 0.86)

for i = -1, 1, 2 do
	p("SidePanel", "D4E8EE", i * 3.14, 1.8, 0, 0.28, 3.32, 3.56, metal)
	p("CoolantLine", ice, i * 3.32, 1.8, -0.95, 0.08, 2.91, 0.18, glow)
	p("LightStrip", ice, 0.6, 1.85 + i * 1.22, -2.215, 3.69, 0.09, 0.11, glow)
end

p("InstrumentDeck", "C0D9E2", -0.59, 3.72, 0.19, 4.38, 0.24, 2.79, metal)
p("SensorHousing", "F5FFFF", -1.78, 3.98, 0.42, 1.31, 0.28, 1.27, metal)

disc("AntennaSocket", "6896A8", -1.78, 4.21, 0.42, 0.18, 0.89, metal)
disc("AntennaCollar", ice, -1.78, 4.37, 0.42, 0.14, 0.63, glow)
disc("Antenna", "D2EBF1", -1.78, 5.03, 0.42, 1.18, 0.16, metal)
p("SensorCube", ice, -1.78, 5.96, 0.42, 0.68, 0.68, 0.68, glow, nil, 0, 27)

for j = 0, 2 do
	p("Indicator", ice, -2.65 + j * 0.4, 0.68, -2.08, 0.24, 0.14, 0.16, glow)
	p("CalibrationSlot", "56899B", 0.22 + j * 0.37, 3.88, 0.18, 0.17, 0.08, 1.84, metal)
end

-- 8. Nuclear
-- Olive containment housing and a raised radiation warning disc.

shell("Nuclear", "626B39", "303B27", metal, lime)
dial("ADBC52", 0.88)

for i = -1, 1, 2 do
	p("ContainmentRib", "424D2A", i * 3.18, 1.8, 0, 0.36, 3.52, 3.68, metal)
	p("ReactorStrip", lime, i * 3.18, 1.81, -1.95, 0.19, 2.89, 0.22, glow)

	disc("CoolantTank", "48532D", i * 2.31, 4.06, 0.48, 0.92, 0.92, metal)
	disc("CoolantRing", lime, i * 2.31, 4.6, 0.48, 0.16, 0.96, glow)
	disc("TankCap", "788349", i * 2.31, 4.79, 0.48, 0.22, 0.83, metal)
end

p("WarningStand", "313A23", 0, 3.93, 0.04, 0.48, 0.66, 0.48, metal)
faceDisc("WarningRim", "20251A", 0, 4.84, -0.16, 0.3, 2.32, metal)
faceDisc("WarningDisc", "FFDC24", 0, 4.84, -0.355, 0.09, 2.12, metal)

-- Three broad blades arranged around the radiation symbol's centre.
for j = 0, 2 do
	local angle = j * 120
	local a = math.rad(angle)

	p(
		"TrefoilBlade",
		"14170F",
		math.sin(a) * 0.61,
		4.84 + math.cos(a) * 0.61,
		-0.435,
		0.63,
		0.62,
		0.07,
		nil,
		nil,
		-angle
	)
end

faceDisc("TrefoilGap", "FFDC24", 0, 4.84, -0.5, 0.06, 0.66)
faceDisc("TrefoilCentre", "14170F", 0, 4.84, -0.56, 0.06, 0.38)

p("ReactorLight", lime, 0.6, 0.63, -2.22, 3.71, 0.1, 0.12, glow)
p("EmergencyButton", "FF4728", -2.25, 0.68, -2.13, 0.26, 0.35, 0.35, glow, "Cylinder", 0, 90)

-- 9. Plasma
-- Dark violet chassis with suspended pink energy plates.

shell("Plasma", "28133F", "8B38AD", metal, pink)
dial("E350BD", 0.87)

for i = -1, 1, 2 do
	p("Emitter", "4A2067", i * 3.16, 1.8, 0, 0.32, 3.24, 3.36, metal)
	p("Conduit", pink, i * 3.37, 1.8, 0, 0.1, 2.73, 0.37, glow)
	p("EnergyStrip", pink, 0.6, 1.85 + i * 1.22, -2.22, 3.73, 0.11, 0.12, glow)

	for j = 0, 2 do
		local width = 0.85 - j * 0.09

		p(
			"FloatingPlate",
			if j == 1 then "FF8DDE" else pink,
			i * (3.82 + j * 0.08),
			0.83 + j * 1.11,
			0,
			width,
			0.18,
			2.97 - j * 0.33,
			glow,
			nil,
			i * (12 + j * 5),
			i * 8
		)
	end
end

disc("PlasmaSocket", "542176", 0, 3.76, 0, 0.32, 2.47, metal)
disc("EmitterFace", pink, 0, 3.98, 0, 0.12, 2.03, glow)

-- Suspended concentric plates with deliberate air gaps.
disc("FloatingRing", "FF4DCB", 0, 4.42, 0, 0.16, 3.22, glow)
disc("RingInset", "632080", 0, 4.53, 0, 0.06, 2.67, metal)
disc("FloatingRing", "FF83DF", 0, 4.99, 0, 0.14, 2.32, glow)
disc("RingInset", "782591", 0, 5.09, 0, 0.06, 1.79, metal)
ball("PlasmaCore", "FFB4ED", 0, 5.72, 0, 0.84, glow)

-- 10. Black Hole
-- Near-black monolith, violet event horizon and orbiting debris.

shell("Black Hole", "090812", "302346", M.Slate, violet)
dial("7A43B5", 0.83)

for i = -1, 1, 2 do
	p("ObsidianSlab", "151022", i * 3.24, 1.96, 0, 0.48, 3.92, 4.24, M.Slate)
	p("GravitySeam", violet, i * 3.24, 1.96, -2.18, 0.13, 3.59, 0.12, glow)
	p("HorizonStrip", "8E42FF", 0.6, 1.85 + i * 1.22, -2.22, 3.77, 0.09, 0.12, glow)
end

disc("GravityWell", "251737", 0, 3.74, 0, 0.28, 3.79, M.Slate)
disc("AccretionDisc", "8F3BFF", 0, 3.96, 0, 0.16, 3.38, glow)
disc("InnerWell", "110B21", 0, 4.09, 0, 0.1, 2.78, M.Slate)

-- The luminous disc behind the sphere leaves a thin violet halo.
faceDisc("EventHorizon", "B668FF", 0, 5.43, 0.22, 0.18, 2.65, glow)
ball("Singularity", "020106", 0, 5.43, -0.15, 2.43, M.SmoothPlastic)

-- A sparse, tilted orbit of broken rock and glowing fragments.
for j = 0, 8 do
	local angle = j * 40 + 13
	local a = math.rad(angle)
	local size = 0.19 + (j % 4) * 0.085
	local radius = 2.23 + (j % 3) * 0.29

	p(
		"Debris",
		if j % 3 == 0 then violet else "39274F",
		math.cos(a) * radius,
		5.36 + math.sin(a) * 0.88,
		math.sin(a) * 1.64,
		size,
		size,
		size,
		if j % 3 == 0 then glow else M.Slate,
		nil,
		angle + 19,
		angle * 1.7
	)
end

return list
