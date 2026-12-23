--!strict
-- Your Dinner Rush queue. Only you see your customers, so any number of cooks can serve at once.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local ModelBuilder = require(Shared.ModelBuilder)
local Foods = require(Shared.Models.Foods)
local Progress = require(script.Parent.Progress)
local Sounds = require(script.Parent.Sounds)

local QUEUE = 5
local SPACING = Vector3.new(3, 0, 3.3) -- the queue trails off diagonally so every bubble shows
local rgb = Color3.fromRGB
local PLEASED, PICKY, BOSS = rgb(52, 224, 134), rgb(255, 250, 236), rgb(255, 208, 56)
local SKINS = { rgb(255, 213, 170), rgb(224, 172, 125), rgb(160, 108, 72), rgb(105, 70, 50) }
local SHIRTS = { rgb(232, 178, 40), rgb(60, 170, 100), rgb(180, 74, 210), rgb(232, 72, 50), rgb(60, 130, 226) }
local HAIR = { rgb(40, 28, 24), rgb(196, 112, 44), rgb(222, 196, 120), rgb(84, 52, 34) }

type Customer = { n: number, model: Model, at: CFrame, bubble: TextLabel, bubbleFrame: Frame, leaving: boolean }

local Rush = {}
local player = Players.LocalPlayer
local queue: { Customer } = {}
local leaving: { Customer } = {}
local laneX = 0
local side = 1
local pace = 1 -- everyone hurries as the run speeds up
local folder = Instance.new("Folder")
folder.Name = "Customers"
folder.Parent = workspace

