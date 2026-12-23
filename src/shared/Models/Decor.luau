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
type Prop = {
	Name: string,
	Parts: {Part},
}

local V = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad
local RGB = Color3.fromRGB

local plastic = Enum.Material.SmoothPlastic
local wood = Enum.Material.Wood
local metal = Enum.Material.Metal
local neon = Enum.Material.Neon
local fabric = Enum.Material.Fabric
local glass = Enum.Material.Glass

local cream = RGB(255, 235, 194)
local ivory = RGB(255, 248, 222)
local red = RGB(209, 61, 46)
local cherry = RGB(157, 39, 35)
local butter = RGB(255, 201, 76)
local teal = RGB(38, 151, 145)
local deepTeal = RGB(25, 86, 85)
local walnut = RGB(113, 67, 43)
local oak = RGB(184, 121, 73)
local dark = RGB(39, 39, 46)
local steel = RGB(154, 169, 166)
local silver = RGB(216, 222, 209)
local copper = RGB(196, 104, 54)
local green = RGB(69, 139, 76)
local lime = RGB(134, 185, 76)
local forest = RGB(37, 100, 67)
local orange = RGB(255, 135, 45)
local pink = RGB(255, 75, 171)
local violet = RGB(157, 77, 255)
local cyan = RGB(67, 243, 237)
local radioactive = RGB(151, 255, 53)

local function prop(name: string): Prop
	return {Name = name, Parts = {}}
end

local function put(
	p: Prop,
	name: string,
	shape: Shape,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	transparency: number?
)
	local part: Part = {
		Name = name,
		Shape = shape,
		Size = size,
		CFrame = cf,
		Color = color,
		Material = material or plastic,
		Transparency = transparency,
	}
	table.insert(p.Parts, part)
end

local function block(
	p: Prop, name: string,
	x: number, y: number, z: number,
	w: number, h: number, d: number,
	color: Color3, material: Enum.Material?,
	roll: number?
)
	put(p, name, "Block", V(w, h, d),
		CF(x, y, z) * A(0, 0, rad(roll or 0)), color, material)
end

local function upright(
	p: Prop, name: string,
	x: number, y: number, z: number,
	h: number, diameter: number,
	color: Color3, material: Enum.Material?
)
	put(p, name, "Cylinder", V(h, diameter, diameter),
		CF(x, y, z) * A(0, 0, rad(90)), color, material)
end

local function disc(
	p: Prop, name: string,
	x: number, y: number, z: number,
	diameter: number, depth: number,
	color: Color3, material: Enum.Material?
)
	put(p, name, "Cylinder", V(depth, diameter, diameter),
		CF(x, y, z) * A(0, rad(90), 0), color, material)
end

local function ball(
	p: Prop, name: string,
	x: number, y: number, z: number,
	diameter: number, color: Color3, material: Enum.Material?
)
	put(p, name, "Ball", V(diameter, diameter, diameter),
		CF(x, y, z), color, material)
end

local function bar(
	p: Prop, name: string,
	x1: number, y1: number, x2: number, y2: number,
	z: number, thickness: number, depth: number,
	color: Color3, material: Enum.Material?
)
	local dx = x2 - x1
	local dy = y2 - y1
	put(p, name, "Block",
		V(math.sqrt(dx * dx + dy * dy) + 0.045, thickness, depth),
		CF((x1 + x2) / 2, (y1 + y2) / 2, z)
			* A(0, 0, math.atan2(dy, dx)),
		color, material)
end

local function wedge(
	p: Prop, name: string,
	size: Vector3, cf: CFrame,
	color: Color3, material: Enum.Material?
)
	put(p, name, "Wedge", size, cf, color, material)
end

