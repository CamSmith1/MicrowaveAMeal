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

local cream = "FFF1C6"
local cheese = "FFAC19"
local red = "CC3825"
local green = "83CD37"
local brown = "71301D"
local foil = "BECAD9"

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

local function plate(name: string)
	start(name)
	disc("Plate", "EAF5FF", 0, 0.09, 0, 0.18, 2.34)
end

local function tray(name: string)
	start(name)
	p("Tray", foil, 0, 0.13, 0, 2.34, 0.26, 2.16, metal)
end

-- 1. Freezer-Burned Peas
-- A sad little mound of oversized frozen peas and ice crystals.

plate("Freezer-Burned Peas")

for i = -1, 1 do
	for j = -1, 1 do
		local peaColor = if (i + j) % 2 == 0 then "78B942" else "91C953"

		ball("Pea", peaColor, i * 0.53, 0.45, j * 0.53, 0.54)
	end
end

for i = -1, 1, 2 do
	ball("FrozenPea", "A7DC63", i * 0.28, 0.88, 0, 0.55)
	p("Frost", "C9F4FF", i * 0.38, 1.14, 0, 0.3, 0.23, 0.32, M.Ice, nil, i * 15)
	p("IceShard", "D8F6FF", i * 0.67, 0.71, -0.48, 0.22, 0.29, 0.23, M.Ice, "Wedge", i * 12)
end

ball("FrozenPea", "7DB34A", 0.03, 0.79, -0.47, 0.46)
p("IceCube", "ADE5F5", -0.72, 0.35, 0.18, 0.32, 0.34, 0.32, M.Ice, nil, 0, 23)
p("IceCube", "D3F4FF", 0.69, 0.34, 0.31, 0.3, 0.32, 0.29, M.Ice, nil, 0, -17)

-- 2. Cup Noodles
-- Stacked paper cup, bright red label and a tangle of noodles.

plate("Cup Noodles")

disc("CupFoot", "E3D5B4", 0, 0.28, 0, 0.2, 1.18)
disc("Cup", cream, 0, 0.78, 0, 0.88, 1.36)
disc("Label", red, 0, 0.74, 0, 0.62, 1.46)
disc("LabelTrim", "F8BD32", 0, 0.49, 0, 0.08, 1.53)
disc("LabelTrim", "F8BD32", 0, 0.99, 0, 0.08, 1.53)
disc("Lip", cream, 0, 1.27, 0, 0.14, 1.63)
disc("Broth", "C88129", 0, 1.37, 0, 0.1, 1.42)

p("LabelBadge", "FFE26A", 0, 0.75, -0.744, 0.7, 0.31, 0.1, nil, nil, -6)
p("LabelMark", red, 0, 0.75, -0.824, 0.43, 0.09, 0.06, nil, nil, -6)

for i = -2, 2 do
	p("Noodle", "FFE279", 0, 1.46, i * 0.21, 0.98, 0.12, 0.12, nil, nil, 0, i * 3)
end

p("Chive", green, 0.22, 1.55, 0.12, 0.27, 0.09, 0.14, nil, nil, 0, 31)
p("Chive", "58A844", -0.31, 1.55, -0.27, 0.24, 0.09, 0.13, nil, nil, 0, -26)
p("Carrot", "FF7F25", -0.16, 1.54, 0.33, 0.17, 0.11, 0.16, nil, nil, 0, 17)
p("Carrot", "FF942B", 0.36, 1.54, -0.31, 0.15, 0.11, 0.15, nil, nil, 0, -12)
ball("Corn", "FFD739", 0.04, 1.5, -0.13, 0.18)

-- 3. Cheesy Burrito
-- Toasted tortilla, exposed fillings and dripping melted cheese.

plate("Cheesy Burrito")

p("Wrap", "E8AD61", 0, 0.59, 0, 1.47, 0.82, 0.82, nil, "Cylinder")

for i = -1, 1, 2 do
	p("Beans", brown, i * 0.8, 0.59, 0, 0.13, 0.63, 0.63, nil, "Cylinder")
	ball("Tomato", red, i * 0.91, 0.5, -0.13, 0.28)
	ball("Lettuce", green, i * 0.88, 0.73, 0.09, 0.32)
	ball("Rice", cream, i * 0.95, 0.57, 0.13, 0.22)

	p("Melt", cheese, i * 0.59, 0.99, 0, 0.34, 0.14, 0.56)
	p("Drip", cheese, i * 0.59, 0.81, -0.37, 0.17, 0.41, 0.14)
	ball("CheeseDrop", "FFB923", i * 0.59, 0.61, -0.37, 0.17)
end

p("CheeseBlanket", "FFC127", 0, 1.01, -0.04, 0.94, 0.13, 0.48)
p("CheeseFold", cheese, 0.06, 0.91, -0.31, 0.44, 0.22, 0.18)
p("LongDrip", "FFAC19", 0.08, 0.69, -0.42, 0.2, 0.49, 0.13)
ball("CheeseDrop", cheese, 0.08, 0.45, -0.42, 0.2)

