--!strict
-- The cutscene for a big roll. Everything goes dark, the number climbs from 1, and every zero it gains makes
-- things worse for the microwave. What comes out at the end is your dinner.
-- This is the clock and the camera; SceneStage is what they film and SceneScreen is what goes on top.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Hud = require(script.Parent.Hud)
local Music = require(script.Parent.Music)
local SceneScreen = require(script.Parent.SceneScreen)
local SceneStage = require(script.Parent.SceneStage)
local Sounds = require(script.Parent.Sounds)

local player = Players.LocalPlayer
local STAGE, HERO = SceneStage.STAGE, SceneStage.HERO
local STAGE_LIGHT = Color3.fromRGB(158, 150, 156)
local SLOW_DOWN = 1.6 -- how hard the climb brakes at the end
local HELD_BREATH = 0.1 -- share of the climb spent holding on the final number
local FADE = 0.35

type Set = SceneStage.Set
type Screen = typeof(SceneScreen.new(function() end))

local Cutscene = {}
Cutscene.clock = os.clock -- the playtest holds this still to take its pictures
local playing = false

local function perform(set: Set, screen: Screen, result: Config.Rolled, skipped: () -> boolean)
	local tier = result.tier
	local climb, total = Config.sceneSeconds(result.roll)
	local zeros, revealsAt = math.log10(result.roll), Config.SCENE_INTRO + climb
	local calm = GuiService.ReducedMotionEnabled
	local camera = workspace.CurrentCamera
	local sounds = { Sounds.create("drumroll"), Sounds.create("hum") }
	for _, sound in sounds do
		sound.Parent = set.folder
		sound:Play()
	end
	local hum, humSpeed = sounds[2], sounds[2].PlaybackSpeed
	SceneStage.enterTier(set, screen, 1)
	local shoot = if tier > Config.SCENE_TIER then SceneStage.fireworks(set, tier) else nil
	local sweep: ((number) -> ())? = nil

	local began, last, shown, spin, revealed = Cutscene.clock(), 0, 1, 0, false
	while not skipped() do
		local now = Cutscene.clock() - began
		if now >= total then
			break
		end
		local dt = now - last
		last = now

		-- The number climbs, brakes and holds its breath.
		local x = math.clamp((now - Config.SCENE_INTRO) / (climb * (1 - HELD_BREATH)), 0, 1)
		local passed = zeros * (1 - (1 - x) ^ SLOW_DOWN)
		local value = if x >= 1 then result.roll else math.floor(10 ^ passed)
		screen.number(value)
		while shown < Config.rollTier(value) do
			shown += 1
			SceneStage.enterTier(set, screen, shown)
		end
		if now < Config.SCENE_INTRO then
			screen.cover(Color3.new(1, 1, 1), now / Config.SCENE_INTRO)
		end
		if not revealed and now >= revealsAt then
			revealed = true
			for _, sound in sounds do
				sound:Stop()
			end
			local sting = SceneStage.sting(tier)
			if sting then
				local sound = Sounds.create(sting)
				sound.Parent = set.folder
				sound:Play()
			end
			SceneStage.reveal(set, screen, result)
			sweep = SceneStage.spotlights(set, tier)
			for _, color in set.colored do
				color(Config.Rolls[tier].color)
			end
		end
		local since = now - revealsAt
		screen.update(now, passed, since)
		if revealed and shoot then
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
		for i, comet in set.comets do
			local radius = if revealed then 4.2 + math.min(3, since * 6) else 6.4 - passed * 0.35
			local angle = spin * 0.8 + i * math.pi / 2
			comet.Transparency = if revealed or passed > 1 then 0 else 1
			comet.CFrame = STAGE * CFrame.new(0, 2 + set.lift, 0) * CFrame.Angles(i * 0.7, 0, i * 0.9) * CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		end

		-- The camera creeps in while the number climbs, jumps at every zero, then whips around the result.
		set.shake = math.max(set.shake * math.exp(-dt * 5), if revealed or shown == #Config.Rolls then 0 else 0.012 * passed)
		local jolt = if calm then Vector3.zero else Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * set.shake
		set.punch *= math.exp(-dt * 7)
		local kick = if calm then 0 else set.punch
		local whip = if calm then 0 else (if tier > 4 then 2 * math.pi else math.pi * 0.6) * math.exp(-since * 5)
		local angle = if revealed then -0.4 + since * 0.16 - whip else math.sin(now * 0.9) * 0.14
		local distance = if revealed then 11.5 - 2.5 * math.exp(-since * 4) else 12.5 - passed * 0.7
		local target = if revealed then HERO.Position + Vector3.new(0, 1, 0) else STAGE.Position + Vector3.new(0, 1.9 + set.lift, 0)
		local from = target + CFrame.Angles(0, angle, 0):VectorToWorldSpace(Vector3.new(0, if revealed then 1.8 else 1, -distance))
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 60 - kick * 14
		camera.CFrame = CFrame.lookAt(from, target) * CFrame.new(jolt) * CFrame.Angles(0, 0, kick * 0.07 * (if shown % 2 == 0 then 1 else -1))

		-- The dinner turns faster and faster inside, then bursts out.
		spin += dt * (if revealed then 1.3 else 2 + passed * 3)
		if revealed then
			local grow = TweenService:GetValue(math.min(1, since / 0.45), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			set.dish:ScaleTo(math.max(0.2, 1.9 * grow))
			set.dish:PivotTo(HERO * CFrame.new(0, math.sin(now * 2) * 0.12, if tier == Config.SCENE_TIER then -3 else 0) * CFrame.Angles(-0.32, 0, 0) * CFrame.Angles(0, spin, 0))
		end
		if not revealed or tier == Config.SCENE_TIER or tier == #Config.Rolls then
			local wobble = if revealed or calm or shown == #Config.Rolls then 0 else 0.012 + 0.014 * passed
			local at = STAGE * CFrame.new((math.random() - 0.5) * wobble, set.lift + (math.random() - 0.5) * wobble, if tier == #Config.Rolls and revealed then 5 else 0) * CFrame.Angles(0, 0, (math.random() - 0.5) * wobble * 0.3)
			set.microwave:PivotTo(at)
			if not revealed then
				set.dish:PivotTo(at * CFrame.new(0.6, 0.7, 0) * CFrame.Angles(0, spin, 0))
			end
			hum.PlaybackSpeed = humSpeed * (1 + passed * 0.16)
		end

		if now > total - FADE then
			screen.cover(Color3.new(), (total - now) / FADE)
		end
		RunService.RenderStepped:Wait()
	end
end

-- Yields until the scene is over. `onSkip` lets the server know the run can go on.
function Cutscene.play(result: Config.Rolled, onSkip: () -> ())
	if playing then
		return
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
	local ambient, outdoor = Lighting.Ambient, Lighting.OutdoorAmbient
	Lighting.Ambient, Lighting.OutdoorAmbient = STAGE_LIGHT, STAGE_LIGHT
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
		local stage, overlay = SceneStage.build(result), SceneScreen.new(skip)
		set, screen = stage, overlay
		perform(stage, overlay, result, function()
			return skipped
		end)
	end)

	-- Whatever happened up there, give the game back.
	button:Disconnect()
	if set then
		set.folder:Destroy()
		for _, effect in { set.lens.blur, set.lens.bloom, set.lens.color } :: { PostEffect } do
			effect:Destroy()
		end
	end
	if screen then
		screen.destroy()
	end
	Lighting.Ambient, Lighting.OutdoorAmbient = ambient, outdoor
	Hud.gui.Enabled = true
	Music.duck(false)
	if humanoid then
		humanoid.WalkSpeed = speed
	end
	camera.FieldOfView = fov
	camera.CFrame = view
	camera.CameraType = Enum.CameraType.Custom
	playing = false
	if not ok then
		warn("[Cutscene]", problem)
	end
end

return Cutscene