-- Fluted ceramic tub with a fan of broad, angular leaves.
local Planter = prop("Courtyard Planter")
do
	local p = Planter
	upright(p, "Foot", 0, 0.13, 0, 0.26, 2.2, deepTeal)
	upright(p, "CeramicTub", 0, 0.93, 0, 1.5, 2.65, teal)
	upright(p, "ButterStripe", 0, 1.47, 0, 0.16, 2.76, butter)
	upright(p, "RolledRim", 0, 1.75, 0, 0.29, 3, cream)
	upright(p, "Soil", 0, 1.9, 0, 0.13, 2.57, walnut)

	local function leaf(
		name: string, x: number, y: number, z: number,
		w: number, h: number, d: number,
		pitch: number, yaw: number, roll: number, color: Color3
	)
		put(p, name, "Block", V(w, h, d),
			CF(x, y, z) * A(rad(pitch), rad(yaw), rad(roll)),
			color, plastic)
	end

	leaf("Crown", 0.08, 3.42, 0.16, 0.64, 3.04, 0.32, -5, 12, -5, forest)
	leaf("LeftFrond", 0.67, 3.05, 0.05, 0.65, 2.58, 0.35, 4, -9, -22, green)
	leaf("RightFrond", -0.68, 3.1, 0.12, 0.62, 2.65, 0.36, 8, 10, 23, lime)
	leaf("FrontFrond", -0.13, 2.88, -0.67, 0.76, 2.27, 0.31, -26, -12, 7, green)
	leaf("BackFrond", 0.2, 2.99, 0.68, 0.71, 2.4, 0.33, 25, 8, -9, lime)
	leaf("YoungLeaf", 0.59, 2.62, -0.62, 0.57, 1.68, 0.29, -24, 16, -25, lime)
	leaf("OuterLeaf", -0.65, 2.58, -0.56, 0.55, 1.66, 0.32, -20, -12, 29, forest)
end

-- Vinyl diner booth with a cream welt and recessed walnut plinth.
local Bench = prop("Tomato Vinyl Bench")
do
	local p = Bench
	block(p, "RecessedPlinth", 0, 0.34, 0.08, 5.55, 0.68, 1.62, walnut, wood)
	block(p, "SeatApron", 0, 0.83, 0, 5.92, 0.38, 1.94, cherry)
	block(p, "SeatWelt", 0, 1.045, -0.03, 6, 0.13, 1.94, cream)
	block(p, "VinylSeat", 0, 1.29, -0.06, 5.94, 0.41, 1.88, red)
	block(p, "BackShell", 0, 1.97, 0.8, 5.98, 1.96, 0.4, cherry)
	block(p, "PaddedBack", 0, 2.2, 0.53, 5.86, 1.43, 0.37, red)
	block(p, "TopWelt", 0, 2.93, 0.63, 5.97, 0.14, 0.62, cream)
	block(p, "CentreStripe", 0, 2.2, 0.315, 0.17, 1.32, 0.09, butter)
	block(p, "KickPlate", 0, 0.35, -0.755, 5.32, 0.19, 0.09, steel, metal)
end

-- Four pedestal stools surrounding a laminate café table.
local TableSet = prop("Lunch Special Table Set")
do
	local p = TableSet
	upright(p, "TableFoot", 0, 0.105, 0, 0.21, 1.87, deepTeal, metal)
	upright(p, "TablePedestal", 0, 1.27, 0, 2.27, 0.42, steel, metal)
	upright(p, "ChromeEdge", 0, 2.43, 0, 0.23, 4.5, teal, metal)
	upright(p, "LaminateTop", 0, 2.575, 0, 0.12, 4.41, cream)

	for i = 1, 4 do
		local angle = (i - 1) * math.pi / 2
		local x = math.cos(angle) * 3.2
		local z = math.sin(angle) * 3.2
		upright(p, "StoolBase" .. i, x, 0.72, z, 1.44, 0.58, deepTeal, metal)
		upright(p, "StoolSeat" .. i, x, 1.535, z, 0.29, 1.53,
			if i % 2 == 0 then red else teal)
	end

	block(p, "ServingTray", -0.13, 2.69, -0.15, 2.63, 0.12, 1.68, red)
	upright(p, "PaperPlate", 0.32, 2.79, -0.19, 0.1, 1.3, ivory)
	upright(p, "BottomBun", 0.32, 2.89, -0.19, 0.14, 0.95, oak)
	upright(p, "Patty", 0.32, 3.015, -0.19, 0.14, 1.01, walnut)
	block(p, "Cheese", 0.32, 3.105, -0.19, 0.83, 0.065, 0.83, butter)
	upright(p, "SesameBun", 0.32, 3.22, -0.19, 0.19, 0.98, butter)
	upright(p, "SodaCup", -0.94, 3.015, -0.1, 0.55, 0.52, teal)
	upright(p, "SodaLid", -0.94, 3.325, -0.1, 0.09, 0.6, ivory)
