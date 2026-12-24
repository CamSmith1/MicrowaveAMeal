--!strict
-- The microwave in every kitchen: model, food on the turntable, light, screen and all its noises.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local ModelBuilder = require(Shared.ModelBuilder)
local Microwaves = require(Shared.Models.Microwaves)
local Foods = require(Shared.Models.Foods)
local Secrets = require(Shared.Models.Secrets)
local Progress = require(script.Parent.Progress)
local Sounds = require(script.Parent.Sounds)

local VIEW_DISTANCE = 110
local WARM = Color3.fromRGB(255, 200, 110)
local GREEN = Color3.fromRGB(120, 255, 150)
local START_DELAY = 1.7 -- door shut and three key presses before the hum
local POPPING_FROM = 0.45 -- how far up the level bar the food starts popping
local OTHERS = 0.2 -- it is a small room: everyone else's microwaves are turned down

type View = {
	station: Model,
	prompt: ProximityPrompt,
	home: CFrame,
	tier: number,
	model: Model,
	speaker: Part, -- outlives a change of microwave, so sounds are not cut off
	turntable: BasePart,
	screen: TextLabel,
	light: PointLight,
	loops: { [string]: Sound },
	food: Model?,
	foodIndex: number,
	spin: number,
	occupied: boolean,
	done: boolean,
	runsAt: number,
}

local Stations = {}
local views: { [Model]: View } = {}

function Stations.addScreen(model: Model): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 80
	gui.LightInfluence = 0
	gui.Parent = model:FindFirstChild("Screen")
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Code
	label.TextScaled = true
	label.TextColor3 = GREEN
	label.Text = "0:00"
	label.Parent = gui
	return label
end

local function buildModel(station: Model, home: CFrame, tier: number): (Model, BasePart, TextLabel, PointLight)
	local data = Microwaves[tier]
	local model = ModelBuilder.build(data.Name, data.Parts)
	model:PivotTo(home)
	model.Parent = station
	local light = Instance.new("PointLight")
	light.Color = WARM
	light.Range = 9
	light.Brightness = 1.3
	light.Enabled = false
	light.Parent = model:FindFirstChild("Lamp")
	return model, model:FindFirstChild("Turntable") :: BasePart, Stations.addScreen(model), light
end

local function add(station: Model)
	local prompt = station:WaitForChild("Mat"):WaitForChild("Wait") :: ProximityPrompt
	if views[station] then
		return
	end
	local home = Config.kitchenCFrame(tonumber(station.Name) :: number) * Config.STATION * CFrame.new(0, 3, 0)
	local tier = station:GetAttribute("Tier") :: number
	local speaker = Instance.new("Part")
	speaker.Name = "Speaker"
	speaker.Size = Vector3.one
	speaker.Transparency = 1
	speaker.Anchored = true
	speaker.CanCollide = false
	speaker.CanQuery = false
	speaker.CFrame = home * CFrame.new(0, 1.5, 0)
	speaker.Parent = station
	local model, turntable, screen, light = buildModel(station, home, tier)
	views[station] = {
		station = station,
		prompt = prompt,
		home = home,
		tier = tier,
		model = model,
		speaker = speaker,
		turntable = turntable,
		screen = screen,
		light = light,
		loops = {
			hum = Sounds.create("hum", speaker),
			sizzle = Sounds.create("sizzle", speaker),
			popping = Sounds.create("popping", speaker),
		},
		food = nil,
		foodIndex = 0,
		spin = 0,
		occupied = false,
		done = false,
		runsAt = 0,
	}
end

function Stations.start(folder: Instance)
	folder.ChildAdded:Connect(function(child)
		add(child :: Model)
	end)
	for _, child in folder:GetChildren() do
		task.spawn(add, child :: Model)
	end
end

-- 0 is an empty turntable; below 0 is a secret dinner.
local function setFood(view: View, index: number)
	if view.foodIndex == index then
		return
	end
	view.foodIndex = index
	if view.food then
		view.food:Destroy()
		view.food = nil
	end
	if index ~= 0 then
		local data = if index > 0 then Foods.Foods[index] else Secrets[-index]
		local food = ModelBuilder.build(data.Name, data.Parts)
		food.Parent = view.station
		view.food = food
	end
end

local function setLoop(sound: Sound, on: boolean)
	if on and not sound.IsPlaying then
		sound:Play()
	elseif not on and sound.IsPlaying then
		sound:Stop()
	end
end

-- Door, three beeps, then it runs. Door again when dinner is abandoned.
local function changeOccupied(view: View, occupied: boolean, done: boolean, volume: number)
	view.occupied = occupied
	Sounds.play("door", view.speaker, nil, volume)
	if not occupied or done then
		return
	end
	view.runsAt = os.clock() + START_DELAY
	for i = 1, 3 do
		task.delay(0.9 + i * 0.22, function()
			if view.occupied then
				Sounds.play("key", view.speaker, if i == 3 then 1.25 else 1, volume)
			end
		end)
	end
