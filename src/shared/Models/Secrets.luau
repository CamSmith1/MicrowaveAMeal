--!strict
-- Secret dinners, in the order of Config.Secrets. Same scale and origin as Models/Foods.
local ModelBuilder = require(script.Parent.Parent.ModelBuilder)

local rgb = Color3.fromRGB
local PLASTIC, FABRIC, NEON, SLATE = Enum.Material.SmoothPlastic, Enum.Material.Fabric, Enum.Material.Neon, Enum.Material.Slate

local function p(shape: string, color: Color3, x: number, y: number, z: number, w: number, h: number, d: number, material: Enum.Material?, tilt: number?): ModelBuilder.PartData
	return {
		Name = "Piece",
		Shape = shape,
		Size = Vector3.new(w, h, d),
		CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(tilt or 0)),
		Color = color,
		Material = material or PLASTIC,
	}
end

local BROWN, SOLE, LACE = rgb(130, 74, 42), rgb(40, 32, 30), rgb(245, 238, 220)
local STEEL, DARK, WARM = rgb(200, 206, 214), rgb(28, 30, 40), rgb(255, 200, 110)
local MOON, CRATER = rgb(216, 212, 198), rgb(168, 164, 152)
local GREY, SLATEBLUE, PINK = rgb(142, 148, 162), rgb(86, 94, 116), rgb(236, 130, 130)
local YELLOW, ORANGE = rgb(255, 214, 50), rgb(250, 130, 34)

return {
	{
		Name = "Left Shoe",
		Parts = {
			p("Block", SOLE, 0, 0.1, 0, 1.9, 0.2, 0.8),
			p("Block", BROWN, 0.1, 0.4, 0, 1.6, 0.42, 0.7, FABRIC),
			p("Ball", BROWN, -0.6, 0.38, 0, 0.7, 0.7, 0.7, FABRIC),
			p("Block", BROWN, 0.5, 0.85, 0, 0.75, 0.7, 0.7, FABRIC),
			p("Block", SOLE, 0.5, 1.21, 0, 0.55, 0.04, 0.5),
			p("Block", LACE, 0.05, 0.66, 0, 0.1, 0.08, 0.6),
			p("Block", LACE, -0.2, 0.64, 0, 0.1, 0.08, 0.6),
			p("Block", LACE, -0.45, 0.72, 0, 0.1, 0.08, 0.5),
		},
	},
	{
		Name = "Smaller Microwave",
		Parts = {
			p("Block", STEEL, 0, 0.6, 0, 1.8, 1.1, 1),
			p("Block", DARK, -0.25, 0.6, -0.51, 1.1, 0.8, 0.04),
			p("Block", WARM, -0.25, 0.6, -0.54, 0.8, 0.5, 0.03, NEON),
			p("Block", DARK, 0.62, 0.85, -0.51, 0.4, 0.2, 0.04),
			p("Ball", rgb(214, 62, 44), 0.62, 0.45, -0.52, 0.22, 0.22, 0.22),
			p("Block", DARK, -0.7, 0.03, 0, 0.15, 0.06, 0.8),
			p("Block", DARK, 0.7, 0.03, 0, 0.15, 0.06, 0.8),
		},
	},
	{
		Name = "Moon",
		Parts = {
			p("Ball", MOON, 0, 0.85, 0, 1.6, 1.6, 1.6, SLATE),
			p("Ball", CRATER, 0.35, 1.15, -0.5, 0.5, 0.5, 0.5, SLATE),
			p("Ball", CRATER, -0.4, 0.75, -0.54, 0.36, 0.36, 0.36, SLATE),
			p("Ball", CRATER, 0.1, 0.4, 0.5, 0.44, 0.44, 0.44, SLATE),
			p("Ball", CRATER, -0.45, 1.25, 0.35, 0.4, 0.4, 0.4, SLATE),
			p("Ball", CRATER, 0.6, 0.65, 0.3, 0.34, 0.34, 0.34, SLATE),
		},
	},
	{
		Name = "Pigeon",
		Parts = {
			p("Ball", GREY, 0, 0.75, 0, 0.95, 0.95, 0.95),
			p("Block", GREY, 0.55, 0.8, 0, 0.8, 0.22, 0.5, nil, 12),
			p("Block", SLATEBLUE, 0.2, 0.8, -0.45, 0.8, 0.4, 0.12, nil, 10),
			p("Block", SLATEBLUE, 0.2, 0.8, 0.45, 0.8, 0.4, 0.12, nil, 10),
			p("Ball", rgb(80, 150, 120), -0.35, 1.15, 0, 0.5, 0.5, 0.5),
			p("Ball", SLATEBLUE, -0.42, 1.45, 0, 0.5, 0.5, 0.5),
			p("Block", ORANGE, -0.74, 1.42, 0, 0.26, 0.1, 0.12),
			p("Ball", ORANGE, -0.55, 1.52, -0.2, 0.14, 0.14, 0.14),
			p("Ball", ORANGE, -0.55, 1.52, 0.2, 0.14, 0.14, 0.14),
			p("Block", DARK, -0.56, 1.63, 0, 0.12, 0.05, 0.5, nil, 25),
			p("Block", PINK, 0, 0.16, -0.18, 0.08, 0.32, 0.08),
			p("Block", PINK, 0, 0.16, 0.18, 0.08, 0.32, 0.08),
		},
	},
	{
		Name = "Rubber Duck",
		Parts = {
			p("Ball", YELLOW, 0.1, 0.5, 0, 1, 1, 1),
			p("Block", YELLOW, 0.65, 0.7, 0, 0.5, 0.25, 0.45, nil, 30),
			p("Ball", YELLOW, -0.25, 1.15, 0, 0.75, 0.75, 0.75),
			p("Block", ORANGE, -0.68, 1.1, 0, 0.32, 0.12, 0.34),
			p("Ball", DARK, -0.52, 1.28, -0.2, 0.14, 0.14, 0.14),
			p("Ball", DARK, -0.52, 1.28, 0.2, 0.14, 0.14, 0.14),
		},
	},
} :: { { Name: string, Parts: { ModelBuilder.PartData } } }