end

-- Swing-top bin with a discarded, half-open takeaway carton.
local TrashCan = prop("Overflowing Takeaway Bin")
do
	local p = TrashCan
	block(p, "RubberFoot", 0, 0.105, 0, 1.83, 0.21, 1.83, dark)
	block(p, "EnamelBody", 0, 1.36, 0, 1.9, 2.4, 1.9, teal, metal)
	block(p, "FrontInset", 0, 1.42, -0.968, 1.46, 1.89, 0.064, deepTeal)
	block(p, "RolledLip", 0, 2.64, 0, 2, 0.23, 2, cream)
	block(p, "DarkOpening", 0, 2.785, 0, 1.74, 0.08, 1.74, dark)
	put(p, "Carton", "Block", V(1.29, 0.56, 1.03),
		CF(0.1, 3.005, -0.09) * A(rad(-9), rad(13), rad(-11)), ivory)
	put(p, "CartonLid", "Block", V(1.32, 0.095, 1.04),
		CF(0.09, 3.36, 0.06) * A(rad(-19), rad(13), rad(-10)), red)
	put(p, "CrumpledWrapper", "Block", V(0.51, 0.42, 0.48),
		CF(-0.62, 2.99, 0.49) * A(rad(19), rad(27), rad(21)), butter)
end

-- Ceiling attachment at the origin. The luminous globe ends at -9.
local Lamp = prop("Buttercup Pendant")
do
	local p = Lamp
	upright(p, "CeilingRose", 0, -0.115, 0, 0.23, 0.9, walnut, wood)
	upright(p, "Cord", 0, -3.82, 0, 7.3, 0.085, dark)
	upright(p, "Socket", 0, -7.51, 0, 0.48, 0.57, deepTeal, metal)
	upright(p, "ShadeCrown", 0, -7.91, 0, 0.49, 1.74, red, metal)
	upright(p, "WideShade", 0, -8.19, 0, 0.23, 3.14, butter, metal)
	ball(p, "Bulb", 0, -8.55, 0, 0.9, RGB(255, 231, 155), neon)
end

-- Microwave-themed arcade cabinet with a recessed oven window.
local Arcade = prop("Midnight Microwave Arcade")
do
	local p = Arcade
	block(p, "KickBase", 0, 0.18, 0, 3.32, 0.36, 2.86, dark)
	block(p, "LowerCabinet", 0, 1.78, 0.13, 3.14, 2.94, 2.55, teal)
	block(p, "CoinPanel", 0, 1.79, -1.185, 1.17, 1.31, 0.12, deepTeal, metal)
	block(p, "CoinSlot", 0, 2.01, -1.275, 0.51, 0.12, 0.08, butter, neon)

	wedge(p, "ControlSlope", V(3.35, 0.58, 2.85),
		CF(0, 3.48, -0.075), red)
	block(p, "ControlLip", 0, 3.25, -1.425, 3.39, 0.18, 0.15, butter, neon)

	block(p, "OvenHousing", 0, 4.96, 0.33, 3.32, 2.68, 2.22, cream)
	block(p, "DoorGasket", 0.38, 4.99, -0.84, 2.28, 2.09, 0.16, dark)
	block(p, "OvenWindow", 0.38, 4.99, -0.955, 2.02, 1.81, 0.1, deepTeal, glass)
	block(p, "PixelMeal", 0.38, 4.81, -1.035, 1.28, 0.36, 0.08, orange, neon)
	block(p, "TimerDisplay", -1.16, 5.57, -0.855, 0.67, 0.44, 0.19, cyan, neon)
	disc(p, "TimerDial", -1.16, 4.69, -0.965, 0.56, 0.33, red, metal)

	block(p, "Marquee", 0, 6.56, 0.1, 3.4, 0.88, 2.71, red)
	block(p, "MarqueeGlow", 0, 6.55, -1.295, 3.09, 0.54, 0.12, butter, neon)
	block(p, "LeftNeonTrim", 1.61, 4.95, -0.846, 0.12, 2.4, 0.17, cyan, neon)
	block(p, "RightNeonTrim", -1.61, 4.95, -0.846, 0.12, 2.4, 0.17, cyan, neon)
