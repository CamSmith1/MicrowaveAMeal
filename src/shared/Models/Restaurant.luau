--!strict
-- Furniture for the restaurant. Every prop stands on the floor (or table top) at the origin and faces -Z.
local ModelBuilder = require(script.Parent.Parent.ModelBuilder)

export type Prop = { Name: string, Parts: { ModelBuilder.PartData } }

local rgb = Color3.fromRGB
local PLASTIC, METAL, WOOD, NEON, GLASS = Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Wood, Enum.Material.Neon, Enum.Material.Glass
local RED, CHERRY, CREAM, TEAL, DEEP = rgb(204, 52, 44), rgb(150, 36, 34), rgb(255, 240, 212), rgb(46, 150, 146), rgb(24, 84, 84)
local CHROME, STEEL, DARK, WOODEN, BUTTER = rgb(214, 220, 226), rgb(168, 176, 184), rgb(34, 30, 34), rgb(122, 74, 44), rgb(255, 204, 82)
local GREEN, BROWN, WHITE = rgb(110, 180, 70), rgb(112, 66, 40), rgb(248, 248, 244)

local parts: { ModelBuilder.PartData } = {}

local function add(shape: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?, transparency: number?)
	table.insert(parts, { Name = "Piece", Shape = shape, Size = size, CFrame = cframe, Color = color, Material = material or PLASTIC, Transparency = transparency })
end
-- Position of the centre, then size.
local function box(x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, material: Enum.Material?, transparency: number?)
	add("Block", Vector3.new(w, h, d), CFrame.new(x, y, z), color, material, transparency)
end
local function pole(x: number, y: number, z: number, height: number, diameter: number, color: Color3, material: Enum.Material?, transparency: number?)
	add("Cylinder", Vector3.new(height, diameter, diameter), CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2), color, material, transparency)
end
local function disc(x: number, y: number, z: number, diameter: number, depth: number, color: Color3, material: Enum.Material?)
	add("Cylinder", Vector3.new(depth, diameter, diameter), CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0), color, material)
end
local function ball(x: number, y: number, z: number, diameter: number, color: Color3, material: Enum.Material?, transparency: number?)
	add("Ball", Vector3.one * diameter, CFrame.new(x, y, z), color, material, transparency)
end

local function prop(name: string, draw: () -> ()): Prop
	parts = {}
	draw()
	return { Name = name, Parts = parts }
end

-- Napkins, ketchup and mustard, wherever people eat.
local function sauces(x: number, y: number, z: number)
	box(x, y + 0.32, z, 0.5, 0.64, 0.42, CHROME, METAL)
	box(x, y + 0.62, z, 0.36, 0.12, 0.3, WHITE)
	pole(x + 0.52, y + 0.32, z, 0.64, 0.28, RED)
	pole(x + 0.52, y + 0.72, z, 0.2, 0.12, RED)
	pole(x + 0.84, y + 0.32, z, 0.64, 0.28, BUTTER)
	pole(x + 0.84, y + 0.72, z, 0.2, 0.12, BUTTER)
end

local function burger(x: number, y: number, z: number)
	pole(x, y + 0.05, z, 0.1, 1.2, WHITE)
	pole(x, y + 0.18, z, 0.16, 0.8, rgb(214, 144, 74))
	pole(x, y + 0.31, z, 0.12, 0.88, BROWN)
	box(x, y + 0.4, z, 0.78, 0.06, 0.78, BUTTER)
	pole(x, y + 0.47, z, 0.1, 0.9, GREEN)
	pole(x, y + 0.62, z, 0.22, 0.8, rgb(226, 158, 84))
end

local function soda(x: number, y: number, z: number, color: Color3)
	pole(x, y + 0.36, z, 0.72, 0.46, color)
	pole(x, y + 0.75, z, 0.07, 0.52, WHITE)
	pole(x + 0.06, y + 0.98, z, 0.5, 0.07, RED)
