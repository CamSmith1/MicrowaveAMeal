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
	Parts: {Part},
}

local V = Vector3.new
local CF = CFrame.new
local RGB = Color3.fromRGB
local M = Enum.Material
local rad = math.rad
local rot = CFrame.Angles

local function model(name: string): Model
	return { Name = name, Parts = {} }
end

local function add(
	m: Model,
	name: string,
	shape: Shape,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	transparency: number?
)
	table.insert(m.Parts, {
		Name = name,
		Shape = shape,
		Size = size,
		CFrame = cf,
		Color = color,
		Material = material or M.SmoothPlastic,
		Transparency = transparency,
	})
end

local function block(
	m: Model,
	name: string,
	size: Vector3,
	pos: Vector3,
	color: Color3,
	material: Enum.Material?
)
	add(m, name, "Block", size, CF(pos), color, material)
end

local function upright(
	m: Model,
	name: string,
	height: number,
	diameter: number,
	pos: Vector3,
	color: Color3,
	material: Enum.Material?
)
	add(m, name, "Cylinder", V(height, diameter, diameter),
		CF(pos) * rot(0, 0, rad(90)), color, material)
end

local function ball(
	m: Model,
	name: string,
	diameter: number,
	pos: Vector3,
	color: Color3,
	material: Enum.Material?
)
	add(m, name, "Ball", V(diameter, diameter, diameter),
		CF(pos), color, material)
end

local ink = RGB(43, 29, 41)
local milk = RGB(255, 248, 221)
local blush = RGB(255, 137, 131)
local steel = RGB(174, 190, 205)
local dark = RGB(34, 39, 56)
local mint = RGB(91, 255, 213)
local gold = RGB(255, 196, 49)

local function feet(m: Model, color: Color3, spread: number)
	for _, side in ipairs({-1, 1}) do
		add(m, if side < 0 then "RightFoot" else "LeftFoot",
			"Block", V(0.38, 0.28, 0.52),
			CF(side * spread, 0.14, -0.22) * rot(0, rad(side * 9), 0),
			color)
	end
end

local function face(m: Model, y: number, front: number, spread: number)
	for _, side in ipairs({-1, 1}) do
		local x = side * spread
		block(m, if side < 0 then "RightEye" else "LeftEye",
			V(0.15, 0.23, 0.10), V(x, y, front - 0.035), ink)
		block(m, if side < 0 then "RightSparkle" else "LeftSparkle",
			V(0.055, 0.065, 0.045),
			V(x + 0.028, y + 0.055, front - 0.10), milk)
	end
	block(m, "Mouth", V(0.22, 0.105, 0.10),
		V(0, y - 0.19, front - 0.04), ink)
end

local function cheeks(m: Model, y: number, front: number, spread: number)
	for _, side in ipairs({-1, 1}) do
		block(m, if side < 0 then "RightCheek" else "LeftCheek",
			V(0.17, 0.085, 0.065),
			V(side * spread, y, front - 0.025), blush)
	end
end

-- Frozen Pea | 13 parts
local pea = model("Frozen Pea")
feet(pea, RGB(47, 128, 73), 0.36)

block(pea, "Pea", V(1.36, 1.24, 1.32),
	V(0, 0.84, 0), RGB(102, 201, 82))

block(pea, "FrostCap", V(1.42, 0.16, 1.38),
	V(0, 1.48, 0), RGB(211, 249, 255), M.Ice)

block(pea, "FrostDrip", V(0.21, 0.24, 0.13),
	V(0.43, 1.34, -0.67), RGB(180, 232, 250), M.Ice)

add(pea, "IceCrystal", "Block", V(0.22, 0.22, 0.22),
	CF(-0.39, 1.60, 0.12) * rot(rad(12), rad(30), rad(18)),
	RGB(232, 255, 255), M.Ice)

face(pea, 0.92, -0.66, 0.29)
cheeks(pea, 0.75, -0.66, 0.49)

-- Nugget | 13 parts
local nugget = model("Nugget")
feet(nugget, RGB(150, 76, 28), 0.37)

block(nugget, "Breading", V(1.44, 1.05, 1.28),
	V(0, 0.755, 0), RGB(224, 139, 46), M.Sand)

add(nugget, "CrunchyCrown", "Block", V(1.29, 0.30, 1.17),
	CF(0.035, 1.34, 0.015) * rot(0, 0, rad(5)),
	RGB(245, 171, 62), M.Sand)