end

local WallDecor: {Prop} = {}

local function wall(name: string): Prop
	local p = prop(name)
	table.insert(WallDecor, p)
	return p
end

local function clockFace(p: Prop, x: number, y: number, diameter: number)
	local r = diameter / 2
	disc(p, "ClockRim", x, y, -0.135, diameter, 0.25, red)
	disc(p, "ClockFace", x, y, -0.29, diameter - 0.19, 0.09, ivory)
	bar(p, "HourHand", x, y, x + r * 0.43, y + r * 0.27,
		-0.365, 0.085, 0.065, dark)
	bar(p, "MinuteHand", x, y, x - r * 0.19, y + r * 0.69,
		-0.425, 0.065, 0.06, dark)
end

-- 01 Student Flat
do
	local p = wall("Student Flat")
	bar(p, "DroopingStringLeft", -5.95, 1.47, -0.55, 0.95,
		-0.095, 0.055, 0.08, walnut)
	bar(p, "DroopingStringRight", -0.55, 0.95, 5.87, 1.43,
		-0.105, 0.055, 0.09, walnut)

	local flags = {
		{-4.92, 1.02, -9},
		{-3.04, 0.83, 8},
		{-1.1, 0.64, -13},
		{1.13, 0.72, 7},
		{3.18, 0.86, -7},
		{5.03, 1.01, 12},
	}
	local flagColors = {red, butter, teal, red, butter, teal}
	for i, f in ipairs(flags) do
		wedge(p, "CrookedPennant" .. i, V(0.085, 0.84, 0.79),
			CF(f[1], f[2], -0.19)
				* A(0, 0, rad(f[3]))
				* A(0, rad(90), 0)
				* A(rad(180), 0, 0),
			flagColors[i])
	end

	bar(p, "SaggingShelfLeft", -5.27, -0.99, -0.04, -1.32,
		-0.325, 0.17, 0.63, oak, wood)
	bar(p, "SaggingShelfRight", -0.04, -1.32, 5.17, -1.02,
		-0.335, 0.17, 0.65, oak, wood)

	local cups = {
		{-3.74, -0.64},
		{-1.64, -0.77},
		{2.93, -0.7},
	}
	for i, c in ipairs(cups) do
		upright(p, "NoodleCup" .. i, c[1], c[2], -0.34,
			0.73, 0.57, if i == 2 then butter else red)
		upright(p, "FoilLid" .. i, c[1], c[2] + 0.385, -0.34,
			0.085, 0.65, ivory)
	end
end

-- 02 Family Kitchen
do
	local p = wall("Family Kitchen")
	clockFace(p, 0, 0.05, 2.48)

	disc(p, "LargePlate", 4.17, 0.23, -0.13, 2.16, 0.23, teal)
	disc(p, "LargePlateWell", 4.17, 0.23, -0.275, 1.69, 0.09, cream)
	disc(p, "SmallPlate", 2.34, -0.76, -0.16, 1.19, 0.25, red)
	disc(p, "SmallPlateWell", 2.34, -0.76, -0.325, 0.85, 0.1, ivory)

	block(p, "DrawingPaper", -3.91, 0, -0.08, 3.18, 2.63, 0.12, ivory, plastic, -5)
	block(p, "Tape", -3.82, 1.27, -0.17, 0.74, 0.23, 0.08, butter, plastic, -12)
	disc(p, "CrayonSun", -3.85, 0.19, -0.19, 1.05, 0.09, butter)
	for i = 1, 5 do
		local a = (i - 1) * 2 * math.pi / 5 + 0.17
		local dx, dy = math.cos(a), math.sin(a)
		bar(p, "SunRay" .. i,
			-3.85 + dx * 0.64, 0.19 + dy * 0.64,
			-3.85 + dx * 0.96, 0.19 + dy * 0.96,
			-0.21, 0.105, 0.08, orange)
	end