end

return {
	-- Two benches and a table, 8.2 wide. The window side is +Z.
	Booth = prop("Booth", function()
		for _, side in { -1, 1 } do
			box(side * 3.05, 0.62, 0, 1.9, 1.24, 4.7, CHERRY)
			box(side * 3.05, 0.2, 0, 2, 0.4, 4.8, DARK)
			box(side * 3, 1.42, 0, 2.05, 0.42, 4.8, RED)
			box(side * 3.92, 2.75, 0, 0.42, 2.9, 4.8, CHERRY)
			box(side * 3.62, 2.85, 0, 0.36, 2.2, 4.6, RED)
			for i = -1, 1 do
				box(side * 3.42, 2.85, i * 1.5, 0.08, 2.1, 0.1, CHERRY)
			end
			box(side * 3.85, 4.26, 0, 0.66, 0.16, 4.86, CREAM)
			box(side * 1.98, 1.42, 0, 0.06, 0.16, 4.8, CREAM)
		end
		box(0, 0.12, 0.2, 1.8, 0.24, 1.8, CHROME, METAL)
		pole(0, 1.4, 0.2, 2.5, 0.4, CHROME, METAL)
		box(0, 2.66, 0.1, 3.1, 0.2, 4.4, CHROME, METAL)
		box(0, 2.76, 0.1, 2.96, 0.14, 4.26, CREAM)
		sauces(-0.4, 2.83, 1.7)
		burger(-0.7, 2.83, -0.9)
		soda(0.35, 2.83, -1.4, TEAL)
		burger(0.75, 2.83, 0.45)
		soda(-0.35, 2.83, 0.3, RED)
	end),

	Stool = prop("Stool", function()
		pole(0, 0.08, 0, 0.16, 1.5, CHROME, METAL)
		pole(0, 1.1, 0, 2, 0.32, CHROME, METAL)
		pole(0, 0.75, 0, 0.12, 1, CHROME, METAL)
		pole(0, 2.12, 0, 0.18, 1.62, CHROME, METAL)
		pole(0, 2.36, 0, 0.36, 1.56, RED)
	end),

	Register = prop("Cash register", function()
		box(0, 0.25, 0, 1.7, 0.5, 1.5, CHERRY)
		box(0, 0.24, -0.78, 1.4, 0.28, 0.06, BUTTER, METAL)
		add("Wedge", Vector3.new(1.6, 0.7, 1), CFrame.new(0, 0.85, -0.2), RED)
		box(0, 1, 0.45, 1.6, 1, 0.5, RED)
		box(0, 1.75, 0.45, 1.2, 0.6, 0.3, DARK)
		box(0, 1.75, 0.28, 1, 0.42, 0.05, GREEN, NEON)
	end),

	CoffeeMachine = prop("Coffee machine", function()
		box(0, 0.12, 0, 2, 0.24, 1.6, DARK)
		box(0, 1.1, 0.45, 2, 1.8, 0.7, STEEL, METAL)
		box(0, 1.9, 0, 2, 0.6, 1.5, RED)
		box(0, 1.9, -0.77, 1.5, 0.2, 0.05, CREAM)
		for _, x in { -0.5, 0.5 } do
			pole(x, 1.5, -0.3, 0.25, 0.3, DARK)
			pole(x, 0.62, -0.3, 0.7, 0.66, rgb(96, 58, 38), GLASS, 0.15)
			pole(x, 1, -0.3, 0.08, 0.7, DARK)
		end
	end),

	Cake = prop("Cake under glass", function()
		pole(0, 0.1, 0, 0.2, 0.9, CHROME, METAL)
		pole(0, 0.55, 0, 0.8, 0.24, CHROME, METAL)
		pole(0, 0.98, 0, 0.12, 1.9, WHITE)
		pole(0, 1.35, 0, 0.62, 1.4, rgb(255, 170, 190))
		pole(0, 1.7, 0, 0.1, 1.46, WHITE)
		for i = 0, 5 do
			local angle = i / 6 * 2 * math.pi
			ball(math.cos(angle) * 0.5, 1.84, math.sin(angle) * 0.5, 0.24, RED)
		end
		ball(0, 1.3, 0, 1.86, WHITE, GLASS, 0.75)
		ball(0, 2.3, 0, 0.22, CHROME, METAL)
	end),

	Plates = prop("Plates", function()
		for i = 0, 6 do
			pole(0, 0.06 + i * 0.11, 0, 0.09, 1.5, if i % 3 == 1 then TEAL else WHITE)
		end
	end),

	Sauces = prop("Sauces", function()
		sauces(-0.4, 0, 0)
	end),

	Bell = prop("Order bell", function()
		pole(0, 0.05, 0, 0.1, 0.8, DARK)
		ball(0, 0.2, 0, 0.66, BUTTER, METAL)
		pole(0, 0.56, 0, 0.12, 0.12, DARK)
	end),

	-- A sign on a stand; the World writes on its board.
	SignStand = prop("Sign stand", function()
		pole(0, 0.08, 0, 0.16, 2, DARK, METAL)
		pole(0, 2, 0.1, 4, 0.22, BUTTER, METAL)
		box(0, 4.7, 0.02, 3.9, 2.4, 0.2, WOODEN, WOOD)
	end),

	Gumballs = prop("Gumball machine", function()
		pole(0, 0.1, 0, 0.2, 1.7, DARK)
		pole(0, 1, 0, 1.8, 0.5, RED)
		add("Cylinder", Vector3.new(1.1, 1.4, 1.4), CFrame.new(0, 2.3, 0) * CFrame.Angles(0, 0, math.pi / 2), RED)
		box(0, 2.2, -0.7, 0.5, 0.5, 0.12, CHROME, METAL)
		local colors = { RED, BUTTER, TEAL, GREEN, rgb(255, 130, 180), WHITE }
		for i = 0, 17 do
			local angle, ring = i * 2.4, 0.2 + (i % 3) * 0.22
			ball(math.cos(angle) * ring, 3.05 + (i // 6) * 0.36, math.sin(angle) * ring, 0.42, colors[i % #colors + 1])
		end
		ball(0, 3.5, 0, 1.9, WHITE, GLASS, 0.7)
		pole(0, 4.45, 0, 0.3, 0.9, RED)
	end),

	Jukebox = prop("Jukebox", function()
		box(0, 2, 0, 3.6, 4, 2, WOODEN, WOOD)
		add("Cylinder", Vector3.new(2, 3.6, 3.6), CFrame.new(0, 4, 0) * CFrame.Angles(0, math.pi / 2, 0), WOODEN, WOOD)
		add("Cylinder", Vector3.new(0.12, 3.1, 3.1), CFrame.new(0, 4, -1.04) * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 120, 40), NEON)
		add("Cylinder", Vector3.new(0.14, 2.6, 2.6), CFrame.new(0, 4, -1.06) * CFrame.Angles(0, math.pi / 2, 0), DARK)
		disc(0, 4.1, -1.16, 1.7, 0.08, rgb(20, 18, 22))
		disc(0, 4.1, -1.2, 0.6, 0.08, RED)
		for _, side in { -1, 1 } do
			box(side * 1.62, 2.1, -1.04, 0.2, 3.6, 0.12, rgb(255, 60, 140), NEON)
			box(side * 1.36, 2.1, -1.04, 0.14, 3.4, 0.12, rgb(70, 230, 255), NEON)
		end
		box(0, 2.5, -1.06, 2.2, 0.7, 0.1, BUTTER, NEON)
		box(0, 1.1, -1.06, 2.2, 1.5, 0.1, CHERRY)
		for i = -2, 2 do
			box(i * 0.4, 1.1, -1.14, 0.12, 1.3, 0.06, BUTTER, METAL)
		end
	end),

	WetFloor = prop("Wet floor sign", function()
		for _, side in { -1, 1 } do
			add("Block", Vector3.new(1.3, 2.3, 0.12), CFrame.new(0, 1.1, side * 0.4) * CFrame.Angles(side * -0.33, 0, 0), BUTTER)
		end
	end),

	Extinguisher = prop("Fire extinguisher", function()
		pole(0, 0.7, 0, 1.4, 0.56, RED)
		pole(0, 1.5, 0, 0.24, 0.24, DARK)
		box(0.18, 1.62, 0, 0.6, 0.1, 0.16, DARK)
		pole(-0.32, 0.95, 0, 1, 0.1, DARK)
	end),

	WaterCooler = prop("Water cooler", function()
		box(0, 1.5, 0, 1.9, 3, 1.8, WHITE)
		box(0, 2.3, -0.93, 1.5, 0.9, 0.08, STEEL)
		for i, x in { -0.35, 0.35 } do
			box(x, 2.45, -1.08, 0.24, 0.3, 0.3, if i == 1 then RED else rgb(60, 130, 226))
		end
		box(0, 1.8, -1, 1.3, 0.12, 0.4, DARK)
		pole(0, 3.15, 0, 0.3, 1.1, STEEL)
		pole(0, 4.05, 0, 1.6, 1.6, rgb(120, 196, 240), GLASS, 0.25)
		pole(0, 3.85, 0, 1.2, 1.46, rgb(80, 160, 230), GLASS, 0.3)
		pole(0, 4.9, 0, 0.14, 1.3, rgb(60, 130, 200))
		pole(1.35, 1.15, -0.3, 2.3, 0.9, STEEL, METAL)
		for i = 0, 3 do
			pole(1.35, 2.4 + i * 0.18, -0.3, 0.14, 0.6 + i * 0.02, WHITE)
		end
	end),

	-- Steel door with a wheel and more frost than is allowed.
	FreezerDoor = prop("Freezer door", function()
		box(0, 4, 0, 5, 8.2, 0.5, STEEL, METAL)
		box(0, 3.95, -0.2, 4.3, 7.5, 0.4, CHROME, METAL)
		for _, y in { 1.6, 6.2 } do
			box(-2.3, y, -0.42, 0.8, 0.5, 0.2, STEEL, METAL)
		end
		box(1.6, 3.8, -0.55, 0.3, 1.6, 0.4, DARK, METAL)
		disc(0, 5.6, -0.45, 1.6, 0.12, DARK)
		disc(0, 5.6, -0.5, 1.4, 0.12, rgb(176, 226, 246), GLASS)
		for i = -4, 4 do
			local length = 0.5 + (i * i * 7 % 5) * 0.16
			add("Wedge", Vector3.new(0.4, length, 0.24), CFrame.new(i * 0.5, 7.7 - length / 2, -0.52) * CFrame.Angles(0, 0, math.pi), rgb(214, 242, 252), Enum.Material.Ice)
		end
		box(0, 0.2, -0.5, 4.4, 0.4, 0.8, rgb(214, 242, 252), Enum.Material.Ice)
	end),

	-- Hangs from the origin; the blades are turned by Client/Scenery.
	FanMount = prop("Fan mount", function()
		pole(0, -0.7, 0, 1.4, 0.24, DARK, METAL)
		pole(0, -1.6, 0, 0.6, 1.2, BUTTER, METAL)
		ball(0, -2.1, 0, 0.9, rgb(255, 231, 170), NEON)
	end),
	FanBlades = prop("Fan blades", function()
		for i = 0, 3 do
			add("Block", Vector3.new(5, 0.12, 1.1), CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(3, 0, 0) * CFrame.Angles(0.16, 0, 0), WOODEN, WOOD)
		end
	end),
} :: { [string]: Prop }
