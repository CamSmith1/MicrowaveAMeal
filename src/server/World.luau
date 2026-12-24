--!strict
-- Builds the restaurant: a cooking station per player along the side walls, the Dinner Rush counter in the middle,
-- booths by the windows and the Overload at the back. Microwaves, food and people are drawn by clients.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local ModelBuilder = require(Shared.ModelBuilder)
local Decor = require(Shared.Models.Decor)
local Props = require(Shared.Models.Restaurant)
local Themes = require(Shared.Models.Themes)

local World = {}

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local CREAM, TEAL, RED, WOOD = rgb(240, 220, 184), rgb(44, 128, 124), rgb(196, 58, 44), rgb(120, 74, 44)
local DARK, YELLOW, GOLD = rgb(30, 26, 30), rgb(255, 205, 74), rgb(226, 166, 62)
local STEEL, RUBBER, PURPLE = rgb(204, 210, 216), rgb(44, 42, 48), rgb(92, 50, 158)
local ABOUT_FACE = CFrame.Angles(0, math.pi, 0)
local ROOM, Y = Config.ROOM, Config.FLOOR_Y

-- Building blocks ---------------------------------------------------------------------------------------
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

local function signFace(target: BasePart, face: Enum.NormalId?): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.2
	gui.Parent = target
	return gui
end