end

-- 03 Office Break Room
do
	local p = wall("Office Break Room")
	clockFace(p, 4.56, 0.02, 2.69)
	block(p, "NoticeFrame", -1.66, 0, -0.115, 7.96, 3.07, 0.21, walnut, wood)
	block(p, "CorkBoard", -1.66, 0, -0.25, 7.65, 2.76, 0.1, oak)

	local notes = {
		{-4.62, 0.62, 7},
		{-3.31, -0.54, -8},
		{-2.36, 0.61, -4},
		{-0.95, -0.52, 9},
		{0.04, 0.61, -7},
		{1.29, -0.41, 5},
	}
	local colors = {butter, ivory, pink, butter, cream, teal}
	for i, n in ipairs(notes) do
		block(p, "StickyNote" .. i, n[1], n[2], -0.345,
			0.99, 0.94, 0.065, colors[i], plastic, n[3])
	end
	for i = 1, 4 do
		local n = notes[i]
		disc(p, "PushPin" .. i, n[1], n[2] + 0.29, -0.425,
			0.13, 0.12, if i % 2 == 0 then red else teal)
	end
end

-- 04 Petrol Station
do
	local p = wall("Petrol Station")
	bar(p, "ArrowShaft", -5.85, 0.04, -2.57, 0.04,
		-0.24, 0.23, 0.23, red, neon)
	bar(p, "ArrowUpper", -3.6, 1.02, -2.42, 0.04,
		-0.265, 0.24, 0.26, red, neon)
	bar(p, "ArrowLower", -3.6, -0.94, -2.42, 0.04,
		-0.29, 0.24, 0.29, red, neon)

	disc(p, "FuelGaugeCase", 0.16, 0, -0.15, 2.72, 0.27, deepTeal, metal)
	disc(p, "FuelGaugeFace", 0.16, 0, -0.325, 2.4, 0.11, cream)
	for i = 0, 4 do
		local a = rad(25 + i * 32.5)
		local dx, dy = math.cos(a), math.sin(a)
		bar(p, "FuelTick" .. i,
			0.16 + dx * 0.8, dy * 0.8,
			0.16 + dx * 1.04, dy * 1.04,
			-0.42, 0.095, 0.075,
			if i == 0 then red else dark)
	end
	bar(p, "FuelNeedle", 0.16, -0.23, 0.86, 0.52,
		-0.5, 0.105, 0.08, red)
	disc(p, "NeedleHub", 0.16, -0.23, -0.56, 0.29, 0.12, dark)

	disc(p, "Tyre", 4.4, 0, -0.24, 3.02, 0.46, dark)
	disc(p, "WheelRim", 4.4, 0, -0.5, 1.91, 0.12, steel, metal)
	disc(p, "WheelRecess", 4.4, 0, -0.58, 1.44, 0.08, deepTeal)
	disc(p, "HubCap", 4.4, 0, -0.64, 0.73, 0.1, silver, metal)
end

-- 05 Restaurant
do
	local p = wall("Restaurant")
	block(p, "UtensilRail", 0, 1.15, -0.14, 11.76, 0.18, 0.25, steel, metal)
	block(p, "KnifeRail", -0.13, 0.47, -0.17, 3.31, 0.31, 0.26, walnut, wood)

	for i = 1, 2 do
		local x = 2.87 + (i - 1) * 2.02
		local y = if i == 1 then -0.45 else -0.24
		block(p, "PanHandle" .. i, x, 0.62, -0.32, 0.21, 1.36, 0.17, dark, metal)
		disc(p, "FryingPan" .. i, x, y, -0.35, 1.78, 0.34, dark, metal)
		disc(p, "PanBase" .. i, x, y, -0.55, 1.38, 0.1, steel, metal)
	end

	for i = 1, 3 do
		local x = -1.14 + (i - 1) * 1.01
		block(p, "KnifeGrip" .. i, x, 0.76, -0.375, 0.23, 0.75, 0.16, walnut, wood)
		wedge(p, "KnifeBlade" .. i, V(0.105, 1.34, 0.46),
			CF(x, -0.29, -0.37) * A(0, rad(90), 0) * A(rad(180), 0, 0),
			silver, metal)
	end

	block(p, "CopperPotHandle", -4.16, 0.59, -0.24, 0.27, 1.31, 0.25, walnut, wood)
	disc(p, "CopperStockPot", -4.16, -0.37, -0.35, 2.28, 0.55, copper, metal)
