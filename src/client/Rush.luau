--!strict
-- Your Dinner Rush queue, and the dinner on the counter that they eat up.
-- Only you see your customers, so any number of cooks can serve at once.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local People = require(script.Parent.People)
local Progress = require(script.Parent.Progress)
local Rarity = require(script.Parent.Rarity)
local Sounds = require(script.Parent.Sounds)

local QUEUE = 5
local SPACING = Vector3.new(2.5, 0, 2.9) -- the queue trails off diagonally so every bubble shows
local rgb = Color3.fromRGB
local PLEASED, PICKY, BOSS = rgb(52, 224, 134), rgb(255, 250, 236), rgb(255, 208, 56)

type Customer = { n: number, model: Model, at: CFrame, bubble: TextLabel, bubbleFrame: Frame, leaving: boolean }

local Rush = {}
local player = Players.LocalPlayer
local queue: { Customer } = {}
local leaving: { Customer } = {}
local laneX = 0
local side = 1
local pace = 1 -- everyone hurries as the run speeds up
local dish: Model? = nil
local portions = 1
local rolled: Config.Rolled? = nil
local folder = Instance.new("Folder")
folder.Name = "Customers"
folder.Parent = workspace

local random = Random.new()

-- Standing order: the front customer is at the counter, the rest trail back to the door.
local function spot(place: number): CFrame
	return Config.Diner.cframe * CFrame.new(laneX + side * (3 + (place - 1) * SPACING.X), 0.1, Config.COUNTER_Z - 3 - (place - 1) * SPACING.Z) * CFrame.Angles(0, math.pi, 0)
end

local function build(n: number): Customer
	local inspector = Config.isInspector(n)
	local model = People.build(random, inspector, false)
	local head = model:FindFirstChild("Head") :: BasePart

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

	return { n = n, model = model, at = Config.DOOR * CFrame.new(random:NextNumber(-2, 2), 0.1, 0), bubble = text, bubbleFrame = frame, leaving = false }
end

local function add(n: number)
	local customer = build(n)
	customer.model:PivotTo(customer.at)
	customer.model.Parent = folder
	table.insert(queue, customer)
end

local function floatText(at: Vector3, text: string, color: Color3, life: number)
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
	TweenService:Create(gui, TweenInfo.new(life), { StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0) }):Play()
	Debris:AddItem(anchor, life)
end

-- The dinner shrinks with every customer until there is nothing left to serve.
local function shrinkDish(served: number)
	if dish then
		dish:ScaleTo(0.3 + 1.5 * math.max(0, 1 - served / portions))
		dish:PivotTo(Config.Diner.cframe * CFrame.new(laneX, Config.COUNTER_TOP, Config.COUNTER_Z))
	end
end

-- The dinner on the counter has been rolled, and looks the part from now on.
function Rush.roll(new: Config.Rolled)
	rolled = new
	if dish then
		dish:Destroy()
		local fresh = Progress.buildDish(player, new)
		Rarity.dress(fresh, new.tier)
		Rarity.glow(fresh, new.tier)
		fresh.Parent = folder
		dish = fresh
		shrinkDish(0)
	end
end

-- From Golden up, the whole restaurant takes on the colour of the dinner until it is gone.
local mood = Instance.new("ColorCorrectionEffect")
mood.Name = "RushMood"
mood.Parent = Lighting
local function setMood(tier: number)
	local color = if tier > Config.SCENE_TIER then Color3.new(1, 1, 1):Lerp(Config.Rolls[tier].color, 0.22) else Color3.new(1, 1, 1)
	TweenService:Create(mood, TweenInfo.new(0.8), { TintColor = color, Saturation = if tier > Config.SCENE_TIER then 0.15 else 0 }):Play()
end

-- After the cutscene: confetti over the counter, and the mood is set.
function Rush.celebrate(new: Config.Rolled)
	if not dish or not player:GetAttribute("Serving") then
		return
	end
	setMood(new.tier)
	local popper = Instance.new("Attachment")
	popper.WorldCFrame = dish:GetPivot() * CFrame.new(0, 2, 0)
	popper.Parent = workspace.Terrain
	local confetti = Instance.new("ParticleEmitter")
	confetti.Enabled = false
	confetti.Texture = "rbxasset://textures/particles/SquareParticle.png"
	confetti.Color = ColorSequence.new(Config.Rolls[new.tier].color)
	confetti.Lifetime = NumberRange.new(1.2, 2.4)
	confetti.Speed = NumberRange.new(9, 17)
	confetti.SpreadAngle = Vector2.new(50, 50)
	confetti.Drag = 1.5
	confetti.Acceleration = Vector3.new(0, -14, 0)
	confetti.RotSpeed = NumberRange.new(-260, 260)
	confetti.Size = NumberSequence.new(0.24)
	confetti.Parent = popper
	confetti:Emit(20 * new.tier)
	Debris:AddItem(popper, 3)
end

function Rush.clear()
	setMood(1)
	if dish then
		dish:Destroy()
		dish = nil
	end
	for _, customer in queue do
		customer.leaving = true
		table.insert(leaving, customer)
	end
	queue = {}
end

function Rush.served(result: Config.Served)
	local customer = queue[1]
	local n = if result.over then result.n + 1 else result.n
	if not customer or customer.n ~= n then
		return
	end
	pace = Config.rushSpeed(n + 1)
	table.remove(queue, 1)
	customer.leaving = true
	table.insert(leaving, customer)
	local over = spot(1).Position + Vector3.new(0, 4.6, 0)
	if not result.over then
		add(n + QUEUE)
		shrinkDish(n)
		-- They take a plate with them.
		local plate = Progress.buildDish(player, rolled)
		Rarity.dress(plate, if rolled then rolled.tier else 1)
		plate:ScaleTo(0.75)
		plate:PivotTo(Config.Diner.cframe * CFrame.new(laneX + side * 3, Config.COUNTER_TOP, Config.COUNTER_Z))
		plate.Parent = folder
		Debris:AddItem(plate, 0.9)
		floatText(over, "+" .. Format.number(result.tips) .. " Tips", if Config.isInspector(n) then BOSS else rgb(140, 240, 110), 1.2 / pace)
		Sounds.play("tip", nil, math.min(0.8 + n * 0.015, 1.8))
	else
		floatText(over, "Not good enough!", rgb(255, 96, 70), 1.6)
		rolled = nil
		Sounds.play("fail")
		Rush.clear()
	end
end

function Rush.update(dt: number)
	local serving = player:GetAttribute("Serving") == true
	if serving and #queue == 0 then
		local character = player.Character
		if character then
			laneX = math.clamp(Config.Diner.cframe:PointToObjectSpace(character:GetPivot().Position).X, -7, 7)
			side = if laneX > 0 then -1 else 1 -- towards the middle of the room
		end
		pace = 1
		for n = 1, QUEUE do
			add(n)
		end
		portions = math.max(1, Config.customers(player:GetAttribute("Flavour") :: number? or 0))
		dish = Progress.buildDish(player)
		;(dish :: Model).Parent = folder
		shrinkDish(0)
		if rolled then
			Rush.roll(rolled)
		end
	elseif not serving and #queue > 0 then
		rolled = nil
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
	-- Out of the door they came in by, past the side of the queue.
	local exit = Config.DOOR * CFrame.new(side * 1.5, 0.1, 0)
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