add(nugget, "CrumbA", "Block", V(0.24, 0.17, 0.23),
	CF(-0.36, 1.49, -0.24) * rot(rad(8), rad(24), rad(-12)),
	RGB(255, 203, 94), M.Sand)

add(nugget, "CrumbB", "Block", V(0.19, 0.16, 0.20),
	CF(0.33, 1.54, 0.19) * rot(rad(13), rad(-17), rad(16)),
	RGB(191, 104, 29), M.Sand)

block(nugget, "CrumbC", V(0.17, 0.16, 0.12),
	V(0.53, 1.11, -0.65), RGB(255, 190, 72), M.Sand)

face(nugget, 0.88, -0.64, 0.30)

add(nugget, "CrumbD", "Block", V(0.15, 0.18, 0.19),
	CF(-0.73, 0.62, 0.12) * rot(rad(17), 0, rad(12)),
	RGB(187, 101, 34), M.Sand)

-- Meatball | 13 parts
local meatball = model("Meatball")
feet(meatball, RGB(91, 44, 32), 0.35)

block(meatball, "Meat", V(1.38, 1.15, 1.34),
	V(0, 0.815, 0), RGB(126, 65, 43), M.Sand)

block(meatball, "Marinara", V(1.44, 0.20, 1.40),
	V(0, 1.42, 0), RGB(208, 46, 32))

block(meatball, "SauceDrip", V(0.23, 0.32, 0.14),
	V(-0.48, 1.23, -0.69), RGB(224, 57, 35))

block(meatball, "SideDrip", V(0.15, 0.27, 0.31),
	V(0.69, 1.24, 0.19), RGB(185, 36, 29))

add(meatball, "BasilLeaf", "Block", V(0.38, 0.09, 0.19),
	CF(0.16, 1.55, -0.08) * rot(0, rad(32), rad(6)),
	RGB(70, 148, 61))

add(meatball, "Parmesan", "Block", V(0.22, 0.08, 0.14),
	CF(-0.31, 1.55, 0.22) * rot(0, rad(-23), 0),
	RGB(255, 228, 160))

face(meatball, 0.87, -0.67, 0.29)

-- Burrito | 14 parts
local burrito = model("Burrito")
feet(burrito, RGB(163, 109, 60), 0.31)

block(burrito, "Tortilla", V(1.18, 1.22, 1.20),
	V(0, 0.86, 0), RGB(239, 200, 137))

block(burrito, "FoilWrap", V(1.32, 0.49, 1.34),
	V(0, 0.475, 0), RGB(163, 181, 201), M.Metal)

block(burrito, "FoilRim", V(1.39, 0.12, 1.41),
	V(0, 0.73, 0), RGB(220, 231, 240), M.Metal)

add(burrito, "FoilFold", "Block", V(0.24, 0.29, 0.08),
	CF(0.39, 0.48, -0.68) * rot(0, 0, rad(-18)),
	RGB(196, 211, 225), M.Metal)

block(burrito, "Lettuce", V(1.09, 0.17, 1.09),
	V(0, 1.48, 0), RGB(105, 185, 59))

add(burrito, "LettuceLeaf", "Block", V(0.41, 0.16, 0.32),
	CF(-0.28, 1.59, 0.16) * rot(0, rad(19), rad(-8)),
	RGB(150, 214, 76))

block(burrito, "Tomato", V(0.26, 0.15, 0.25),
	V(0.26, 1.59, -0.19), RGB(238, 69, 47))

face(burrito, 1.125, -0.60, 0.255)

-- Mince and Cheese Pie | 14 parts
local pie = model("Mince and Cheese Pie")
feet(pie, RGB(163, 89, 34), 0.39)

block(pie, "PastryBase", V(1.43, 0.88, 1.34),
	V(0, 0.68, 0), RGB(218, 145, 54))

block(pie, "CheeseSeam", V(1.52, 0.13, 1.43),
	V(0, 1.13, 0), RGB(255, 191, 40))

block(pie, "CrimpedRim", V(1.64, 0.18, 1.53),
	V(0, 1.245, 0), RGB(192, 105, 31))

block(pie, "GoldenLid", V(1.49, 0.21, 1.38),
	V(0, 1.39, 0), RGB(250, 180, 65))

upright(pie, "SteamHole", 0.07, 0.26,
	V(0, 1.505, -0.03), RGB(91, 45, 25))

