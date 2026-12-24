--!strict
-- Runs the cutscenes: the clock and the camera for a dinner's roll, and the wrapping that every scene needs so the
-- game is given back afterwards whatever happens. SceneStage and SpinScene are what goes on in them.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local Hud = require(script.Parent.Hud)
local Music = require(script.Parent.Music)
local SceneFinales = require(script.Parent.SceneFinales)
local SceneKit = require(script.Parent.SceneKit)
local SceneScreen = require(script.Parent.SceneScreen)
local SceneStage = require(script.Parent.SceneStage)
local Sounds = require(script.Parent.Sounds)
local SpinScene = require(script.Parent.SpinScene)

local player = Players.LocalPlayer
local STAGE, HERO = SceneKit.STAGE, SceneKit.HERO
local STAGE_LIGHT, STAGE_SUN = Color3.fromRGB(158, 150, 156), 1.2
local SLOW_DOWN = 1.6 -- how hard the climb brakes at the end
local HELD_BREATH = 0.1 -- share of the climb spent holding on the final number
local FADE = 0.35

type Set = SceneKit.Set
type Screen = typeof(SceneScreen.new(function() end))

local Cutscene = {}
Cutscene.clock = os.clock -- the playtest holds this still to take its pictures
local playing = false

function Cutscene.isPlaying(): boolean
	return playing
end