end

-- 06 Industrial
do
	local p = wall("Industrial")
	block(p, "MainPipe", 0, 0.63, -0.24, 11.95, 0.36, 0.43, steel, metal)
	block(p, "ReturnPipe", 0, -0.88, -0.18, 11.29, 0.25, 0.32, deepTeal, metal)
	block(p, "Riser", 4.91, -0.12, -0.27, 0.36, 1.85, 0.41, steel, metal)

	for i, x in ipairs({-5.21, -2.67, 2.63, 4.91}) do
		block(p, "PipeCollar" .. i, x, 0.63, -0.255,
			0.27, 0.54, 0.5, dark, metal)
	end

	disc(p, "ValveBody", 0, 0.04, -0.32, 2.58, 0.29, red, metal)
	disc(p, "ValveRecess", 0, 0.04, -0.5, 2.11, 0.11, deepTeal, metal)
	for i = 0, 2 do
		block(p, "ValveSpoke" .. i, 0, 0.04, -0.58,
			2.13, 0.13, 0.085, red, metal, i * 60)
	end
	disc(p, "ValveNut", 0, 0.04, -0.64, 0.48, 0.11, silver, metal)
	block(p, "BeaconMount", -4.09, 0.905, -0.28, 1.14, 0.22, 0.54, dark, metal)
	upright(p, "WarningLight", -4.09, 1.275, -0.29, 0.57, 0.56, orange, neon)
end

-- 07 Laboratory
do
	local p = wall("Laboratory")
	block(p, "MonitorCase", 2.79, 0.07, -0.14, 5.49, 2.76, 0.26, silver, metal)
	block(p, "GraphScreen", 2.79, 0.07, -0.31, 5.14, 2.43, 0.12, deepTeal)
	local graph = {
		{0.52, -0.37},
		{1.33, -0.37},
		{1.94, 0.72},
		{2.67, -0.77},
		{3.44, 0.36},
		{4.12, -0.13},
		{5.03, 0.41},
	}
	for i = 1, #graph - 1 do
		local a, b = graph[i], graph[i + 1]
		bar(p, "Signal" .. i, a[1], a[2], b[1], b[2],
			-0.435 - i * 0.008, 0.085, 0.075, cyan, neon)
	end

	block(p, "FlaskShelf", -3.32, -1.08, -0.33, 5.13, 0.17, 0.65, steel, metal)
	for i = 1, 3 do
		local x = -4.95 + (i - 1) * 1.63
		local color = if i == 1 then cyan elseif i == 2 then radioactive else violet
		upright(p, "FlaskBody" .. i, x, -0.54, -0.33, 0.93, 0.61, color, glass)
		upright(p, "FlaskNeck" .. i, x, 0.2, -0.33, 0.65, 0.26, silver, glass)
	end
	block(p, "LabScreen", -3.32, 1.07, -0.14, 4.82, 0.69, 0.25, teal, neon)
end

-- 08 Nuclear
do
	local p = wall("Nuclear")
	block(p, "HazardSign", 0, 0, -0.1, 3.23, 3.18, 0.18, butter, metal)
	disc(p, "TrefoilHub", 0, 0, -0.245, 0.47, 0.12, dark)

	for i = 0, 2 do
		local a = rad(90 + i * 120)
		local x, y = math.cos(a) * 0.91, math.sin(a) * 0.91
		put(p, "TrefoilBlade" .. i, "Block", V(1.02, 0.78, 0.12),
			CF(x, y, -0.245) * A(0, 0, a - math.pi / 2), dark)
	end

	for i = 1, 2 do
		local x = -5.18 + (i - 1) * 1.52
		upright(p, "GlowingTube" .. i, x, 0, -0.32, 2.37, 0.51, radioactive, neon)
		upright(p, "TubeTop" .. i, x, 1.25, -0.32, 0.25, 0.63, steel, metal)
		upright(p, "TubeBottom" .. i, x, -1.25, -0.32, 0.25, 0.63, steel, metal)
	end

	disc(p, "DosimeterCase", 4.09, 0, -0.18, 2.83, 0.34, dark, metal)
	disc(p, "DosimeterFace", 4.09, 0, -0.385, 2.47, 0.12, cream)
	bar(p, "DangerBand", 3.17, 0.61, 3.6, 0.97, -0.475, 0.18, 0.075, red)
	bar(p, "DoseNeedle", 4.09, -0.32, 3.52, 0.72, -0.555, 0.11, 0.09, red)
	disc(p, "DoseHub", 4.09, -0.32, -0.63, 0.33, 0.12, deepTeal)
