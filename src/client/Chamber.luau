--!strict
-- The Overload chamber: a giant copy of a microwave that shakes, then stops existing.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local ModelBuilder = require(Shared.ModelBuilder)
local Microwaves = require(Shared.Models.Microwaves)
local Foods = require(Shared.Models.Foods)
local Props = require(Shared.Models.Buddies)
local Sounds = require(script.Parent.Sounds)
local Stations = require(script.Parent.Stations)

local SCALE = Config.OVERLOAD_SCALE
local home = Config.Chamber.cframe * Config.OVERLOAD_MICROWAVE

local Chamber = {}
local microwave: Model? = nil
local screen: TextLabel? = nil
local food: Model? = nil
local shownTier = 0
local endsAt = 0
local brokenUntil = 0
local lastBeep = 0

local box = ModelBuilder.build("MysteryBox", Props.MysteryBox.Parts)
box:PivotTo(Config.Chamber.cframe * Config.MEAL_PAD * CFrame.new(0, 0.4, 0))
box.Parent = workspace

local function rebuild(tier: number)
	shownTier = tier
	if microwave then
		microwave:Destroy()
	end
	local data = Microwaves[tier]
	local model = ModelBuilder.build(data.Name, data.Parts)
	screen = Stations.addScreen(model)
	model:ScaleTo(SCALE)
	model:PivotTo(home)
	model.Parent = workspace
	microwave = model
end

function Chamber.start(tier: number)
	endsAt = workspace:GetServerTimeNow() + Config.OVERLOAD_SECONDS
	brokenUntil = 0
	rebuild(tier)
	if food then
		food:Destroy()
	end
	local meal = ModelBuilder.build("Mystery", Foods.Mystery.Parts)
	meal:ScaleTo(SCALE)
	meal.Parent = workspace
	food = meal
	local speaker = (microwave :: Model):FindFirstChild("Turntable") :: BasePart
	Sounds.play("door", speaker)
	-- These belong to the microwave, so the explosion silences them.
	for _, name in { "hum", "popping", "alarm" } do
		local sound = Sounds.create(name, speaker)
		sound.Volume *= 2
		sound.PlaybackSpeed *= 1.3
		sound:Play()
	end
end

local function shakeCamera(centre: Vector3)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid then
		return
	end
	local power = math.clamp(1 - (character:GetPivot().Position - centre).Magnitude / 80, 0, 1) * 1.8
	if power <= 0 then
		return
	end
	task.spawn(function()
		local began = os.clock()
		while os.clock() - began < 1 do
			local fade = power * (1 - (os.clock() - began))
			humanoid.CameraOffset = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * fade
			task.wait()
		end
		humanoid.CameraOffset = Vector3.zero
	end)
end

function Chamber.boom(oldTier: number)
	if not microwave or shownTier ~= oldTier then
		rebuild(oldTier)
	end
	endsAt = 0
	brokenUntil = os.clock() + 3
	local centre = (home * CFrame.new(0, 3.5, 0)).Position
	local boom = Instance.new("Explosion")
	boom.Position = centre
	boom.BlastPressure = 0
	boom.DestroyJointRadiusPercent = 0
	boom.ExplosionType = Enum.ExplosionType.NoCraters
	boom.Parent = workspace
	local plinth = Instance.new("Part")
	plinth.Anchored = true
	plinth.CanCollide = false
	plinth.Transparency = 1
	plinth.Position = centre
	plinth.Parent = workspace
	Sounds.play("explosion", plinth)
	Sounds.play("shatter", plinth)
	Sounds.play("powerdown", plinth)
	Debris:AddItem(plinth, 5)

	local wreck = microwave :: Model
	microwave, screen = nil, nil
	for _, piece in wreck:GetDescendants() do
		if piece:IsA("Sound") then
			piece:Stop()
		end
	end
	for _, piece in wreck:GetChildren() do
		if piece:IsA("BasePart") then
			piece.Anchored = false
			piece.CanCollide = piece.Name ~= "Root"
			local away = piece.Position - centre + Vector3.new(math.random() - 0.5, 1.4, math.random() - 0.5)
			piece.AssemblyLinearVelocity = away.Unit * math.random(35, 80)
			piece.AssemblyAngularVelocity = Vector3.new(math.random(-20, 20), math.random(-20, 20), math.random(-20, 20))
		end
	end
	Debris:AddItem(wreck, 5)
	if food then
		food:Destroy()
		food = nil
	end
	for _ = 1, 26 do
		local goo = Instance.new("Part")
		goo.Shape = Enum.PartType.Ball
		goo.Size = Vector3.one * (0.5 + math.random() * 1.1)
		goo.Color = if math.random() < 0.6 then Color3.fromRGB(255, 190, 60) else Color3.fromRGB(130, 230, 80)
		goo.Material = Enum.Material.Neon
		goo.Position = centre + home.LookVector * 5
		goo.AssemblyLinearVelocity = home.LookVector * math.random(5, 45) + Vector3.new(math.random(-35, 35), math.random(20, 60), 0)
		goo.Parent = workspace
		Debris:AddItem(goo, 3 + math.random() * 2)
	end
	shakeCamera(centre)
end

function Chamber.update()
	local now = workspace:GetServerTimeNow()
	if endsAt > 0 and microwave then
		local left = math.max(0, endsAt - now)
		local fury = 1 - left / Config.OVERLOAD_SECONDS
		local shake = 0.06 + fury * 0.4
		local offset = Vector3.new(math.random() - 0.5, math.random() * 0.6, math.random() - 0.5) * shake
		microwave:PivotTo(home * CFrame.new(offset) * CFrame.Angles(0, 0, (math.random() - 0.5) * shake * 0.2))
		local turntable = microwave:FindFirstChild("Turntable") :: BasePart
		if food then
			food:PivotTo(CFrame.new(turntable.Position + Vector3.new(0, turntable.Size.X / 2, 0)) * CFrame.Angles(0, now * 7 % (2 * math.pi), 0))
		end
		local label = screen
		if label then
			label.TextColor3 = Color3.fromRGB(255, 80, 60)
			label.Text = if math.floor(now * 4) % 2 == 0 then Format.clock(left) else "RUN?"
		end
		if now - lastBeep > 0.15 + left * 0.08 then
			lastBeep = now
			Sounds.play("key", turntable, 1 + fury * 0.6)
			if math.random() < 0.3 + fury * 0.4 then
				Sounds.play("zap", turntable, 0.8 + math.random() * 0.6)
			end
		end
	elseif os.clock() > brokenUntil then
		local rebirths = Players.LocalPlayer:GetAttribute("Rebirths") :: number?
		local tier = Config.bestTier(rebirths or 0)
		if not microwave or tier ~= shownTier then
			rebuild(tier)
			if screen then
				screen.Text = "0:00"
			end
		end
	end
end

return Chamber