-- A dinner ---------------------------------------------------------------------------------------------------------
local function rollDinner(set: Set, screen: Screen, rolled: Config.Rolled, nextFrame: () -> (number?, number))
	local tier = rolled.tier
	local roll, survives = Config.Rolls[tier], SceneStage.survives(tier)
	local climb, total = Config.sceneSeconds(rolled.roll)
	local zeros, climbed = math.log10(rolled.roll), Config.SCENE_INTRO + climb
	local interlude = roll.interlude or 0
	local revealsAt = climbed + interlude
	local calm = GuiService.ReducedMotionEnabled
	local sounds = { Sounds.create("drumroll"), Sounds.create("hum") }
	for _, sound in sounds do
		sound.Parent = set.folder
		sound:Play()
	end
	local hum, humSpeed = sounds[2], sounds[2].PlaybackSpeed
	local function hush()
		for _, sound in sounds do
			sound:Stop()
		end
	end
	SceneStage.enterTier(set, screen, 1)
	local finale = SceneFinales.new(tier, set, screen)
	local gentle = tier == SceneFinales.HOMEMADE
	local shoot = if tier > Config.SCENE_TIER and not gentle then SceneKit.fireworks(set, roll.color, math.max(0.16, 0.55 - (tier - 3) * 0.08)) else nil
	local sweep: ((number) -> ())? = nil

	local shown, spin, revealed = 1, 0, false
	while true do
		local now, dt = nextFrame()
		if not now or now >= total then
			break
		end
		-- The number climbs, brakes and holds its breath.
		local x = math.clamp((now - Config.SCENE_INTRO) / (climb * (1 - HELD_BREATH)), 0, 1)
		local passed = zeros * (1 - (1 - x) ^ SLOW_DOWN)
		local value = if x >= 1 then rolled.roll else math.floor(10 ^ passed)
		screen.big("1 in " .. Format.commas(value))
		while shown < Config.rollTier(value) do
			shown += 1
			SceneStage.enterTier(set, screen, shown)
		end
		if now < Config.SCENE_INTRO + 0.2 then -- a little longer, so the last frame of it is completely clear
			screen.cover(Color3.new(1, 1, 1), math.min(1, now / Config.SCENE_INTRO))
		end

		if not revealed and now >= revealsAt then
			revealed = true
			hush()
			local sting = SceneStage.sting(tier)
			if sting then
				local sound = Sounds.create(sting)
				sound.Parent = set.folder
				sound:Play()
			end
			if finale then
				finale.reveal()
			end
			SceneStage.reveal(set, screen, rolled)
			if not gentle then
				sweep = SceneKit.spotlights(set, if tier == SceneFinales.INFINITE then 2 elseif tier == Config.EVENLY_HEATED then 3 else math.min(tier, 7))
				SceneKit.paint(set, roll.color, set.walls[1].Color)
			end
		end
		local since, left = now - revealsAt, total - now
		screen.update(now, passed, since, left)

		-- Between the climb and the reveal, the biggest ones have something else to show first.
		local between = finale ~= nil and not revealed and now >= climbed
		local view: CFrame? = nil
		if between and finale then
			hush()
			view = finale.interlude(now - climbed, interlude)
		elseif revealed and finale then
			view = finale.update(now, since)
		end
		if shoot and revealed and left > Config.RESULT_HOLD then
			shoot(since)
		end
		if sweep then
			sweep(now)
		end
		for _, move in set.moving do
			move(now, dt)
		end
		for _, actor in set.actors do
			actor.model:PivotTo(actor.at)
		end
		-- Comets close in as the number climbs, and fly wide once it is out.
		SceneKit.circle(set, spin * 0.8, if revealed then 4.2 + math.min(3, since * 6) else math.max(3.2, 6.4 - passed * 0.35), revealed or passed > 1)

		spin += dt * (if revealed then 1.3 else 2 + math.min(passed, 7) * 3)
		if view then
			if left > 0 then
				local camera = workspace.CurrentCamera
				camera.CameraType = Enum.CameraType.Scriptable
				camera.FieldOfView = 60
				camera.CFrame = view
			end
		else
			-- The camera creeps in while the number climbs, jumps at every zero, then whips around the result.
			local tense = math.min(passed, 7)
			if not revealed and shown ~= Config.EVENLY_HEATED then
				set.shake = math.max(set.shake, 0.012 * tense)
			end
			local whip = if calm then 0 else (if tier > 4 then 2 * math.pi else math.pi * 0.6) * math.exp(-since * 5)
			local angle = if revealed then -0.4 + since * 0.16 - whip else math.sin(now * 0.9) * 0.14
			local distance = if revealed then 11.5 - 2.5 * math.exp(-since * 4) else 12.5 - tense * 0.7
			local target = if revealed then HERO.Position + Vector3.new(0, 1, 0) else STAGE.Position + Vector3.new(0, 1.9 + set.lift, 0)
			SceneKit.film(set, now, dt, target + CFrame.Angles(0, angle, 0):VectorToWorldSpace(Vector3.new(0, if revealed then 1.8 else 1, -distance)), target)
		end

		-- The dinner turns faster and faster inside, then bursts out.
		if revealed and not gentle then
			local grow = TweenService:GetValue(math.min(1, since / 0.45), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			set.hero:ScaleTo(math.max(0.2, 1.9 * grow))
			set.hero:PivotTo(HERO * CFrame.new(0, math.sin(now * 2) * 0.12, if tier == Config.SCENE_TIER then -3 else 0) * CFrame.Angles(-0.32, 0, 0) * CFrame.Angles(0, spin, 0))
		end
		if not between and (not revealed or survives) then
			local wobble = if revealed or calm or shown == Config.EVENLY_HEATED then 0 else 0.012 + 0.014 * math.min(passed, 7)
			local at = STAGE * CFrame.new((math.random() - 0.5) * wobble, set.lift + (math.random() - 0.5) * wobble, if tier == Config.EVENLY_HEATED and revealed then 5 else 0) * CFrame.Angles(0, 0, (math.random() - 0.5) * wobble * 0.3)
			set.prop:PivotTo(at)
			if not revealed then
				set.hero:PivotTo(at * CFrame.new(0.6, 0.7, 0) * CFrame.Angles(0, spin, 0))
			end
			hum.PlaybackSpeed = humSpeed * (1 + math.min(passed, 7) * 0.16)
		end
		if left < FADE then
			screen.cover(Color3.new(), left / FADE)
		end
	end
end

-- Every scene -----------------------------------------------------------------------------------------------------
-- Yields until the scene is over. `perform` asks for the next frame until there is none.
-- One at a time: a dinner can be rolled by Auto-Serve while a good spin is still on.
local function show(build: () -> Set, perform: (Set, Screen, () -> (number?, number)) -> (), onSkip: () -> ())
	while playing do
		task.wait()
	end
	playing = true
	local skipped = false
	local function skip()
		if not skipped then
			skipped = true
			onSkip()
		end
	end
	local camera = workspace.CurrentCamera
	local view, fov = camera.CFrame, camera.FieldOfView
	local ambient, outdoor, sun = Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness
	Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness = STAGE_LIGHT, STAGE_LIGHT, STAGE_SUN
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local speed = if humanoid then humanoid.WalkSpeed else 0
	if humanoid then
		humanoid.WalkSpeed = 0 -- a stray thumb must not walk you away from the counter
	end
	local button = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB then
			skip()
		end
	end)
	Music.duck(true)
	Hud.gui.Enabled = false
	local set: Set? = nil
	local screen: Screen? = nil
	local ok, problem = pcall(function()
		local stage, overlay = build(), SceneScreen.new(skip)
		set, screen = stage, overlay
		local began, last = nil :: number?, 0
		perform(stage, overlay, function(): (number?, number)
			if began then
				RunService.RenderStepped:Wait()
			end
			local start = began or Cutscene.clock()
			began = start
			local now = Cutscene.clock() - start
			local dt = now - last
			last = now
			-- Somebody who dies has a dinner to get back to, not a cutscene.
			local gone = player.Character ~= character or (humanoid ~= nil and humanoid.Health <= 0)
			return if skipped or gone then nil else now, dt
		end)
	end)

	-- Whatever happened up there, give the game back.
	button:Disconnect()
	if set then
		SceneKit.destroy(set)
	end
	if screen then
		screen.destroy()
	end
	Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness = ambient, outdoor, sun
	Hud.gui.Enabled = true
	Music.duck(false)
	if humanoid then
		humanoid.WalkSpeed = speed
	end
	camera.FieldOfView = fov
	camera.CFrame = view
	camera.CameraType = Enum.CameraType.Custom
	local body = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if body then
		camera.CameraSubject = body -- a new one, if they came back to life in the meantime
	end
	playing = false
	if not ok then
		warn("[Cutscene]", problem)
	end
end

-- `onSkip` lets the server know the run can go on.
function Cutscene.play(rolled: Config.Rolled, onSkip: () -> ())
	show(function()
		return SceneStage.build(rolled)
	end, function(set, screen, nextFrame)
		rollDinner(set, screen, rolled, nextFrame)
	end, onSkip)
end

function Cutscene.spin(kind: string, key: string, isNew: boolean)
	local _, rarity = Config.parseItem(key)
	if not rarity or rarity < Config.SPIN_SCENE then
		return
	end
	show(function()
		return SpinScene.build(kind, rarity)
	end, function(set, screen, nextFrame)
		SpinScene.perform(set, screen, kind, key, isNew, nextFrame)
	end, function() end)
end

return Cutscene