end

-- 09 Plasma
do
	local p = wall("Plasma")
	local wave = {
		{-5.95, -0.17},
		{-4.31, 0.98},
		{-2.68, -0.92},
		{-1.03, 0.68},
		{0.85, -0.72},
		{2.53, 0.97},
		{4.29, -0.89},
		{5.95, 0.26},
	}
	for i = 1, #wave - 1 do
		local a, b = wave[i], wave[i + 1]
		bar(p, "PinkWave" .. i, a[1], a[2], b[1], b[2],
			-0.16 - (i % 2) * 0.04, 0.145, 0.17, pink, neon)
	end

	local pulse = {
		{-5.77, 0.71},
		{-3.21, -0.56},
		{-0.34, 1.06},
		{2.78, -0.62},
		{5.67, 0.96},
	}
	for i = 1, #pulse - 1 do
		local a, b = pulse[i], pulse[i + 1]
		bar(p, "VioletWave" .. i, a[1], a[2], b[1], b[2],
			-0.345 - (i % 2) * 0.04, 0.105, 0.12, violet, neon)
	end

	local orbs = {
		{-4.31, 0.98},
		{-2.68, -0.92},
		{-0.34, 1.06},
		{2.53, 0.97},
		{4.29, -0.89},
	}
	for i, o in ipairs(orbs) do
		ball(p, "PlasmaOrb" .. i, o[1], o[2], -0.4,
			if i == 3 then 0.58 else 0.43,
			if i % 2 == 0 then pink else cyan, neon)
	end
end

-- 10 Black Hole
do
	local p = wall("Black Hole")
	local black = RGB(9, 7, 17)
	local ember = RGB(255, 79, 21)
	local gold = RGB(255, 182, 55)

	-- A shallow silhouette extends the apparent diameter of the core.
	disc(p, "EventHorizon", 0, 0, -0.19, 2.3, 0.32, black)
	ball(p, "BlackBall", 0, 0, -0.36, 0.66, black)

	local points = {
		{-4.82, -0.44},
		{-3.69, 0.24},
		{-1.57, 0.91},
		{1.12, 1.14},
		{3.67, 0.99},
		{4.82, 0.44},
		{3.69, -0.24},
		{1.57, -0.91},
		{-1.12, -1.14},
		{-3.67, -0.99},
	}
	for i = 1, #points do
		local a = points[i]
		local b = points[i % #points + 1]
		local front = i >= 6
		local z = if front then -0.49 else -0.09
		local color = if front then gold elseif i % 2 == 0 then orange else ember
		bar(p, "AccretionArc" .. i,
			a[1], a[2], b[1], b[2],
			z - (i % 2) * 0.04,
			if front then 0.22 else 0.16,
			if front then 0.17 else 0.12,
			color, neon)
	end

	ball(p, "StarA", -5.66, 1.08, -0.19, 0.19, ivory, neon)
	ball(p, "StarB", -4.91, -1.27, -0.2, 0.13, cyan, neon)
	ball(p, "StarC", 5.73, -0.83, -0.18, 0.21, ivory, neon)
	ball(p, "StarD", 4.79, 1.39, -0.16, 0.14, butter, neon)
end

return {
	Planter = Planter,
	Bench = Bench,
	TableSet = TableSet,
	TrashCan = TrashCan,
	Lamp = Lamp,
	Arcade = Arcade,
	WallDecor = WallDecor,
}