for i = -1, 1 do
	p("ToastMark", "AC6737", i * 0.34, 0.79, 0.34, 0.13, 0.12, 0.15, nil, nil, i * 12)
end

-- 4. Pizza Rolls
-- Six chunky golden pockets with crimped seams and leaking sauce.

plate("Pizza Rolls")

for i = -1, 1 do
	for j = -1, 1, 2 do
		local crustColor = if i == 0 then "E99535" else "DB802D"

		p("Roll", crustColor, i * 0.61, 0.4, j * 0.38, 0.54, 0.44, 0.69)
		p("Seam", cream, i * 0.61, 0.65, j * 0.38, 0.44, 0.06, 0.15)
		ball("Sauce", red, i * 0.61, 0.39, j * 0.72, 0.19)
		p("Toast", "B66022", i * 0.61, 0.65, j * 0.38 + 0.18, 0.29, 0.06, 0.09)
	end
end

p("CheeseLeak", "FFD34C", -0.59, 0.29, -0.78, 0.27, 0.15, 0.22)
ball("CheeseBubble", "FFBE20", 0.61, 0.49, -0.73, 0.15)
p("SaucePuddle", "AC2918", 0.04, 0.215, -0.84, 0.38, 0.07, 0.23)

-- 5. Mac & Cheese
-- Turquoise bowl packed with oversized golden elbow macaroni.

plate("Mac & Cheese")

disc("BowlFoot", "227D89", 0, 0.25, 0, 0.14, 1.42)
disc("Bowl", "2B9CA6", 0, 0.46, 0, 0.35, 1.94)
disc("BowlRim", "72DCDD", 0, 0.65, 0, 0.12, 2.02)
disc("Sauce", cheese, 0, 0.73, 0, 0.12, 1.85)

for i = -1, 1 do
	for j = -1, 1 do
		local pastaColor = if (i + j) % 2 == 0 then "FFDE62" else "FFCC37"
		local angle = (i * 19) + (j * 13)

		p("Pasta", pastaColor, i * 0.47, 0.87, j * 0.46, 0.43, 0.25, 0.25, nil, "Cylinder", 0, angle)
		ball("Elbow", "FFD040", i * 0.47 + 0.13, 0.88, j * 0.46 + 0.13, 0.26)
	end
end

p("ExtraPasta", "FFE173", -0.18, 1.06, -0.1, 0.48, 0.24, 0.24, nil, "Cylinder", 0, 36)
p("ExtraPasta", "FFD23A", 0.25, 1.05, 0.16, 0.42, 0.23, 0.23, nil, "Cylinder", 0, -29)
ball("CheeseBubble", "FFF08A", 0.17, 1.15, -0.24, 0.22)
p("CheeseDrip", cheese, 0.26, 0.57, -0.97, 0.22, 0.36, 0.13)
ball("CheeseDrop", cheese, 0.26, 0.39, -0.97, 0.21)

-- 6. Deluxe TV Dinner
-- Compartmented foil tray with steak, buttery mash and vegetables.

tray("Deluxe TV Dinner")

p("Divider", foil, 0.23, 0.38, 0, 0.1, 0.24, 2, metal)
p("Divider", foil, 0.7, 0.38, 0, 0.84, 0.24, 0.1, metal)

p("Steak", brown, -0.47, 0.54, 0, 1.12, 0.56, 1.73)
p("Gravy", "9F4824", -0.47, 0.83, 0, 1.01, 0.1, 1.61)

for i = -1, 1 do
	p("Sear", "431F15", -0.47, 0.91, i * 0.45, 0.88, 0.08, 0.13, nil, nil, 0, 12)
	ball("Mash", cream, 0.7, 0.52, 0.55 + i * 0.19, 0.52)
	ball("Carrot", "FF8426", 0.7 + i * 0.24, 0.41, -0.45, 0.3)
	ball("Pea", "73BC39", 0.7 + i * 0.24, 0.4, -0.77, 0.28)
end

ball("Mash", "FFF4D1", 0.7, 0.72, 0.54, 0.48)
p("Butter", cheese, 0.7, 0.98, 0.55, 0.3, 0.1, 0.28, nil, nil, 0, 14)

ball("Pea", green, 0.55, 0.62, -0.61, 0.28)
ball("Pea", "91D44B", 0.84, 0.63, -0.54, 0.29)
p("Carrot", "FF9332", 0.69, 0.73, -0.71, 0.22, 0.21, 0.24, nil, nil, 0, 21)

for i = -1, 1, 2 do
	p("TrayRim", "DCE4EC", 0, 0.3, i * 1.035, 2.34, 0.08, 0.09, metal)
	p("TrayRim", "DCE4EC", i * 1.125, 0.3, 0, 0.09, 0.08, 1.98, metal)
end

-- 7. Molten Lava Cake
-- Dark chocolate sponge with a glowing molten centre.

plate("Molten Lava Cake")

disc("Cake", "482027", 0, 0.6, 0, 0.84, 1.54)
disc("Filling", "792F20", 0, 0.62, 0, 0.14, 1.61)
disc("Icing", brown, 0, 1.08, 0, 0.12, 1.67)
disc("LavaRim", "AA3D16", 0, 1.17, 0, 0.1, 1.09)
disc("Lava", "FF6018", 0, 1.24, 0, 0.1, 0.86, glow)
disc("HotCentre", "FFD044", 0, 1.31, 0, 0.06, 0.47, glow)