local function pick<T>(list: { T }): T
	return list[math.random(#list)]
end

-- Standing order: the front customer is at the counter, the rest trail back to the door.
local function spot(place: number): CFrame
	return Config.Diner.cframe * CFrame.new(laneX + side * (3 + (place - 1) * SPACING.X), 0, Config.COUNTER_Z - 3 - (place - 1) * SPACING.Z) * CFrame.Angles(0, math.pi, 0)
end

local function build(n: number): Customer
	local inspector = Config.isInspector(n)
	local skin, shirt, hair = pick(SKINS), pick(SHIRTS), pick(HAIR)
	local trousers = rgb(44, 48, 70)
	if inspector then
		shirt, trousers, hair = rgb(26, 24, 44), rgb(26, 24, 44), BOSS
	end
	local function block(name: string, size: Vector3, position: Vector3, color: Color3): ModelBuilder.PartData
		return { Name = name, Shape = "Block", Size = size, CFrame = CFrame.new(position), Color = color, Material = Enum.Material.SmoothPlastic }
	end
	local parts = {
		block("LeftLeg", Vector3.new(0.95, 2, 1), Vector3.new(-0.5, 1, 0), trousers),
		block("RightLeg", Vector3.new(0.95, 2, 1), Vector3.new(0.5, 1, 0), trousers),
		block("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), shirt),
		block("LeftArm", Vector3.new(0.9, 1.9, 0.9), Vector3.new(-1.5, 3, 0), shirt),
		block("RightArm", Vector3.new(0.9, 1.9, 0.9), Vector3.new(1.5, 3, 0), shirt),
		block("Head", Vector3.new(1.25, 1.2, 1.2), Vector3.new(0, 4.6, 0), skin),
		block("Hair", Vector3.new(1.35, 0.4, 1.35), Vector3.new(0, 5.3, 0.05), hair),
	}
	if inspector then
		table.insert(parts, block("Clipboard", Vector3.new(1, 1.3, 0.12), Vector3.new(1.2, 3, -0.7), rgb(250, 246, 232)))
	end
	local model = ModelBuilder.build("Customer", parts)
	local head = model:FindFirstChild("Head") :: BasePart
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(3.2, 1.3)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.1, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 70
	gui.Parent = head
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(0.92, 0.88)
	frame.Position = UDim2.fromScale(0.04, 0.06)
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.35, 0)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = rgb(20, 36, 42)
	stroke.Parent = frame
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(0.86, 0.8)
	text.Position = UDim2.fromScale(0.07, 0.1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = rgb(20, 36, 42)
	text.Text = (if inspector then "BOSS " else "") .. Format.number(math.ceil(Config.pickiness(n)))
	text.Parent = frame

	return { n = n, model = model, at = spot(QUEUE + 2), bubble = text, bubbleFrame = frame, leaving = false }
end

local function add(n: number)
	local customer = build(n)
	customer.model:PivotTo(customer.at)
	customer.model.Parent = folder
	table.insert(queue, customer)
end

local function floatText(at: Vector3, text: string, color: Color3)
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = at
	anchor.Parent = workspace.Terrain
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(8, 1.3)
	gui.LightInfluence = 0
	gui.Adornee = anchor
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = gui
	TweenService:Create(gui, TweenInfo.new(1.2), { StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0) }):Play()
	Debris:AddItem(anchor, 1.2)
end

function Rush.clear()
	for _, customer in queue do
		customer.leaving = true
		table.insert(leaving, customer)
	end
	queue = {}
end

function Rush.served(n: number, pleased: boolean, tips: number)
	local customer = queue[1]
	if not customer or customer.n ~= n then
		return
	end
	pace = Config.rushSpeed(n + 1)
	table.remove(queue, 1)
	customer.leaving = true
	table.insert(leaving, customer)
	local over = spot(1).Position + Vector3.new(0, 7.4, 0)
	if pleased then
		add(n + QUEUE)
		-- They take a plate with them.
		local fraction = (player:GetAttribute("Level") :: number) / Config.levelCap(player:GetAttribute("Rebirths") :: number)
		local data = Foods.Foods[Progress.foodIndex(fraction)]
		local plate = ModelBuilder.build(data.Name, data.Parts)
		plate:ScaleTo(0.75)
		plate:PivotTo(Config.Diner.cframe * CFrame.new(laneX + side * 3, 3.55, Config.COUNTER_Z))
		plate.Parent = folder
		Debris:AddItem(plate, 0.9)
		floatText(over, "+" .. Format.number(tips) .. " Tips", if Config.isInspector(n) then BOSS else rgb(140, 240, 110))
		Sounds.play("tip", nil, math.min(0.8 + n * 0.015, 1.8))
	else
		floatText(over, "Not good enough!", rgb(255, 96, 70))
		Sounds.play("fail")
		Rush.clear()
	end
end

function Rush.update(dt: number)
	local serving = player:GetAttribute("Serving") == true
	if serving and #queue == 0 then
		local character = player.Character
		if character then
			laneX = math.clamp(Config.Diner.cframe:PointToObjectSpace(character:GetPivot().Position).X, -14, 14)
			side = if laneX > 0 then -1 else 1 -- towards the middle of the room
		end
		pace = 1
		for n = 1, QUEUE do
			add(n)
		end
	elseif not serving and #queue > 0 then
		Rush.clear()
	end

	local flavour = player:GetAttribute("Flavour") :: number? or 0
	local ease = 1 - math.exp(-dt * 9 * pace)
	for place, customer in queue do
		customer.at = customer.at:Lerp(spot(place), ease)
		local walking = (customer.at.Position - spot(place).Position).Magnitude > 0.3
		local bob = if walking then math.abs(math.sin(os.clock() * 12 + customer.n)) * 0.35 else 0
		customer.model:PivotTo(customer.at * CFrame.new(0, bob, 0))
		customer.bubbleFrame.BackgroundColor3 = if flavour < Config.pickiness(customer.n)
			then PICKY
			elseif Config.isInspector(customer.n) then BOSS
			else PLEASED
	end
	-- Walk out along the side of the queue.
	local exit = Config.Diner.cframe * CFrame.new(laneX - side * 3, 0, -Config.Diner.size.Z / 2 - 4)
	for i = #leaving, 1, -1 do
		local customer = leaving[i]
		local offset = exit.Position - customer.at.Position
		if offset.Magnitude < 1.5 then
			customer.model:Destroy()
			table.remove(leaving, i)
		else
			local position = customer.at.Position + offset.Unit * math.min(offset.Magnitude, dt * 22 * pace)
			customer.at = CFrame.lookAt(position, position + offset.Unit)
			customer.model:PivotTo(customer.at * CFrame.new(0, math.abs(math.sin(os.clock() * 12)) * 0.35, 0))
		end
	end
end

return Rush