local function signText(gui: SurfaceGui, text: string, position: UDim2, size: UDim2, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	return label
end

local function sign(target: BasePart, text: string, color: Color3?, face: Enum.NormalId?)
	signText(signFace(target, face), text, UDim2.fromScale(0.03, 0.08), UDim2.fromScale(0.94, 0.84), color or WHITE)
end

-- A mat with words on it, the right way up for someone walking in from the door.
local function mat(parent: Instance, name: string, position: Vector3, width: number, depth: number, color: Color3, text: string)
	local rug = trim(parent, name, Vector3.new(depth, 0.08, width), CFrame.new(position) * CFrame.Angles(0, -math.pi / 2, 0), color, Enum.Material.Fabric)
	sign(rug, text, CREAM, Enum.NormalId.Top)
end

local function prompt(parent: Instance, name: string, action: string, object: string): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.ObjectText = object
	p.MaxActivationDistance = 8
	p.Style = Enum.ProximityPromptStyle.Custom -- drawn by Client/Prompts
	p.RequiresLineOfSight = false
	p.HoldDuration = 0
	p.Parent = parent
	return p
end

local function place(parent: Instance, prop: { Name: string, Parts: { ModelBuilder.PartData } }, cframe: CFrame, solid: boolean, scale: number?): Model
	local model = ModelBuilder.build(prop.Name, prop.Parts)
	if solid then
		for _, piece in model:GetChildren() do
			if piece:IsA("BasePart") and piece.Name ~= "Root" and piece.Size.Magnitude > 1.6 then
				piece.CanCollide = true
			end
		end
	end
	if scale then
		model:ScaleTo(scale)
	end
	model:PivotTo(cframe)
	model.Parent = parent
	return model
end

-- Shrinks a big piece of furniture until it fits the space, standing on the floor in the middle of it.
local function fit(parent: Instance, name: string, parts: { ModelBuilder.PartData }, cframe: CFrame, space: Vector3)
	local model = ModelBuilder.build(name, parts)
	local middle, size = model:GetBoundingBox()
	local offset = model:GetPivot():ToObjectSpace(middle)
	local scale = math.min(1, space.X / size.X, space.Y / size.Y, space.Z / size.Z)
	model:ScaleTo(scale)
	model:PivotTo(cframe * CFrame.new(-offset.X * scale, 0, -offset.Z * scale))
	model.Parent = parent
end

-- The face of the poster points along the frame's -Z.
local function poster(parent: Instance, index: number, cframe: CFrame, scale: number)
	trim(parent, "PosterFrame", Vector3.new(6.6 * scale, 9 * scale, 0.2), cframe, GOLD, Enum.Material.Wood)
	local face = trim(parent, "PosterFace", Vector3.new(6 * scale, 8.4 * scale, 0.1), cframe * CFrame.new(0, 0, -0.12), CREAM)
	face:SetAttribute("Poster", index)
	CollectionService:AddTag(face, "Poster")
end

local function picture(parent: Instance, image: string, size: Vector2, cframe: CFrame, frame: Color3, bright: boolean)
	trim(parent, "Frame", Vector3.new(size.X + 0.8, size.Y + 0.8, 0.4), cframe, frame)
	local face = trim(parent, "Picture", Vector3.new(size.X, size.Y, 0.2), cframe * CFrame.new(0, 0, -0.2), CREAM)
	face:SetAttribute("Image", image)
	face:SetAttribute("Glow", bright)
	CollectionService:AddTag(face, "Picture")
end

-- Where a regular sits, facing the marker's -Z. Clients draw the person.
local seats = 0
local function seat(parent: Instance, cframe: CFrame)
	seats += 1
	local marker = trim(parent, "Seat", Vector3.new(1, 0.1, 1), cframe, WHITE)
	marker.Transparency = 1
	marker:SetAttribute("Regular", seats)
	CollectionService:AddTag(marker, "Regular")
end

-- The room -------------------------------------------------------------------------------------------------
-- All light is set here, whatever the place came with. A Roblox template has a blue sky that shines into the room
-- until the engine has caught up with the camera, so after every cutscene, and haze that washes the cutscenes out.
local function light()
	for _, thing in Lighting:GetChildren() do
		if thing:IsA("Atmosphere") or thing:IsA("PostEffect") then
			thing:Destroy()
		end
	end
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0, 0
	Lighting.Ambient, Lighting.OutdoorAmbient = rgb(145, 133, 125), rgb(155, 143, 135)
	Lighting.Brightness = 1.8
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
end

local function buildRoom(map: Instance): Folder
	local room = Instance.new("Folder")
	room.Name = "Restaurant"
	local floor = part(room, "Floor", Vector3.new(ROOM.X, 1, ROOM.Z), CFrame.new(0, Y - 0.4, 0), rgb(236, 220, 196))
	CollectionService:AddTag(floor, "FloorTexture")

	-- Four walls, each built looking inwards. Sunlight falls through so the room stays bright.
	local sides = {
		{ CFrame.new(0, Y, ROOM.Z / 2), ROOM.X },
		{ CFrame.new(0, Y, -ROOM.Z / 2) * ABOUT_FACE, ROOM.X },
		{ CFrame.new(ROOM.X / 2, Y, 0) * CFrame.Angles(0, math.pi / 2, 0), ROOM.Z },
		{ CFrame.new(-ROOM.X / 2, Y, 0) * CFrame.Angles(0, -math.pi / 2, 0), ROOM.Z },
	}
	for _, side in sides do
		local face, length = side[1] :: CFrame, side[2] :: number
		part(room, "Wall", Vector3.new(length + 2, ROOM.Y, 1), face * CFrame.new(0, ROOM.Y / 2, 0.5), CREAM).CastShadow = false
		trim(room, "Wainscot", Vector3.new(length, 4.2, 0.2), face * CFrame.new(0, 2.1, -0.1), TEAL)
		trim(room, "Rail", Vector3.new(length, 0.4, 0.4), face * CFrame.new(0, 4.35, -0.2), RED)
		trim(room, "Cornice", Vector3.new(length, 0.7, 0.7), face * CFrame.new(0, ROOM.Y - 0.35, -0.35), GOLD)
		trim(room, "Glow", Vector3.new(length - 1.6, 0.16, 0.16), face * CFrame.new(0, ROOM.Y - 0.85, -0.4), rgb(214, 112, 40), Enum.Material.Neon)
	end
	part(room, "Ceiling", Vector3.new(ROOM.X + 2, 1, ROOM.Z + 2), CFrame.new(0, Y + ROOM.Y + 0.5, 0), rgb(214, 180, 138)).CastShadow = false
	for z = -20, 20, 10 do
		trim(room, "Beam", Vector3.new(ROOM.X, 0.9, 1), CFrame.new(0, Y + ROOM.Y - 0.45, z), WOOD, Enum.Material.Wood)
	end

	-- The front: a glass door, and a long window with two booths on each side of it.
	local front = CFrame.new(0, Y, ROOM.Z / 2)
	picture(room, "window_view", Vector2.new(8, 9), front * CFrame.new(0, 4.7, -0.1), RED, true)
	for _, x in { -4.2, 0, 4.2 } do
		part(room, "DoorFrame", Vector3.new(0.5, 9.8, 0.5), front * CFrame.new(x, 4.9, -0.4), RED)
	end
	part(room, "DoorFrame", Vector3.new(8.9, 0.6, 0.6), front * CFrame.new(0, 9.7, -0.4), RED)
	for _, x in { -0.7, 0.7 } do
		trim(room, "DoorHandle", Vector3.new(0.2, 2.6, 0.3), front * CFrame.new(x, 4.6, -0.8), GOLD, Enum.Material.Metal)
	end
	local exit = trim(room, "ExitSign", Vector3.new(4, 1.3, 0.3), front * CFrame.new(0, 11, -0.3), rgb(26, 110, 62))
	sign(exit, "EXIT  (why?)")
	mat(room, "Doormat", Vector3.new(0, Y + 0.14, ROOM.Z / 2 - 2.6), 8, 3, rgb(124, 82, 50), "WIPE YOUR SAUCE")

	for _, side in { -1, 1 } do
		local window = front * CFrame.new(side * 18.7, 8.4, -0.1)
		picture(room, "window_view", Vector2.new(15.4, 6), window, WOOD, true)
		for _, x in { -2.8, 2.8 } do
			trim(room, "WindowBar", Vector3.new(0.3, 6, 0.3), window * CFrame.new(x, 0, -0.35), WOOD)
		end
		trim(room, "Sill", Vector3.new(16.6, 0.3, 1), window * CFrame.new(0, -3.4, -0.5), CREAM)
		for i = -6, 6 do
			trim(room, "Pelmet", Vector3.new(1.27, 1.5, 0.5), window * CFrame.new(i * 1.27, 3.5, -0.6), if i % 2 == 0 then RED else CREAM)
		end
		for i, x in { 14.6, 22.8 } do
			local booth = CFrame.new(side * x, Y + 0.1, ROOM.Z / 2 - 2.7)
			place(room, Props.Booth, booth, true)
			local lamp = place(room, Decor.Lamp, CFrame.new(side * x, Y + ROOM.Y, ROOM.Z / 2 - 2.8), false, 0.85)
			local bulb = lamp:FindFirstChild("Bulb") :: BasePart?
			if bulb then
				glow(bulb, rgb(255, 206, 150), 11, 0.3)
			end
			seat(room, booth * CFrame.new(-2.9, 1.63, 1) * CFrame.Angles(0, -math.pi / 2, 0))
			if (i == 1) == (side == 1) then
				seat(room, booth * CFrame.new(2.9, 1.63, -0.7) * CFrame.Angles(0, math.pi / 2, 0))
			end
		end
		-- Round tables leave a lane down the middle for the queue.
		for _, z in { 5, 13.6 } do
			place(room, Decor.TableSet, CFrame.new(side * 11.9, Y + 0.1, z) * CFrame.Angles(0, z, 0), true, 0.82)
		end
		place(room, Decor.Planter, CFrame.new(side * 10.9, Y + 0.1, -24.4), true, 0.62)
		trim(room, "MachineSign", Vector3.new(5, 1.2, 0.3), front * CFrame.new(side * 7.7, 9.1, -0.3), DARK)
		sign(room:FindFirstChild("MachineSign") :: BasePart, if side < 0 then "BUDDIES" else "AROMAS", YELLOW)
		;(room:FindFirstChild("MachineSign") :: BasePart).Name = "Sign"
		poster(room, 16 + (side + 3) / 2, front * CFrame.new(side * 7.7, 12.6, -0.15), 0.6)
	end

	-- By the door
	local waitSign = place(room, Props.SignStand, CFrame.new(-6.4, Y + 0.1, 19) * CFrame.Angles(0, math.pi - 0.5, 0), true, 0.9)
	local board = trim(room, "WaitBoard", Vector3.new(3.2, 1.9, 0.05), waitSign:GetPivot() * CFrame.new(0, 4.23, -0.1), WOOD)
	board.Transparency = 1
	sign(board, "PLEASE WAIT\nTO BE HEATED", CREAM)
	place(room, Props.Gumballs, CFrame.new(5.4, Y + 0.1, 21.6) * ABOUT_FACE, true, 0.9)

	-- The back wall: the leaderboard on one side, the freezer on the other.
	local back = CFrame.new(0, Y, -ROOM.Z / 2) * ABOUT_FACE
	local leaderboard = trim(room, "Leaderboard", Vector3.new(5.8, 7.4, 0.3), back * CFrame.new(14.1, 9.4, -0.4), DARK)
	trim(room, "BoardFrame", Vector3.new(6.4, 8, 0.3), leaderboard.CFrame * CFrame.new(0, 0, 0.1), GOLD)
	place(room, Props.Jukebox, back * CFrame.new(14.3, 0.1, -1.3), true, 0.8)
	place(room, Props.FreezerDoor, back * CFrame.new(-14.2, 0.1, -0.4), false)
	local freezer = trim(room, "FreezerSign", Vector3.new(5.2, 1.3, 0.2), back * CFrame.new(-14.2, 9.4, -0.3), rgb(60, 130, 176))
	sign(freezer, "PEAS ONLY")

	for _, spot in { { -11.9, 5 }, { 11.9, 5 }, { -11.9, 13.6 }, { 11.9, 13.6 } } do
		local lamp = place(room, Decor.Lamp, CFrame.new(spot[1], Y + ROOM.Y, spot[2]), false, 0.5)
		local bulb = lamp:FindFirstChild("Bulb") :: BasePart?
		if bulb then
			glow(bulb, rgb(255, 200, 128), 15, 0.4)
		end
	end
	place(room, Props.FanMount, CFrame.new(0, Y + ROOM.Y, 9), false)
	local blades = place(room, Props.FanBlades, CFrame.new(0, Y + ROOM.Y - 1.6, 9), false)
	CollectionService:AddTag(blades, "Fan")

	-- The big art posters: at both ends of the booths and over the freezer
	for i, spot in { CFrame.new(-ROOM.X / 2 + 0.2, Y + 8.6, 22.9) * CFrame.Angles(0, -math.pi / 2, 0), CFrame.new(ROOM.X / 2 - 0.2, Y + 8.6, 22.9) * CFrame.Angles(0, math.pi / 2, 0), back * CFrame.new(-14.2, 13.3, -0.2) } do
		picture(room, "poster_" .. i, if i == 3 then Vector2.new(3.2, 4.8) else Vector2.new(4, 6), spot, WOOD, false)
	end
	-- Posters over the hoods
	for index = 1, Config.KITCHEN_COUNT do
		poster(room, Config.KITCHEN_COUNT + index, Config.kitchenCFrame(index) * CFrame.new(0, 14.3, Config.KITCHEN_SIZE.Z / 2 - 0.2), 0.46)
	end

	room.Parent = map
	return room
end

-- The Dinner Rush counter ------------------------------------------------------------------------------------
-- The menu over the counter: every way a dinner can roll, and what it does to your Tips.
local function menuBoard(target: BasePart)
	local gui = signFace(target)
	signText(gui, "TODAY'S LUCK", UDim2.fromScale(0.03, 0.03), UDim2.fromScale(0.94, 0.16), YELLOW)
	local rows = math.ceil((#Config.Rolls - 1) / 2)
	for i = 2, #Config.Rolls do
		local roll, long = Config.Rolls[i], i - 2 >= rows -- the numbers in the second column are far longer
		local function cell(content: string, x: number, width: number, color: Color3): TextLabel
			return signText(gui, content, UDim2.fromScale(x, 0.21 + (i - 2) % rows * 0.69 / rows), UDim2.fromScale(width, 0.12), color)
		end
		cell(roll.name, if long then 0.45 else 0.03, 0.15, roll.color).TextXAlignment = Enum.TextXAlignment.Left
		cell("1 in " .. Format.commas(roll.odds), if long then 0.605 else 0.17, if long then 0.2 else 0.13, WHITE)
		cell(Format.times(roll.mult) .. " Tips", if long then 0.81 else 0.3, if long then 0.16 else 0.11, roll.color).TextXAlignment = Enum.TextXAlignment.Right
	end
	signText(gui, "Odds at luck x1. Luck x10 makes them ten times as likely.", UDim2.fromScale(0.2, 0.9), UDim2.fromScale(0.6, 0.08), CREAM)
end

local function buildCounter(map: Instance): ProximityPrompt
	local folder = Instance.new("Folder")
	folder.Name = Config.Diner.name
	local diner, top = Config.Diner.cframe, Config.COUNTER_TOP
	local function at(x: number, y: number, z: number): CFrame
		return diner * CFrame.new(x, y, z)
	end

	-- A horseshoe: the long side faces the door, the open side faces the Overload.
	part(folder, "Counter", Vector3.new(22, top - 0.3, 2.8), at(0, (top - 0.3) / 2, 4), rgb(150, 40, 34))
	part(folder, "CounterTop", Vector3.new(22.8, 0.3, 3.5), at(0, top - 0.15, 3.9), CREAM)
	trim(folder, "Edge", Vector3.new(22.9, 0.14, 3.6), at(0, top - 0.24, 3.9), STEEL, Enum.Material.Metal)
	trim(folder, "Kick", Vector3.new(21.8, 0.5, 0.2), at(0, 0.35, 2.55), RUBBER)
	for i = -5, 5 do
		trim(folder, "Stripe", Vector3.new(1.9, 2.3, 0.14), at(i * 2, 1.85, 2.56), if i % 2 == 0 then CREAM else RED)
	end
	trim(folder, "UnderGlow", Vector3.new(21.6, 0.12, 0.2), at(0, 3.02, 2.5), rgb(255, 150, 60), Enum.Material.Neon)
	for _, side in { -1, 1 } do
		part(folder, "Wing", Vector3.new(2.4, top - 0.3, 7), at(side * 9.8, (top - 0.3) / 2, 8.9), rgb(150, 40, 34))
		part(folder, "WingTop", Vector3.new(3, 0.3, 7.2), at(side * 9.9, top - 0.15, 9.1), CREAM)
		trim(folder, "Edge", Vector3.new(3.1, 0.14, 7.3), at(side * 9.9, top - 0.24, 9.1), STEEL, Enum.Material.Metal)
		trim(folder, "Panel", Vector3.new(0.14, 2.3, 6.4), at(side * 11.04, 1.85, 8.9), CREAM)
		for i = 0, 2 do
			local stool = at(side * 13, 0.1, 6.3 + i * 2.5)
			place(folder, Props.Stool, stool, true)
			if i ~= 1 and not (side == 1 and i == 0) then
				seat(folder, stool * CFrame.new(0, 2.54, 0) * CFrame.Angles(0, side * math.pi / 2, 0))
			end
			place(folder, Props.Sauces, at(side * 10.4, top, 6.6 + i * 2.5) * CFrame.Angles(0, side * math.pi / 2, 0), false, 0.8)
		end
	end
	place(folder, Props.Register, at(9.5, top, 4.2) * ABOUT_FACE, false)
	place(folder, Props.Bell, at(-9.6, top, 3), false)
	place(folder, Props.CoffeeMachine, at(9.3, top, 11.2) * CFrame.Angles(0, math.pi / 2, 0), false, 0.9)
	place(folder, Props.Cake, at(-9.4, top, 11), false, 0.9)
	place(folder, Props.Plates, at(-9.2, top, 5.4), false, 0.8)

	local pad = trim(folder, "ServePad", Vector3.new(16.6, 0.08, 6.4), at(0, 0.14, 8.9), RUBBER, Enum.Material.Fabric)
	local serve = prompt(pad, "Serve", "Serve your dinner", "")
	serve.MaxActivationDistance = 7
	mat(folder, "QueueMat", at(0, 0.13, 0.6).Position, 12, 2.6, RED, "ORDER HERE")

	-- Hung high enough that a cook looks out underneath it
	local board = trim(folder, "MenuBoard", Vector3.new(22, 4.5, 0.4), at(0, 14.35, 3.4), DARK)
	menuBoard(board)
	sign(board, "SMILE!  They can smell fear.", YELLOW, Enum.NormalId.Back)
	trim(folder, "BoardFrame", Vector3.new(22.7, 5.1, 0.26), board.CFrame, GOLD)
	local strip = trim(folder, "BoardLight", Vector3.new(21, 0.16, 0.5), at(0, 11.7, 3.4), rgb(255, 190, 110), Enum.Material.Neon)
	for _, x in { -6, 6 } do
		glow(trim(folder, "Lamp", Vector3.one * 0.2, strip.CFrame * CFrame.new(x, -0.4, 0), YELLOW), rgb(255, 200, 130), 14, 0.4)
	end
	folder.Parent = map
	return serve
end

-- The Overload ------------------------------------------------------------------------------------------------
local function buildOverload(map: Instance): (ProximityPrompt, ProximityPrompt)
	local chamber, size = Config.Chamber.cframe, Config.Chamber.size
	local folder = Instance.new("Folder")
	folder.Name = "Overload Chamber"
	local function at(x: number, y: number, z: number): CFrame
		return chamber * CFrame.new(x, y, z)
	end
	trim(folder, "Stage", Vector3.new(size.X, 0.16, size.Z), at(0, 0.13, 0), rgb(168, 138, 214))
	part(folder, "Backdrop", Vector3.new(size.X, 15.4, 0.4), at(0, 7.7, size.Z / 2 - 0.2), PURPLE)
	part(folder, "Plinth", Vector3.new(11.4, Config.OVERLOAD_MICROWAVE.Y, 7), chamber * Config.OVERLOAD_MICROWAVE * CFrame.new(0, -Config.OVERLOAD_MICROWAVE.Y / 2, 0), rgb(48, 34, 74))
	for _, side in { -1, 1 } do
		local tube = trim(folder, "Tube", Vector3.new(0.45, 11.4, 0.45), at(side * 8.6, 6.6, size.Z / 2 - 0.8), rgb(196, 96, 255), Enum.Material.Neon)
		glow(tube, rgb(190, 110, 255), 12, 0.9)
		trim(folder, "TubeCap", Vector3.new(0.9, 0.6, 0.9), at(side * 8.6, 12.5, size.Z / 2 - 0.8), GOLD)
		trim(folder, "TubeCap", Vector3.new(0.9, 0.6, 0.9), at(side * 8.6, 0.8, size.Z / 2 - 0.8), GOLD)
	end
	local title = trim(folder, "Title", Vector3.new(14, 2.4, 0.3), at(0, 13.7, size.Z / 2 - 0.7), DARK)
	sign(title, "DO NOT OVERLOAD", rgb(255, 120, 220))
	for i = -7, 7 do
		trim(folder, "Hazard", Vector3.new(1.05, 0.06, 1), at(i * 1.05, 0.23, -1.6), if i % 2 == 0 then YELLOW else DARK)
	end

	local dial = trim(folder, "Dial", Vector3.new(3.6, 0.12, 2.6), chamber * Config.OVERLOAD_DIAL * CFrame.new(0, 0.26, 0), RED)
	local dialPrompt = prompt(dial, "Overload", "Turn the dial past the last number", "Overload")
	dialPrompt.HoldDuration = 1
	dialPrompt.MaxActivationDistance = 5.5
	local mealPad = trim(folder, "MealPad", Vector3.new(4, 0.3, 4), chamber * Config.MEAL_PAD * CFrame.new(0, 0.25, 0), YELLOW)
	local mealPrompt = prompt(mealPad, "BuyMeal", "Buy with Tips", "Mystery Meal")
	mealPrompt.MaxActivationDistance = 5.5
	folder.Parent = map
	return mealPrompt, dialPrompt
end

-- Kitchens --------------------------------------------------------------------------------------
export type Kitchen = {
	index: number,
	cframe: CFrame,
	home: CFrame, -- the microwave's spot
	station: Model, -- counter, mat and prompt: survives every makeover
	prompt: ProximityPrompt,
	shell: Folder?, -- walls, floor, hood and furniture: replaced by every makeover
	owner: Player?,
}
local kitchenFolder: Folder

-- The one piece of each theme's furniture that says the most in a small space
local FURNITURE: { string | Props.Prop } = { "Left", "Left", Props.WaterCooler, "Right", "Side", "Left", "Side", "Left", "Left", "Side" }
local SHUTTERS = { "COOK WANTED", "GONE TO LUNCH", "BACK IN 3:00", "STILL DEFROSTING", "ASK FOR DAVE", "SMELLS FINE", "OPENING SOON-ISH", "NOT A CUPBOARD" }

-- Dresses a kitchen as one of the ten tiers. With no owner it is empty and shuttered.
function World.setKitchen(kitchen: Kitchen, tierIndex: number, ownerName: string?)
	local tier, theme = Config.Tiers[tierIndex], Themes[tierIndex]
	if kitchen.shell then
		kitchen.shell:Destroy()
	end
	local shell = Instance.new("Folder")
	shell.Name = "Kitchen" .. kitchen.index
	kitchen.shell = shell
	local size = Config.KITCHEN_SIZE
	local width, back = size.X - 0.1, size.Z / 2
	local function at(x: number, y: number, z: number): CFrame
		return kitchen.cframe * CFrame.new(x, y, z)
	end

	trim(shell, "Floor", Vector3.new(width, 0.12, size.Z), at(0, 0.1, 0), tier.floor, tier.material)
	local wall = part(shell, "BackWall", Vector3.new(width, 9.8, 0.3), at(0, 4.9, back - 0.15), tier.wall)
	if tierIndex == 1 then
		CollectionService:AddTag(wall, "WallTexture")
	end
	for _, side in { -1, 1 } do
		part(shell, "Divider", Vector3.new(0.2, 4.6, 5), at(side * (size.X / 2 - 0.12), 2.3, back - 2.5), tier.wall:Lerp(Color3.new(), 0.25))
		trim(shell, "DividerCap", Vector3.new(0.24, 0.2, 5.1), at(side * (size.X / 2 - 0.12), 4.7, back - 2.5), STEEL, Enum.Material.Metal)
	end

	-- One long steel hood over the whole row, with the cook's name on it
	part(shell, "Hood", Vector3.new(size.X, 2.3, 4.2), at(0, 10.75, back - 2.1), STEEL)
	trim(shell, "HoodLip", Vector3.new(size.X, 0.24, 4.5), at(0, 9.6, back - 2.2), rgb(150, 158, 166), Enum.Material.Metal)
	local name = trim(shell, "Sign", Vector3.new(size.X - 0.8, 1.7, 0.16), at(0, 10.85, back - 4.27), DARK)
	sign(name, if ownerName then string.format("%s's %s  x%d", ownerName, tier.name, tier.mult) else "Empty Kitchen", if ownerName then WHITE else rgb(150, 146, 140))
	trim(shell, "SignGlow", Vector3.new(size.X - 0.8, 0.12, 0.2), at(0, 9.86, back - 4.3), tier.wall:Lerp(WHITE, 0.25), Enum.Material.Neon)
	local lamp = trim(shell, "HoodLight", Vector3.new(7, 0.1, 0.6), at(Config.STATION.X, 9.44, back - 2.4), rgb(255, 226, 170), Enum.Material.Neon)
	glow(lamp, tier.wall:Lerp(rgb(255, 228, 184), 0.8), 12, if ownerName then 0.6 else 0.15)
	-- One poster each, kept through every makeover
	poster(shell, kitchen.index, at(3.9, 7.35, back - 0.42), 0.42)
	if ownerName then
		place(shell, Decor.WallDecor[tierIndex], at(Config.STATION.X, 8.3, back - 0.35), false, 0.58)
		local furniture = FURNITURE[tierIndex]
		fit(shell, "Furniture", if type(furniture) == "string" then (theme :: any)[furniture] else furniture.Parts, at(3.85, 0.15, back - 2.3), Vector3.new(3.3, 4.9, 4))
	else
		local shutter = part(shell, "Shutter", Vector3.new(width - 0.3, 6.6, 0.2), at(0, 6.2, back - 4.95), CREAM)
		for i = -5, 5, 2 do
			trim(shell, "Stripe", Vector3.new(1, 6.6, 0.24), shutter.CFrame * CFrame.new(i, 0, 0), if kitchen.index % 4 < 2 then TEAL else RED)
		end
		local notice = trim(shell, "Notice", Vector3.new(7.4, 1.8, 0.2), shutter.CFrame * CFrame.new(0, 0.2, -0.16) * CFrame.Angles(0, 0, math.rad(if kitchen.index % 2 == 0 then 3 else -3)), DARK)
		sign(notice, SHUTTERS[kitchen.index] or "COOK WANTED", YELLOW)
	end

	local cabinet, worktop = kitchen.station:FindFirstChild("Cabinet") :: BasePart, kitchen.station:FindFirstChild("Worktop") :: BasePart
	cabinet.Color = tier.wall:Lerp(TEAL, 0.35)
	worktop.Color = tier.wall:Lerp(WHITE, 0.55)
	kitchen.prompt.ObjectText = tier.name .. " microwave"
	kitchen.station:SetAttribute("Tier", tierIndex)
	kitchen.station:SetAttribute("OwnerId", if kitchen.owner then kitchen.owner.UserId else 0)
	shell.Parent = kitchenFolder
end

local function buildKitchen(index: number, stations: Folder): Kitchen
	local cframe = Config.kitchenCFrame(index)
	local home = cframe * Config.STATION
	local model = Instance.new("Model")
	model.Name = tostring(index)
	part(model, "Cabinet", Vector3.new(7.4, 2.75, 4.5), home * CFrame.new(0, 1.375, 0), TEAL)
	part(model, "Worktop", Vector3.new(7.6, 0.25, 4.7), home * CFrame.new(0, 2.875, 0), CREAM)
	local standOn = trim(model, "Mat", Vector3.new(5, 0.1, 3), home * CFrame.new(Config.STAND.Position + Vector3.new(0, 0.2, 0)), rgb(235, 130, 48), Enum.Material.Fabric)
	model.PrimaryPart = standOn
	model:SetAttribute("OccupantId", 0)
	local kitchen: Kitchen = {
		index = index,
		cframe = cframe,
		home = home,
		station = model,
		prompt = prompt(standOn, "Wait", "Cook a dinner", ""),
		shell = nil,
		owner = nil,
	}
	World.setKitchen(kitchen, 1, nil)
	model.Parent = stations
	return kitchen
end

export type Built = { kitchens: { Kitchen }, servePrompt: ProximityPrompt, mealPrompt: ProximityPrompt, dialPrompt: ProximityPrompt, leaderboard: BasePart }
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
	light()
	local room = buildRoom(map)

	-- Inside the front door, looking in, with room for the camera behind
	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "DinerSpawn"
	spawnPad.Size = Vector3.new(6, 0.2, 3)
	spawnPad.CFrame = CFrame.new(0, Y + 0.1, ROOM.Z / 2 - 14.5)
	spawnPad.Transparency = 1
	spawnPad.Anchored = true
	spawnPad.Neutral = true
	spawnPad.Duration = 0
	spawnPad.CanCollide = false
	spawnPad.Parent = map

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

	local servePrompt = buildCounter(map)
	local mealPrompt, dialPrompt = buildOverload(map)

	-- A vending machine and a spice rack, drawn by clients
	for kind, cframe in Config.SpinCorner do
		local block = part(room, kind .. "Machine", Vector3.new(5, 8, 3), cframe * CFrame.new(0, 4, 0), WHITE)
		block.Transparency = 1
		block:SetAttribute("Kind", kind)
		CollectionService:AddTag(block, "SpinMachine")
		prompt(block, "Spin", if kind == "Buddy" then "Spin for Buddies" else "Spin for Aromas", if kind == "Buddy" then "Vending machine" else "Spice rack")
	end

	map.Parent = workspace
	return { kitchens = kitchens, servePrompt = servePrompt, mealPrompt = mealPrompt, dialPrompt = dialPrompt, leaderboard = room:FindFirstChild("Leaderboard") :: BasePart }
end

return World
