--!strict
-- Builds the food court: one kitchen per player, the diner, the Overload chamber and the
-- Buddy and Aroma corner. Microwaves, food and customers are drawn by clients.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage.Shared.Config)
local Decor = require(ReplicatedStorage.Shared.Models.Decor)
local Microwaves = require(ReplicatedStorage.Shared.Models.Microwaves)
local Themes = require(ReplicatedStorage.Shared.Models.Themes)
local ModelBuilder = require(ReplicatedStorage.Shared.ModelBuilder)

local World = {}

local rgb = Color3.fromRGB
local CREAM, TEAL, RED, WOOD = rgb(246, 232, 205), rgb(58, 150, 146), rgb(178, 72, 46), rgb(120, 78, 44)
local ORANGE, DARK, YELLOW = rgb(245, 146, 50), rgb(20, 36, 42), rgb(255, 205, 74)
local WALL = 0.6
local GOLD = rgb(226, 166, 62)

local function part(parent: Instance?, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function sign(target: BasePart, text: string, color: Color3?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.2
	gui.Parent = target
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.94, 0.84)
	label.Position = UDim2.fromScale(0.03, 0.08)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.Text = text
	label.Parent = gui
end

local function prompt(parent: Instance, name: string, action: string, object: string): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.ObjectText = object
	p.MaxActivationDistance = 9
	p.Style = Enum.ProximityPromptStyle.Custom -- drawn by Client/Prompts
	p.RequiresLineOfSight = false
	p.HoldDuration = 0
	p.Parent = parent
	return p
end

-- Trim is only for looks: nothing bumps into it and the camera sees past it.
local function trim(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): Part
	local p = part(parent, name, size, cframe, color, material)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function glow(parent: BasePart, color: Color3, range: number, brightness: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Parent = parent
end

-- What makes a box of walls look like a shop: skirting, capped walls, a lit sign and a striped awning.
local function dressRoom(folder: Instance, room: Config.Room, wall: Color3)
	local cf, size = room.cframe, room.size
	local dark, front = wall:Lerp(Color3.new(), 0.45), -size.Z / 2
	local innerX, innerZ = size.X / 2 - WALL - 0.1, size.Z / 2 - WALL - 0.05
	trim(folder, "Skirting", Vector3.new(size.X - 1.3, 0.9, 0.2), cf * CFrame.new(0, 0.55, innerZ), dark)
	trim(folder, "Cap", Vector3.new(size.X - 0.1, 0.4, 1), cf * CFrame.new(0, size.Y + 0.2, size.Z / 2 - 0.5), CREAM)
	for _, side in { -1, 1 } do
		trim(folder, "Skirting", Vector3.new(0.2, 0.9, size.Z - 1.3), cf * CFrame.new(side * innerX, 0.55, 0), dark)
		trim(folder, "Cap", Vector3.new(0.9, 0.4, size.Z - 1), cf * CFrame.new(side * (size.X / 2 - 0.5), size.Y + 0.2, -0.5), CREAM)
		trim(folder, "Post", Vector3.new(1, size.Y, 1), cf * CFrame.new(side * (size.X / 2 - 0.45), size.Y / 2, front + 0.3), CREAM)
		trim(folder, "PostFoot", Vector3.new(1.2, 1, 1.3), cf * CFrame.new(side * (size.X / 2 - 0.5), 0.5, front + 0.3), WOOD)
	end
	trim(folder, "SignTop", Vector3.new(size.X - 0.1, 0.35, 1.1), cf * CFrame.new(0, size.Y + 0.1, front + 0.35), GOLD)
	trim(folder, "SignGlow", Vector3.new(size.X - 2, 0.16, 0.3), cf * CFrame.new(0, size.Y - 2.85, front - 0.1), wall:Lerp(Color3.new(1, 1, 1), 0.25), Enum.Material.Neon)

	local count = math.floor(size.X / 2.5 / 2) * 2 + 1 -- odd, so both ends match
	local width = (size.X - 0.4) / count
	for i = 1, count do
		local x = (i - (count + 1) / 2) * width
		local color = if i % 2 == 1 then wall:Lerp(Color3.new(1, 1, 1), 0.06) else CREAM
		trim(folder, "Awning", Vector3.new(width, 0.16, 2.2), cf * CFrame.new(x, size.Y - 3.5, front - 1) * CFrame.Angles(math.rad(-24), 0, 0), color)
		trim(folder, "AwningEdge", Vector3.new(width, 0.7, 0.12), cf * CFrame.new(x, size.Y - 4.25, front - 2), color)
	end
end

-- The face of the poster points along the frame's -Z.
local function poster(parent: Instance, index: number, cframe: CFrame, scale: number?)
	local s = scale or 1
	trim(parent, "PosterFrame", Vector3.new(6.5 * s, 8.9 * s, 0.3), cframe, GOLD, Enum.Material.Wood)
	local face = trim(parent, "PosterFace", Vector3.new(6 * s, 8.4 * s, 0.1), cframe * CFrame.new(0, 0, -0.18), CREAM)
	face:SetAttribute("Poster", index)
	CollectionService:AddTag(face, "Poster")
end

local function buildRoom(map: Instance, room: Config.Room, wall: Color3, floor: Color3, tiled: boolean?): Folder
	local folder = Instance.new("Folder")
	folder.Name = room.name
	local cf, size = room.cframe, room.size
	local base = part(folder, "Floor", Vector3.new(size.X - 0.1, 0.3, size.Z), cf * CFrame.new(0, -0.05, 0), floor)
	if tiled then
		CollectionService:AddTag(base, "FloorTexture")
	end
	local back = part(folder, "BackWall", Vector3.new(size.X - 0.1, size.Y, WALL), cf * CFrame.new(0, size.Y / 2, size.Z / 2 - WALL / 2), wall)
	if tiled then
		CollectionService:AddTag(back, "WallTexture")
	end
	for _, side in { -1, 1 } do
		part(folder, "SideWall", Vector3.new(WALL, size.Y, size.Z - WALL), cf * CFrame.new(side * (size.X / 2 - WALL / 2 - 0.05), size.Y / 2, -WALL / 2), wall:Lerp(Color3.new(), 0.12))
	end
	local lintel = part(folder, "Sign", Vector3.new(size.X - 0.1, 3, 0.8), cf * CFrame.new(0, size.Y - 1.5, -size.Z / 2 + 0.4), DARK)
	lintel.CanCollide = false
	sign(lintel, room.name)
	dressRoom(folder, room, wall)
	folder.Parent = map
	return folder
end

local function place(parent: Instance, prop: { Name: string, Parts: { ModelBuilder.PartData } }, cframe: CFrame, solid: boolean): Model
	local model = ModelBuilder.build(prop.Name, prop.Parts)
	if solid then
		for _, piece in model:GetChildren() do
			if piece:IsA("BasePart") and piece.Name ~= "Root" and piece.Size.Magnitude > 1.6 then
				piece.CanCollide = true
			end
		end
	end
	model:PivotTo(cframe)
	model.Parent = parent
	return model
end

local function picture(parent: Instance, image: string, size: Vector2, cframe: CFrame, frame: Color3, glow: boolean)
	local border = part(parent, "Frame", Vector3.new(size.X + 1, size.Y + 1, 0.5), cframe, frame)
	border.CastShadow = false
	local face = part(parent, "Picture", Vector3.new(size.X, size.Y, 0.2), cframe * CFrame.new(0, 0, -0.3), CREAM)
	face.CastShadow = false
	face:SetAttribute("Image", image)
	face:SetAttribute("Glow", glow)
	CollectionService:AddTag(face, "Picture")
end

-- The building everything stands in: no void, no sky.
local function buildHall(map: Instance)
	local hall = Instance.new("Folder")
	hall.Name = "FoodCourt"
	local y, size = Config.FLOOR_Y, Config.HALL_SIZE
	local middle = CFrame.new(Config.HALL_CENTRE + Vector3.new(0, y, 0))
	part(hall, "Ground", Vector3.new(size.X, 1, size.Z), middle * CFrame.new(0, -0.6, 0), rgb(176, 126, 84), Enum.Material.WoodPlanks)
	local path = part(hall, "Path", Vector3.new(size.X, 0.3, 15.6), CFrame.new(0, y - 0.1, -28), rgb(238, 226, 202))
	CollectionService:AddTag(path, "PathTexture")
	for _, z in { -36, -20 } do
		part(hall, "PathEdge", Vector3.new(size.X, 0.34, 0.5), CFrame.new(0, y - 0.08, z), RED)
	end

	-- Four walls, each built looking inwards. Sunlight still falls through so rooms stay bright.
	local sides = {
		{ middle * CFrame.new(0, 0, size.Z / 2), size.X },
		{ middle * CFrame.new(0, 0, -size.Z / 2) * CFrame.Angles(0, math.pi, 0), size.X },
		{ middle * CFrame.new(size.X / 2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), size.Z },
		{ middle * CFrame.new(-size.X / 2, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), size.Z },
	}
	for _, entry in sides do
		local face, length = entry[1] :: CFrame, entry[2] :: number
		local layers = {
			part(hall, "Wall", Vector3.new(length + 2, size.Y, 1), face * CFrame.new(0, size.Y / 2, 0.5), rgb(250, 226, 186)),
			part(hall, "Wainscot", Vector3.new(length, 4.5, 0.3), face * CFrame.new(0, 2.25, -0.1), TEAL),
			part(hall, "Rail", Vector3.new(length, 0.6, 0.5), face * CFrame.new(0, 4.7, -0.15), RED),
			part(hall, "Glow", Vector3.new(length, 0.3, 0.3), face * CFrame.new(0, size.Y - 2.5, -0.2), rgb(214, 104, 34), Enum.Material.Neon),
		}
		for _, layer in layers do
			layer.CastShadow = false
		end
		local count = math.floor(length / 30)
		for i = 1, count do
			picture(hall, "window_view", Vector2.new(19, 11), face * CFrame.new((i - (count + 1) / 2) * 30, 23, -0.1), WOOD, true)
		end
	end
	local ceiling = part(hall, "Ceiling", Vector3.new(size.X + 2, 1, size.Z + 2), middle * CFrame.new(0, size.Y + 0.5, 0), rgb(236, 208, 168))
	ceiling.CastShadow = false
	for x = -120, 120, 24 do
		local beam = part(hall, "Beam", Vector3.new(1.4, 1.4, size.Z), middle * CFrame.new(x, size.Y - 0.7, 0), WOOD, Enum.Material.Wood)
		beam.CastShadow = false
	end
	for x = -108, 108, 24 do
		local lamp = place(hall, Decor.Lamp, CFrame.new(x, y + size.Y, -28), false)
		for _, piece in lamp:GetChildren() do
			if piece:IsA("BasePart") then
				piece.CastShadow = false
			end
		end
		local bulb = lamp:FindFirstChild("Bulb")
		if bulb then
			local light = Instance.new("PointLight")
			light.Color = rgb(255, 214, 150)
			light.Range = 34
			light.Brightness = 0.4
			light.Parent = bulb
		end
	end

	-- Pillars between the windows
	for _, entry in sides do
		local face, length = entry[1] :: CFrame, entry[2] :: number
		local count = math.floor(length / 30) + 1
		for i = 1, count do
			local at = face * CFrame.new((i - (count + 1) / 2) * 30, 0, -0.4)
			trim(hall, "Pillar", Vector3.new(1.8, size.Y, 0.8), at * CFrame.new(0, size.Y / 2, 0), WOOD, Enum.Material.Wood)
			trim(hall, "PillarHead", Vector3.new(2.8, 1, 1.4), at * CFrame.new(0, size.Y - 3.6, 0), GOLD)
		end
	end

	-- Bunting and hanging baskets over the walkway, clear of the signs
	local flags = { RED, YELLOW, TEAL, CREAM, ORANGE }
	for x = -120, 120, 24 do
		for i = 0, if x == 0 then -1 else 8 do -- the big microwave hangs at 0
			local t = i / 8
			local sag = 3.2 * 4 * t * (1 - t)
			trim(hall, "Flag", Vector3.new(0.12, 1.25, 1.25), CFrame.new(x, y + 21.5 - sag, -36 + 16 * t) * CFrame.Angles(math.rad(45), 0, 0), flags[i % #flags + 1])
		end
		for _, z in { -36.5, -19.5 } do
			trim(hall, "BasketRope", Vector3.new(0.12, 8, 0.12), CFrame.new(x, y + size.Y - 5, z), DARK)
			trim(hall, "Basket", Vector3.new(2.2, 1.2, 2.2), CFrame.new(x, y + size.Y - 9.4, z), WOOD, Enum.Material.Wood)
			for i, leaf in { { 0, 0.9, 0, 2.4 }, { 1, 0.2, 0.5, 1.7 }, { -1, 0.1, -0.5, 1.8 }, { 0.4, -0.6, -1, 1.4 }, { -0.5, -0.7, 1, 1.3 } } do
				local ball = trim(hall, "Leaves", Vector3.one * leaf[4], CFrame.new(x + leaf[1], y + size.Y - 9.2 + leaf[2], z + leaf[3]), if i % 2 == 0 then rgb(88, 160, 74) else rgb(58, 128, 66), Enum.Material.Grass)
				ball.Shape = Enum.PartType.Ball
			end
		end
	end

	-- The landmark over the spawn: one very large microwave.
	local statue = place(hall, Microwaves[4], CFrame.new(0, y + 19, -28) * CFrame.Angles(0, math.pi, 0), false)
	statue:ScaleTo(1.7)
	for _, x in { -4, 4 } do
		trim(hall, "StatueRope", Vector3.new(0.25, 12, 0.25), CFrame.new(x, y + size.Y - 4, -28), DARK)
	end

	local function rug(x: number, z: number, color: Color3)
		for i, ring in { { 11, color }, { 9.6, CREAM }, { 8.8, color:Lerp(Color3.new(1, 1, 1), 0.15) } } do
			local disc = trim(hall, "Rug", Vector3.new(0.06 + i * 0.03, ring[1] :: number, ring[1] :: number), CFrame.new(x, y - 0.07, z) * CFrame.Angles(0, 0, math.pi / 2), ring[2] :: Color3)
			disc.Shape = Enum.PartType.Cylinder
		end
	end

	-- Tables in the open square between the big rooms.
	for _, spot in { { -5.5, -11 }, { 5.5, -2 }, { -5.5, 7 }, { 5.5, 16 } } do
		place(hall, Decor.TableSet, CFrame.new(spot[1], y - 0.1, spot[2]), true)
		rug(spot[1], spot[2], if spot[1] > 0 then TEAL else RED)
	end

	-- Plants where the kitchens meet; the gaps between the big rooms get one too.
	for i = 0, Config.KITCHEN_COUNT do
		local spot = CFrame.new(-120 + i * 30, y + 0.05, -34.2)
		place(hall, if i % 4 == 2 then Decor.TrashCan else Decor.Planter, spot * CFrame.Angles(0, math.pi, 0), true)
	end
	for _, x in { -47, -13.5, 14 } do
		place(hall, Decor.Planter, CFrame.new(x, y + 0.05, -18.2), true)
	end

	-- The leaderboard hangs on the back wall of the square; Server/Leaderboard fills it in.
	local board = part(hall, "Leaderboard", Vector3.new(18, 13, 0.4), CFrame.new(0, y + 10, Config.HALL_CENTRE.Z + size.Z / 2 - 1.1), DARK)
	trim(hall, "BoardFrame", Vector3.new(19, 14, 0.4), board.CFrame * CFrame.new(0, 0, 0.15), GOLD)
	board.CastShadow = false

	-- Seating at both ends, with posters and a small arcade.
	for _, spot in { { -113, -9 }, { -113, 6 }, { -113, 19 }, { 97, -10 }, { 97, 5 }, { 97, 18 }, { 112, -3 }, { 112, 12 } } do
		place(hall, Decor.TableSet, CFrame.new(spot[1], y - 0.1, spot[2]), true)
		rug(spot[1], spot[2], if spot[1] > 0 then TEAL else RED)
	end
	for i, z in { -14, -8, -2 } do
		place(hall, Decor.Arcade, CFrame.new(124.5, y - 0.1, z) * CFrame.Angles(0, math.pi / 2, 0), true)
		picture(hall, "poster_" .. i, Vector2.new(6, 9), CFrame.new(-126.6, y + 10.5, -28 + i * 15) * CFrame.Angles(0, -math.pi / 2, 0), WOOD, false)
		picture(hall, "poster_" .. i, Vector2.new(6, 9), CFrame.new(126.6, y + 10.5, -28 + i * 15) * CFrame.Angles(0, math.pi / 2, 0), WOOD, false)
	end
	for _, x in { -122, 122 } do
		place(hall, Decor.Bench, CFrame.new(x, y + 0.05, -28) * CFrame.Angles(0, if x > 0 then math.pi / 2 else -math.pi / 2, 0), true)
	end

	-- Posters on the bare outer walls of the big rooms, facing the tables
	local EAST, WEST = CFrame.Angles(0, -math.pi / 2, 0), CFrame.Angles(0, math.pi / 2, 0)
	for i, spot in {
		{ Config.Chamber, 1, -10 }, { Config.Chamber, 1, 3 }, { Config.SpinCorner, -1, -11 }, { Config.SpinCorner, -1, 0 },
		{ Config.Diner, -1, -9 }, { Config.Diner, -1, 8 }, { Config.SpinCorner, 1, -11 }, { Config.SpinCorner, 1, 0 },
	} do
		local room, side, z = spot[1] :: Config.Room, spot[2] :: number, spot[3] :: number
		local x = room.cframe.X + side * (room.size.X / 2 + 0.1)
		poster(hall, 8 + i, CFrame.new(x, y + 7.6, z) * (if side > 0 then EAST else WEST), 1.15)
	end

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "SoftGlow"
	bloom.Intensity = 0.3
	bloom.Size = 18
	bloom.Threshold = 1.7
	bloom.Parent = Lighting
	local warmth = Instance.new("ColorCorrectionEffect")
	warmth.Name = "Warmth"
	warmth.TintColor = rgb(255, 246, 234)
	warmth.Saturation = 0.1
	warmth.Contrast = 0.06
	warmth.Parent = Lighting
	hall.Parent = map
end

-- Kitchens --------------------------------------------------------------------------------------
export type Kitchen = {
	index: number,
	cframe: CFrame,
	home: CFrame, -- the microwave's spot
	station: Model, -- counter, mat and prompt: survives every makeover
	prompt: ProximityPrompt,
	shell: Folder?, -- walls, floor and furniture: replaced by every makeover
	owner: Player?,
}
local kitchenFolder: Folder

-- Dresses a kitchen as one of the ten tiers. With no owner it is empty and shuttered.
function World.setKitchen(kitchen: Kitchen, tierIndex: number, ownerName: string?)
	local tier, theme = Config.Tiers[tierIndex], Themes[tierIndex]
	if kitchen.shell then
		kitchen.shell:Destroy()
	end
	local title = if ownerName then string.format("%s's %s  x%d", ownerName, tier.name, tier.mult) else "Empty Kitchen"
	local room: Config.Room = { name = title, cframe = kitchen.cframe, size = Config.KITCHEN_SIZE }
	local shell = buildRoom(kitchenFolder, room, tier.wall, tier.floor, tierIndex == 1)
	shell.Name = "Kitchen" .. kitchen.index
	kitchen.shell = shell
	;(shell:FindFirstChild("Floor") :: BasePart).Material = tier.material

	local back = Config.KITCHEN_SIZE.Z / 2 - WALL
	local side = Config.KITCHEN_SIZE.X / 2 - WALL
	-- One poster each, kept through every makeover, on the wall across from the furniture.
	poster(shell, kitchen.index, kitchen.cframe * CFrame.new(-side + 0.24, 5.9, -4.5) * CFrame.Angles(0, -math.pi / 2, 0))
	local lamp = trim(shell, "CeilingLamp", Vector3.new(3.4, 0.2, 3.4), kitchen.cframe * CFrame.new(0, Config.KITCHEN_SIZE.Y - 0.4, 1), rgb(255, 226, 170), Enum.Material.Neon)
	glow(lamp, tier.wall:Lerp(rgb(255, 224, 176), 0.75), 24, 0.55)
	trim(shell, "LampRod", Vector3.new(Config.KITCHEN_SIZE.X - 1.2, 0.25, 0.25), kitchen.cframe * CFrame.new(0, Config.KITCHEN_SIZE.Y - 0.2, 1), WOOD, Enum.Material.Wood)
	if ownerName then
		place(shell, Decor.WallDecor[tierIndex], kitchen.cframe * CFrame.new(0, 10.4, back - 0.02), false)
		place(shell, { Name = "Left", Parts = theme.Left }, kitchen.cframe * CFrame.new(9.5, 0.1, back - 2.4), true)
		place(shell, { Name = "Right", Parts = theme.Right }, kitchen.cframe * CFrame.new(-9.5, 0.1, back - 2.4), true)
		place(shell, { Name = "Side", Parts = theme.Side }, kitchen.cframe * CFrame.new(side - 2, 0.1, -3) * CFrame.Angles(0, math.pi / 2, 0), true)
	else
		local shutter = part(shell, "Shutter", Vector3.new(Config.KITCHEN_SIZE.X - 1.3, Config.KITCHEN_SIZE.Y - 3, 0.4), kitchen.cframe * CFrame.new(0, (Config.KITCHEN_SIZE.Y - 3) / 2, -Config.KITCHEN_SIZE.Z / 2 + 0.6), rgb(150, 146, 140), Enum.Material.DiamondPlate)
		sign(shutter, "Waiting for a cook")
	end

	local cabinet, worktop = kitchen.station:FindFirstChild("Cabinet") :: BasePart, kitchen.station:FindFirstChild("Worktop") :: BasePart
	cabinet.Color = tier.wall:Lerp(TEAL, 0.35)
	worktop.Color = tier.wall:Lerp(Color3.new(1, 1, 1), 0.55)
	kitchen.prompt.ObjectText = tier.name .. " microwave"
	kitchen.station:SetAttribute("Tier", tierIndex)
	kitchen.station:SetAttribute("OwnerId", if kitchen.owner then kitchen.owner.UserId else 0)
end

local function buildKitchen(index: number, stations: Folder): Kitchen
	local cframe = Config.kitchenCFrame(index)
	local home = cframe * Config.STATION
	local model = Instance.new("Model")
	model.Name = tostring(index)
	part(model, "Cabinet", Vector3.new(7.6, 2.75, 4.6), home * CFrame.new(0, 1.375, 0), TEAL)
	part(model, "Worktop", Vector3.new(7.9, 0.25, 5), home * CFrame.new(0, 2.875, 0), CREAM)
	local mat = part(model, "Mat", Vector3.new(5, 0.16, 3.4), home * CFrame.new(Config.STAND.Position + Vector3.new(0, 0.18, 0)), ORANGE, Enum.Material.Fabric)
	mat.CanCollide = false
	model.PrimaryPart = mat
	model:SetAttribute("OccupantId", 0)
	local kitchen: Kitchen = {
		index = index,
		cframe = cframe,
		home = home,
		station = model,
		prompt = prompt(mat, "Wait", "Wait for dinner", ""),
		shell = nil,
		owner = nil,
	}
	World.setKitchen(kitchen, 1, nil)
	model.Parent = stations
	return kitchen
end

export type Built = { kitchens: { Kitchen }, mealPrompt: ProximityPrompt, dialPrompt: ProximityPrompt, leaderboard: BasePart }
function World.build(): Built
	-- The default Studio template would poke through our floor.
	for _, name in { "Baseplate", "SpawnLocation" } do
		local leftover = workspace:FindFirstChild(name)
		if leftover then
			leftover:Destroy()
		end
	end

	local map = Instance.new("Folder")
	map.Name = "Diner"
	local y = Config.FLOOR_Y
	buildHall(map)

	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "DinerSpawn"
	spawnPad.Size = Vector3.new(8, 0.2, 8)
	spawnPad.CFrame = CFrame.new(0, y + 0.1, -28) -- face the kitchens
	spawnPad.Color = YELLOW
	spawnPad.Material = Enum.Material.SmoothPlastic
	spawnPad.Anchored = true
	spawnPad.Neutral = true
	spawnPad.Duration = 0
	spawnPad.CanCollide = false
	spawnPad.Parent = map

	-- Kitchens
	kitchenFolder = Instance.new("Folder")
	kitchenFolder.Name = "Kitchens"
	kitchenFolder.Parent = map
	local stationFolder = Instance.new("Folder")
	stationFolder.Name = "Stations"
	stationFolder.Parent = map
	local kitchens: { Kitchen } = {}
	for index = 1, Config.KITCHEN_COUNT do
		kitchens[index] = buildKitchen(index, stationFolder)
	end

	-- Dinner Rush
	local diner = Config.Diner
	local dinerFolder = buildRoom(map, diner, RED, rgb(236, 184, 170), true)
	part(dinerFolder, "Counter", Vector3.new(34, 3.2, 3), diner.cframe * CFrame.new(0, 1.6, Config.COUNTER_Z), WOOD)
	part(dinerFolder, "CounterTop", Vector3.new(34.8, 0.35, 3.8), diner.cframe * CFrame.new(0, 3.35, Config.COUNTER_Z), CREAM)
	local pad = part(dinerFolder, "ServePad", Config.SERVE_SIZE, diner.cframe * CFrame.new(Config.SERVE_CENTRE + Vector3.new(0, 0.2, 0)), ORANGE)
	pad.CanCollide = false
	local board = part(dinerFolder, "RushBoard", Vector3.new(26, 4, 0.4), diner.cframe * CFrame.new(0, 9.5, diner.size.Z / 2 - 0.9), DARK)
	sign(board, "DINNER RUSH", YELLOW)
	trim(dinerFolder, "BoardFrame", Vector3.new(27, 5, 0.3), board.CFrame * CFrame.new(0, 0, 0.12), GOLD)
	for i, side in { -1, 1 } do
		poster(dinerFolder, 16 + i, diner.cframe * CFrame.new(side * (diner.size.X / 2 - WALL - 0.21), 7, -8) * CFrame.Angles(0, side * math.pi / 2, 0), 1.1)
	end
	for _, x in { -12, 0, 12 } do
		local lamp = place(dinerFolder, Decor.Lamp, diner.cframe * CFrame.new(x, 24, Config.COUNTER_Z), false)
		local bulb = lamp:FindFirstChild("Bulb")
		if bulb then
			glow(bulb :: BasePart, rgb(255, 206, 140), 22, 0.2)
		end
	end

	-- Overload chamber
	local chamber = Config.Chamber
	local chamberFolder = buildRoom(map, chamber, rgb(102, 58, 176), rgb(196, 170, 234))
	part(chamberFolder, "Plinth", Vector3.new(16, 3, 11), chamber.cframe * Config.OVERLOAD_MICROWAVE * CFrame.new(0, -1.5, 0), rgb(58, 44, 84))
	local dial = part(chamberFolder, "Dial", Vector3.new(4, 0.2, 3), chamber.cframe * CFrame.new(3.5, 0.2, -1.5), RED)
	dial.CanCollide = false
	local dialPrompt = prompt(dial, "Overload", "Turn the dial past the last number", "Overload")
	dialPrompt.HoldDuration = 1
	dialPrompt.MaxActivationDistance = 7
	local mealPad = part(chamberFolder, "MealPad", Vector3.new(5, 0.4, 5), chamber.cframe * CFrame.new(-10, 0.3, -6), YELLOW)
	local mealPrompt = prompt(mealPad, "BuyMeal", "Buy with Tips", "Mystery Meal")
	mealPrompt.MaxActivationDistance = 7

	for _, side in { -1, 1 } do
		local tube = trim(chamberFolder, "Tube", Vector3.new(0.5, 11, 0.5), chamber.cframe * CFrame.new(side * 12.5, 6.5, chamber.size.Z / 2 - 1.2), rgb(196, 96, 255), Enum.Material.Neon)
		glow(tube, rgb(190, 110, 255), 11, 1)
	end
	-- Hazard stripes in front of the big microwave
	for i = -7, 7 do
		trim(chamberFolder, "Hazard", Vector3.new(1.05, 0.06, 1.4), chamber.cframe * CFrame.new(i * 1.05, 0.16, 1.2), if i % 2 == 0 then YELLOW else DARK)
	end

	-- Buddy and Aroma corner: a vending machine and a spice rack per bay (drawn by clients)
	local corner = buildRoom(map, Config.SpinCorner, rgb(58, 132, 126), rgb(200, 226, 220), true)
	for index, machine in Config.Machines do
		local bay = Config.machineBay(index)
		for _, spot in { { "Buddy", 3.2, 5 }, { "Aroma", -3.2, 5 } } do
			local kind, x, width = spot[1] :: string, spot[2] :: number, spot[3] :: number
			local block = part(corner, kind .. index, Vector3.new(width, 8, 3), bay * CFrame.new(x, 4, 0), machine.color)
			block.Transparency = 1
			block:SetAttribute("Kind", kind)
			block:SetAttribute("Machine", index)
			CollectionService:AddTag(block, "SpinMachine")
			prompt(block, "Spin", if kind == "Buddy" then "Buddies" else "Aromas", machine.name)
		end
		local odds = part(corner, "Odds" .. index, Vector3.new(12.6, 5, 0.3), bay * CFrame.new(0, 11.2, 2), DARK)
		odds:SetAttribute("Machine", index)
		CollectionService:AddTag(odds, "OddsBoard")
	end

	map.Parent = workspace
	return { kitchens = kitchens, mealPrompt = mealPrompt, dialPrompt = dialPrompt, leaderboard = map:FindFirstChild("Leaderboard", true) :: BasePart }
end

return World