add(pie, "PastryLeafA", "Block", V(0.31, 0.08, 0.13),
	CF(0.32, 1.525, 0.14) * rot(0, rad(32), 0),
	RGB(255, 208, 111))

add(pie, "PastryLeafB", "Block", V(0.31, 0.08, 0.13),
	CF(-0.32, 1.525, 0.14) * rot(0, rad(-32), 0),
	RGB(255, 208, 111))

face(pie, 0.80, -0.67, 0.31)

-- Sentient Lasagne | 14 parts
local lasagne = model("Sentient Lasagne")
feet(lasagne, RGB(163, 55, 29), 0.38)

block(lasagne, "BottomPasta", V(1.48, 0.17, 1.39),
	V(0, 0.295, 0), RGB(246, 193, 89))

block(lasagne, "LowerRagu", V(1.40, 0.24, 1.31),
	V(0, 0.50, 0), RGB(181, 53, 33))

block(lasagne, "Bechamel", V(1.49, 0.17, 1.40),
	V(0, 0.705, 0), RGB(255, 235, 183))

block(lasagne, "UpperRagu", V(1.43, 0.39, 1.34),
	V(0, 0.985, 0), RGB(210, 66, 35))

block(lasagne, "CreamLayer", V(1.51, 0.15, 1.42),
	V(0, 1.255, 0), RGB(255, 228, 166))

block(lasagne, "CrispyCheese", V(1.58, 0.20, 1.49),
	V(0, 1.43, 0), RGB(255, 187, 39))

add(lasagne, "ToastedPatch", "Block", V(0.42, 0.08, 0.28),
	CF(-0.28, 1.56, 0.12) * rot(0, rad(21), 0),
	RGB(201, 101, 25))

face(lasagne, 1.015, -0.71, 0.30)

-- Vending machine | 26 parts
local vending = model("Vending")

block(vending, "Body", V(5, 8, 3.20),
	V(0, 4, 0.20), RGB(224, 68, 66))

block(vending, "WindowRecess", V(3.38, 5.03, 0.13),
	V(0.52, 4.77, -1.435), RGB(28, 43, 61))

block(vending, "Header", V(4.58, 0.47, 0.24),
	V(0, 7.60, -1.49), milk)

block(vending, "HeaderLight", V(3.98, 0.13, 0.09),
	V(0, 7.60, -1.645), RGB(255, 232, 145), M.Neon)

local foodColors = {
	RGB(114, 210, 91),
	RGB(250, 166, 51),
	RGB(205, 73, 47),
	RGB(244, 204, 140),
	RGB(255, 192, 64),
	RGB(230, 98, 64),
	RGB(95, 194, 209),
	RGB(203, 126, 222),
	RGB(255, 144, 161),
}

for row = 0, 2 do
	local y = 2.65 + row * 1.48

	block(vending, "Shelf" .. tostring(row + 1),
		V(3.12, 0.12, 0.23),
		V(0.52, y, -1.545), steel, M.Metal)

	for column = 0, 2 do
		local index = row * 3 + column + 1
		block(vending, "Meal" .. tostring(index),
			V(0.75, 0.84, 0.18),
			V(-0.47 + column * 0.99, y + 0.48, -1.57),
			foodColors[index])
	end
end

add(vending, "Glass", "Block", V(3.25, 4.88, 0.08),
	CF(0.52, 4.77, -1.76), RGB(168, 230, 250), M.Glass, 0.65)

block(vending, "Keypad", V(0.93, 2.50, 0.20),
	V(-1.83, 4.96, -1.48), dark)

block(vending, "Display", V(0.71, 0.37, 0.08),
	V(-1.83, 5.86, -1.615), mint, M.Neon)

for row = 0, 2 do
	block(vending, "KeyRow" .. tostring(row + 1),
		V(0.64, 0.19, 0.10),
		V(-1.83, 5.30 - row * 0.36, -1.625),
		if row == 2 then RGB(108, 225, 143) else steel)
end

block(vending, "PaymentSlot", V(0.78, 0.15, 0.14),
	V(-1.83, 3.35, -1.52), mint, M.Neon)

block(vending, "PickupRecess", V(3.74, 1.29, 0.17),
	V(0.18, 1.25, -1.465), dark)