end

local function matchTier(view: View)
	local tier = view.station:GetAttribute("Tier") :: number
	if tier ~= view.tier then
		view.model:Destroy()
		view.tier = tier
		view.model, view.turntable, view.screen, view.light = buildModel(view.station, view.home, tier)
	end
end

function Stations.update(dt: number)
	local camera = workspace.CurrentCamera
	for _, view in views do
		matchTier(view)

		local occupantId = view.station:GetAttribute("OccupantId") :: number
		local occupant = if occupantId ~= 0 then Players:GetPlayerByUserId(occupantId) else nil
		-- Only your own microwave offers to cook for you, and only your own is loud.
		local mine = view.station:GetAttribute("OwnerId") == Players.LocalPlayer.UserId
		local volume = if mine then 1 else OTHERS
		view.prompt.Enabled = occupantId == 0 and mine
		for name, loop in view.loops do
			loop.Volume = Sounds.Specs[name].volume * volume
		end
		local done = view.station:GetAttribute("Done") == true
		local progress = view.station:GetAttribute("Progress") :: number? or 0
		if view.occupied ~= (occupant ~= nil) then
			changeOccupied(view, occupant ~= nil, done, volume)
		end
		if done ~= view.done then
			view.done = done
			if done and occupant then
				Sounds.play("done", view.speaker, nil, volume)
			end
		end

		local running = occupant ~= nil and not done and os.clock() >= view.runsAt
		view.light.Enabled = running
		setLoop(view.loops.hum, running)
		setLoop(view.loops.sizzle, running)
		setLoop(view.loops.popping, running and progress >= POPPING_FROM)

		local secret = view.station:GetAttribute("Secret") :: number? or 0
		setFood(view, if not occupant then 0 elseif secret > 0 then -secret else Progress.foodIndex(progress))
		if view.station:GetAttribute("OwnerId") == 0 then
			view.screen.Text = "--:--"
		elseif not occupant then
			view.screen.Text = "WAIT"
		elseif done then
			view.screen.Text = "DONE"
		else
			view.screen.Text = Format.clock(Progress.secondsLeft(occupant))
		end
		if view.food and (camera.CFrame.Position - view.home.Position).Magnitude < VIEW_DISTANCE then
			if running then
				view.spin += dt * 1.2
			end
			local top = view.turntable.Position + Vector3.new(0, view.turntable.Size.X / 2, 0)
			view.food:PivotTo((view.home - view.home.Position + top) * CFrame.Angles(0, view.spin, 0))
		end
	end
end

function Stations.ding(player: Player)
	for station, view in views do
		if station:GetAttribute("OwnerId") == player.UserId then
			Sounds.play("ding", view.speaker, nil, if player == Players.LocalPlayer then 1 else OTHERS)
		end
	end
end

-- A kitchen just became its next tier: smoke, whoosh, and the walls are different.
function Stations.makeover(index: number)
	local frame = Config.kitchenCFrame(index)
	local cloud = Instance.new("Part")
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanQuery = false
	cloud.Transparency = 1
	cloud.Size = Vector3.new(Config.KITCHEN_SIZE.X - 4, 6, Config.KITCHEN_SIZE.Z - 6)
	cloud.CFrame = frame * CFrame.new(0, 4, 0)
	cloud.Parent = workspace
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(255, 244, 220))
	smoke.Lifetime = NumberRange.new(0.8, 1.8)
	smoke.Speed = NumberRange.new(3, 9)
	smoke.SpreadAngle = Vector2.new(180, 180)
	smoke.Size = NumberSequence.new(4, 9)
	smoke.Transparency = NumberSequence.new(0.1, 1)
	smoke.Rate = 0
	smoke.Parent = cloud
	smoke:Emit(90)
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 214, 90))
	sparkle.LightEmission = 0.8
	sparkle.Lifetime = NumberRange.new(1, 2.4)
	sparkle.Speed = NumberRange.new(4, 12)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Size = NumberSequence.new(1, 0)
	sparkle.Rate = 0
	sparkle.Parent = cloud
	sparkle:Emit(70)
	Sounds.play("whoosh", cloud)
	Sounds.play("ding", cloud, 0.8)
	Debris:AddItem(cloud, 4)

	-- The new microwave drops onto the counter.
	for station, view in views do
		if station.Name == tostring(index) then
			matchTier(view)
			local model = view.model
			local drop = Instance.new("NumberValue")
			drop.Value = 9
			drop.Changed:Connect(function(height)
				if model.Parent then
					model:PivotTo(view.home * CFrame.new(0, height, 0))
				end
			end)
			local tween = TweenService:Create(drop, TweenInfo.new(0.8, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { Value = 0 })
			tween.Completed:Once(function()
				drop:Destroy()
			end)
			tween:Play()
		end
	end
end

return Stations