for i = -1, 1 do
	local length = 0.58 + i * 0.19
	local z = -0.79 + i * i * 0.1

	p("Drip", "FF6926", i * 0.42, 1.12 - length / 2, z, 0.19, length, 0.19, glow)
	ball("LavaDrop", "FF772B", i * 0.42, 1.12 - length, z, 0.19, glow)
end

ball("Cherry", red, 0.41, 1.33, 0.36, 0.37)
p("CherryStem", "427D32", 0.46, 1.5, 0.36, 0.065, 0.18, 0.065, nil, nil, -24)

for i = -1, 1, 2 do
	p("ChocolateShard", "33161C", i * 0.52, 1.26, -0.19, 0.23, 0.32, 0.14, nil, "Wedge", i * 19)
	ball("Crumb", "663025", i * 0.83, 0.27, -0.43, 0.18)
end

disc("LavaPuddle", "FF5417", 0.4, 0.225, -0.83, 0.09, 0.35, glow)

-- 8. Golden Lasagna
-- Four extravagant layers of golden pasta, rich ragù and cheese.

tray("Golden Lasagna")

for i = 0, 3 do
	p("Pasta", "FFCC36", 0, 0.34 + i * 0.28, 0, 2.1, 0.16, 1.84, metal)
	p("Ragu", red, 0, 0.48 + i * 0.28, 0, 1.96, 0.12, 1.72)
end

p("Crust", "FFB81C", 0, 1.43, 0, 2.15, 0.16, 1.9, metal)

for i = -1, 1 do
	disc("Toast", "DD7813", i * 0.58, 1.55, i * 0.32, 0.08, 0.36)
	p("GoldenDrip", "FFD44E", i * 0.61, 1.2, -0.96, 0.23, 0.49, 0.12, metal)
	ball("CheeseDrop", "FFE46A", i * 0.61, 0.96, -0.96, 0.22, metal)
end

for i = -1, 1, 2 do
	p("GoldLeaf", "FFF18D", i * 0.47, 1.55, -i * 0.43, 0.31, 0.08, 0.18, metal, nil, 0, i * 32)
	p("TrayHandle", "DDA62C", i * 1.12, 0.31, 0, 0.15, 0.13, 0.72, metal)
end

p("Basil", "62A52A", -0.18, 1.55, 0.47, 0.31, 0.08, 0.17, nil, nil, 0, 29)
p("Basil", "80C936", 0.09, 1.55, 0.54, 0.28, 0.08, 0.15, nil, nil, 0, -27)
p("Basil", "5F9C25", 0.42, 1.55, -0.57, 0.27, 0.08, 0.15, nil, nil, 0, 19)

-- Mystery Meal
-- Sealed foil container with hazard tape and an unstable green leak.

tray("Mystery Meal")

p("Leak", "7AFF21", 0, 0.36, 0, 2.22, 0.2, 2.04, glow)
p("Lid", foil, 0, 0.54, 0, 2.3, 0.16, 2.12, metal)

for i = -1, 1, 2 do
	p("FoilRim", "E1E8F1", 0, 0.65, i * 0.99, 2.27, 0.1, 0.13, metal)
	p("FoilRim", "E1E8F1", i * 1.07, 0.65, 0, 0.13, 0.1, 1.82, metal)
end

p("Tape", "171622", 0, 0.7, 0, 2.2, 0.08, 0.58)

for i = -2, 2 do
	p("Warning", "FFDB22", i * 0.4, 0.78, 0, 0.2, 0.08, 0.61, nil, nil, 0, 24)
end

p("Drip", "79FF18", -0.48, 0.31, -1.08, 0.26, 0.34, 0.13, glow)
ball("SlimeDrop", "9AFF22", -0.48, 0.17, -1.08, 0.23, glow)

p("Drip", "64F52B", 0.59, 0.36, -1.08, 0.19, 0.24, 0.13, glow)
ball("SlimeDrop", "8DFF38", 0.59, 0.24, -1.08, 0.18, glow)

disc("Vent", "454B52", 0.7, 0.66, 0.62, 0.08, 0.39, metal)
disc("ToxicCore", "8CFF24", 0.7, 0.73, 0.62, 0.06, 0.29, glow)

ball("Bubble", "77FF28", 0.7, 0.91, 0.62, 0.29, glow)
ball("Bubble", "C0FF44", 0.51, 1.27, 0.66, 0.18, glow)
ball("Bubble", "8DFF19", 0.83, 1.45, 0.55, 0.22, glow)
ball("Bubble", "BAFF51", -0.64, 0.91, -0.61, 0.22, glow)
ball("Bubble", "6CFF26", -0.77, 1.23, -0.53, 0.15, glow)

return {
	Foods = {
		list[1],
		list[2],
		list[3],
		list[4],
		list[5],
		list[6],
		list[7],
		list[8],
	},
	Mystery = list[9],
}