add(vending, "PickupFlap", "Block", V(3.43, 0.86, 0.15),
	CF(0.18, 1.34, -1.645) * rot(rad(-7), 0, 0),
	RGB(94, 111, 130), M.Metal)

block(vending, "PickupLip", V(3.81, 0.15, 0.32),
	V(0.18, 0.58, -1.64), steel, M.Metal)

-- Spice rack | 28 parts
local rack = model("Spice Rack")
local walnut = RGB(118, 71, 43)
local oak = RGB(181, 120, 69)
local honey = RGB(214, 155, 91)

block(rack, "Body", V(4.58, 6.76, 0.29),
	V(0, 3.50, 1.155), walnut, M.WoodPlanks)

for _, side in ipairs({-1, 1}) do
	block(rack, if side < 0 then "RightPost" else "LeftPost",
		V(0.25, 7, 2.48), V(side * 2.375, 3.50, 0),
		oak, M.Wood)
end

block(rack, "Crown", V(4.56, 0.24, 2.55),
	V(0, 6.88, -0.025), honey, M.Wood)

local spiceColors = {
	RGB(211, 55, 35),
	RGB(244, 178, 31),
	RGB(110, 155, 67),
	RGB(175, 87, 39),
	RGB(239, 124, 35),
	RGB(104, 76, 54),
	RGB(152, 183, 76),
	RGB(178, 69, 98),
	RGB(247, 220, 161),
}

for row = 0, 2 do
	local shelfY = 0.16 + row * 2.18

	block(rack, "Shelf" .. tostring(row + 1),
		V(4.58, 0.26, 2.50),
		V(0, shelfY, -0.05), oak, M.Wood)

	block(rack, "ShelfTrim" .. tostring(row + 1),
		V(4.46, 0.16, 0.13),
		V(0, shelfY + 0.16, -1.235), honey, M.Wood)

	for column = 0, 2 do
		local index = row * 3 + column + 1
		local x = (column - 1) * 1.39
		local h = 1.28 + ((index * 2) % 3) * 0.12
		local bottom = shelfY + 0.13

		upright(rack, "SpiceJar" .. tostring(index),
			h, 1.08, V(x, bottom + h / 2, -0.23),
			spiceColors[index])

		upright(rack, "JarLid" .. tostring(index),
			0.22, 1.15, V(x, bottom + h + 0.08, -0.23),
			if index % 2 == 0 then RGB(244, 202, 115) else milk,
			M.Metal)
	end
end

-- Mystery box | 12 parts
local mystery = model("Mystery Box")
local purple = RGB(124, 63, 205)
local violet = RGB(164, 91, 239)
local plum = RGB(83, 39, 147)
local lemon = RGB(255, 221, 55)

block(mystery, "Body", V(2.87, 2.66, 2.74),
	V(0, 1.43, 0.085), purple)

block(mystery, "Base", V(2.96, 0.22, 2.89),
	V(0, 0.11, 0.055), plum)

block(mystery, "Lid", V(3, 0.34, 2.94),
	V(0, 2.83, 0.03), violet)

block(mystery, "LidBand", V(2.94, 0.13, 2.85),
	V(0, 2.61, 0.055), plum)

block(mystery, "QuestionTop", V(1.21, 0.29, 0.16),
	V(0, 2.26, -1.405), lemon)

block(mystery, "QuestionLeft", V(0.29, 0.40, 0.15),
	V(0.46, 1.915, -1.41), lemon)

block(mystery, "QuestionRight", V(0.29, 0.58, 0.15),
	V(-0.46, 1.825, -1.41), lemon)

block(mystery, "QuestionBend", V(0.75, 0.28, 0.17),
	V(-0.23, 1.395, -1.405), lemon)

block(mystery, "QuestionStem", V(0.29, 0.30, 0.15),
	V(0, 1.105, -1.41), lemon)

block(mystery, "QuestionDot", V(0.34, 0.34, 0.18),
	V(0, 0.625, -1.41), gold)

for _, side in ipairs({-1, 1}) do
	add(mystery, if side < 0 then "RightStud" else "LeftStud",
		"Block", V(0.19, 0.19, 0.12),
		CF(side * 1.13, 0.53, -1.335) * rot(0, 0, rad(45)),
		RGB(215, 173, 255))
end

return {
	Buddies = {
		pea,
		nugget,
		meatball,
		burrito,
		pie,
		lasagne,
	},
	Vending = vending,
	SpiceRack = rack,
	MysteryBox = mystery,
}
