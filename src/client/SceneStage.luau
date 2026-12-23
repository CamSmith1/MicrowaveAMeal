--!strict
-- The 3D half of a cutscene: a stage far above the restaurant that gains a layer with every zero of the roll.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ModelBuilder = require(Shared.ModelBuilder)
local Foods = require(Shared.Models.Foods)
local Microwaves = require(Shared.Models.Microwaves)
local Progress = require(script.Parent.Progress)
local Rarity = require(script.Parent.Rarity)
local SceneScreen = require(script.Parent.SceneScreen)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local make = Ui.make
local rgb = Color3.fromRGB
local player = Players.LocalPlayer

local STAGE = CFrame.new(0, 3000, 0) -- the microwave stands here, facing -Z
local HERO = STAGE * CFrame.new(0, 1.7, -1) -- where the finished dinner floats
local SPARKLE, SMOKE, RING, SQUARE = "sparkles_main.dds", "smoke_main.dds", "explosion01_shockwave_main.dds", "SquareParticle.png"
local CONFETTI = { rgb(255, 92, 92), rgb(255, 205, 74), rgb(96, 208, 120), rgb(92, 160, 255), rgb(220, 120, 255) }

-- One entry per row of Config.Rolls: the sky and the sting.
type Look = { sky: Color3, sting: string? }
local LOOKS: { Look } = {
	{ sky = rgb(20, 12, 10) },
	{ sky = rgb(26, 16, 10) },
	{ sky = rgb(62, 24, 8), sting = "tada" },
	{ sky = rgb(78, 52, 6), sting = "jackpot" },
	{ sky = rgb(12, 46, 12), sting = "winner" },
	{ sky = rgb(66, 10, 44), sting = "prize" },
	{ sky = rgb(8, 4, 20), sting = "triumph" },
	{ sky = rgb(142, 104, 40), sting = "hallelujah" },
}

type Actor = { model: Model, at: CFrame }
export type Set = {
	folder: Folder,
	pulse: () -> (), -- a ring of light, and a kick for the lens
	comets: { Part }, -- balls of light circling the microwave
	lens: { blur: BlurEffect, bloom: BloomEffect, color: ColorCorrectionEffect },
	layers: { [number]: Folder },
	moving: { [number]: (number, number) -> () }, -- per layer, every frame: seconds since the start and since the last frame
	colored: { (Color3) -> () }, -- things that follow the colour of the roll
	walls: { Part },
	microwave: Model,
	dish: Model,
	actors: { Actor }, -- other dinners that turn up to watch
	lift: number, -- how far the microwave is off the ground
	shake: number,
	punch: number, -- a sudden zoom that settles again
}
type Screen = typeof(SceneScreen.new(function() end))

local SceneStage = {}
SceneStage.STAGE = STAGE
SceneStage.HERO = HERO

-- Building blocks -------------------------------------------------------------------------------
local function neon(parent: Instance, size: Vector3, cframe: CFrame, color: Color3, shape: Enum.PartType?): Part
	return make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Shape = shape or Enum.PartType.Block,
		Size = size,
		CFrame = cframe,
		Color = color,
		Parent = parent,
	})
end

local function hidden(parent: Instance, size: Vector3, cframe: CFrame): Part
	local part = neon(parent, size, cframe, Color3.new())
	part.Transparency = 1
	return part
end

local function particles(parent: Instance, texture: string, props: { [string]: any }): ParticleEmitter
	props.Texture = "rbxasset://textures/particles/" .. texture
	props.Parent = parent
	return make("ParticleEmitter", props)
end

local function strike(set: Set, first: number, last: number)
	for tier = first, last do
		if set.layers[tier] then
			set.layers[tier]:Destroy()
			set.layers[tier] = nil
		end
		set.moving[tier] = nil
	end
end

local function follow(set: Set, instance: ParticleEmitter | Beam)
	table.insert(set.colored, function(color)
		instance.Color = ColorSequence.new(color)
	end)
end

-- Triangles of light fanning out behind the microwave.
local function rays(set: Set, parent: Instance, count: number, speed: number, brightness: number)
	local hub = hidden(parent, Vector3.one, STAGE * CFrame.new(0, 2, 7))
	local middle = make("Attachment", { Parent = hub })
	for i = 1, count do
		local angle = i / count * 2 * math.pi
		local tip = make("Attachment", { Position = Vector3.new(math.cos(angle), math.sin(angle), 0) * 45, Parent = hub })
		follow(set, make("Beam", {
			Attachment0 = middle,
			Attachment1 = tip,
			Width0 = 0.2,
			Width1 = 45 * math.pi / count,
			Segments = 1,
			FaceCamera = true,
			LightEmission = 1,
			LightInfluence = 0,
			Transparency = NumberSequence.new(1 - brightness, 1),
			Parent = hub,
		}))
	end
	return function(now: number)
		hub.CFrame = STAGE * CFrame.new(0, 2, 7) * CFrame.Angles(0, 0, now * speed)
	end
end

-- What each row adds to the stage -----------------------------------------------------------------
type Layer = (set: Set, folder: Folder) -> ((number, number) -> ())?
local LAYERS: { [number]: Layer } = {}

-- Sizzling: embers come up from below.
LAYERS[3] = function(set: Set, folder: Folder)
	follow(set, particles(hidden(folder, Vector3.new(16, 0.2, 10), STAGE * CFrame.new(0, -2.5, 1)), SPARKLE, {
		Rate = 70,
		Lifetime = NumberRange.new(1, 2.2),
		Speed = NumberRange.new(4, 10),
		SpreadAngle = Vector2.new(18, 18),
		Size = NumberSequence.new(0.5, 0),
		LightEmission = 1,
		LightInfluence = 0,
	}))
	return nil
end

-- Golden: the light behind it all, two fans of it turning against each other.
LAYERS[4] = function(set: Set, folder: Folder)
	local wide, narrow = rays(set, folder, 12, 0.3, 0.55), rays(set, folder, 7, -0.5, 0.35)
	return function(now: number)
		wide(now)
		narrow(now)
	end
end

-- Radioactive: the microwave lifts off and starts arcing.
LAYERS[5] = function(set: Set, folder: Folder)
	set.lift = 0.9
	follow(set, particles(hidden(folder, Vector3.new(22, 1, 12), STAGE * CFrame.new(0, -3.5, 4)), SMOKE, {
		Rate = 26,
		Lifetime = NumberRange.new(1.4, 2.4),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(60, 60),
		Size = NumberSequence.new(4, 9),
		Transparency = NumberSequence.new(0.72, 1),
		LightEmission = 0.7,
		LightInfluence = 0,
	}))
	local bolts, nextAt = {}, 0
	for i = 1, 4 * 5 do
		bolts[i] = neon(folder, Vector3.one, STAGE, Color3.new(1, 1, 1))
	end
	return function(now)
		if now < nextAt then
			return
		end
		nextAt = now + 0.14
		for bolt = 0, 3 do
			local side = if bolt % 2 == 0 then 1 else -1
			local from = STAGE * CFrame.new(side * 2.8, 1 + math.random() * 2.6, -1.5 + math.random() * 2) * CFrame.new(0, set.lift, 0)
			local at = from.Position
			for i = 1, 5 do
				local to = at + Vector3.new(side * (0.7 + math.random() * 1.1), (math.random() - 0.45) * 2.2, (math.random() - 0.5) * 1.2)
				local piece = bolts[bolt * 5 + i]
				piece.Size = Vector3.new(0.09, 0.09, (to - at).Magnitude + 0.05)
				piece.CFrame = CFrame.lookAt((at + to) / 2, to)
				at = to
			end
		end
	end
end

-- Supernova: it leaves the kitchen. Stars stream past, and one of them is far too close.
LAYERS[6] = function(set: Set, folder: Folder)
	local star = neon(folder, Vector3.one * 2, STAGE * CFrame.new(0, 3, 26), rgb(196, 60, 110), Enum.PartType.Ball)
	local core = neon(folder, Vector3.one, star.CFrame, rgb(220, 150, 130), Enum.PartType.Ball)
	star.Transparency = 0.45
	local bornAt: number? = nil
	particles(hidden(folder, Vector3.new(150, 90, 1), STAGE * CFrame.new(0, 2, 150)), SPARKLE, {
		Rate = 260,
		Lifetime = NumberRange.new(1.1, 1.7),
		Speed = NumberRange.new(90, 150),
		SpreadAngle = Vector2.new(4, 4),
		Size = NumberSequence.new(0.5, 1.6),
		Squash = NumberSequence.new(2),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		EmissionDirection = Enum.NormalId.Front,
		LightEmission = 1,
		LightInfluence = 0,
		Color = ColorSequence.new(rgb(255, 236, 214)),
	})
	return function(now: number)
		bornAt = bornAt or now
		local age = now - (bornAt :: number)
		local size = 9 + 11 * (1 - math.exp(-age * 1.5)) + math.sin(now * 9) * 0.5
		star.Size, core.Size = Vector3.one * size, Vector3.one * size * 0.72
	end
end

-- Cosmic: the lights go out, a black hole opens, and every other dinner falls in.
LAYERS[7] = function(set: Set, folder: Folder)
	strike(set, 4, 5)
	local hole = STAGE * CFrame.new(0, 0.5, 30)
	neon(folder, Vector3.one * 25, hole, Color3.new(), Enum.PartType.Ball)
	-- Rings facing the camera, then a flat disc tipped towards it: widest and faintest last.
	for i, size in { 27, 30, 35 } do
		local ring = neon(folder, Vector3.new(0.2, size, size), hole * CFrame.new(0, 0, i) * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 214, 150):Lerp(rgb(120, 36, 60), (i - 1) / 2), Enum.PartType.Cylinder)
		ring.Transparency = (i - 1) * 0.35
	end
	for i, size in { 38, 47, 58 } do
		local disc = neon(folder, Vector3.new(0.3 / i, size, size), hole * CFrame.Angles(math.rad(-9), 0, math.rad(90 + 8)), rgb(170, 92, 40):Lerp(rgb(96, 24, 70), (i - 1) / 2), Enum.PartType.Cylinder)
		disc.Transparency = 0.1 + (i - 1) * 0.3
	end
	for i, data in Foods.Foods do
		local model = ModelBuilder.build(data.Name, data.Parts)
		model:ScaleTo(1.3)
		model.Parent = set.folder
		set.actors[i] = { model = model, at = STAGE * CFrame.new(0, 4, 30) }
	end
	return function(now)
		for i, actor in set.actors do
			local angle = now * 1.7 + i * math.pi / 4
			actor.at = STAGE * CFrame.new(0, 3.5, 13) * CFrame.Angles(0.35, 0, 0.2) * CFrame.new(math.cos(angle) * 14, 0, math.sin(angle) * 9) * CFrame.Angles(now * 2 + i, now, 0)
		end
	end
end

-- Evenly Heated: everything stops. The other dinners come back and sing.
LAYERS[8] = function(set: Set, folder: Folder)
	strike(set, 3, 7)
	set.lift, set.shake = 0, 0
	local turn = rays(set, folder, 16, 0.08, 0.5)
	local halo = {}
	for i = 1, 22 do
		halo[i] = neon(folder, Vector3.one * 0.32, STAGE, rgb(200, 126, 26), Enum.PartType.Ball)
	end
	return function(now)
		turn(now)
		for i, ball in halo do
			local angle = i / #halo * 2 * math.pi + now * 0.4
			ball.CFrame = STAGE * CFrame.new(math.cos(angle) * 2.6, 5.1 + math.sin(now * 1.5) * 0.12, math.sin(angle) * 1.1)
		end
		for i, actor in set.actors do
			local angle = math.rad(-66 + (i - 1) * 132 / 7)
			local sway = math.abs(math.sin(now * 2.6 + i % 2 * math.pi / 2))
			actor.at = STAGE * CFrame.new(math.sin(angle) * 9.5, -0.4 + sway * 0.7, 1 + math.cos(angle) * 4) * CFrame.Angles(0, now * 0.3, math.sin(now * 2.6) * 0.12)
		end
	end
end

-- Fireworks go off behind the finished dinner, faster for rarer ones.
function SceneStage.fireworks(set: Set, tier: number): (number) -> ()
	local nextAt, gap = 0.1, 0.55 - (tier - 3) * 0.08
	return function(since: number)
		if since < nextAt then
			return
		end
		nextAt = since + gap
		local shell = hidden(set.folder, Vector3.one, STAGE * CFrame.new(math.random(-13, 13), math.random(1, 9), math.random(5, 13)))
		local color = if math.random() < 0.5 then Config.Rolls[tier].color else CONFETTI[math.random(#CONFETTI)]
		particles(shell, SPARKLE, {
			Enabled = false,
			Lifetime = NumberRange.new(0.6, 1.3),
			Speed = NumberRange.new(9, 19),
			Drag = 2.4,
			Acceleration = Vector3.new(0, -7, 0),
			SpreadAngle = Vector2.new(180, 180),
			Size = NumberSequence.new(1.1, 0),
			LightEmission = 1,
			LightInfluence = 0,
			Color = ColorSequence.new(Color3.new(1, 1, 1), color),
		}):Emit(46)
		particles(shell, RING, { Enabled = false, Lifetime = NumberRange.new(0.35), Speed = NumberRange.new(0), Size = NumberSequence.new(1, 9), Transparency = NumberSequence.new(0.2, 1), LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(color) }):Emit(1)
		make("PointLight", { Color = color, Range = 20, Brightness = 0.6, Parent = shell })
		Debris:AddItem(shell, 1.4)
	end
end

-- Coloured beams sweeping down onto it from above
function SceneStage.spotlights(set: Set, count: number): (number) -> ()
	local rig = hidden(set.folder, Vector3.one, STAGE)
	local tips = {}
	for i = 1, count do
		local lamp = make("Attachment", { Position = Vector3.new((i - (count + 1) / 2) * 5, 15, 5), Parent = rig })
		tips[i] = make("Attachment", { Parent = rig })
		follow(set, make("Beam", { Attachment0 = lamp, Attachment1 = tips[i], Width0 = 0.5, Width1 = 5.5, Segments = 1, FaceCamera = true, LightEmission = 1, LightInfluence = 0, Transparency = NumberSequence.new(0.45, 0.92), Parent = rig }))
	end
	return function(now: number)
		for i, tip in tips do
			tip.Position = Vector3.new(math.sin(now * 1.7 + i * 1.3) * 5, -1.5, math.cos(now * 1.3 + i) * 2 + 1)
		end
	end
end

-- The stage -----------------------------------------------------------------------------------------------
function SceneStage.build(result: Config.Rolled): Set
	local folder = make("Folder", { Name = "Cutscene", Parent = workspace })
	local walls = {}
	for _, axis in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
		for _, side in { -1, 1 } do
			table.insert(walls, neon(folder, Vector3.one * 400 - axis * 398, STAGE * CFrame.new(axis * side * 200), LOOKS[1].sky))
		end
	end
	local data = Microwaves[Config.bestTier(player:GetAttribute("Rebirths") :: number? or 0)]
	local microwave = ModelBuilder.build(data.Name, data.Parts)
	microwave.Parent = folder
	local dish = Progress.buildDish(player, result)
	dish.Parent = folder
	local camera = workspace.CurrentCamera
	local lens = {
		blur = make("BlurEffect", { Size = 0, Parent = camera }),
		bloom = make("BloomEffect", { Intensity = 0.3, Size = 24, Threshold = 1.5, Parent = camera }),
		color = make("ColorCorrectionEffect", { Contrast = 0.08, Saturation = 0.12, Parent = camera }),
	}
	local rings: { ParticleEmitter } = {}
	local set: Set
	local function pulse()
		for _, ring in rings do
			ring:Emit(1)
		end
		set.punch = 1
		if not GuiService.ReducedMotionEnabled then
			lens.blur.Size = 12
			TweenService:Create(lens.blur, TweenInfo.new(0.25), { Size = 0 }):Play()
		end
	end
	set = { folder = folder, pulse = pulse, comets = {}, lens = lens, layers = {}, moving = {}, colored = {}, walls = walls, microwave = microwave, dish = dish, actors = {}, lift = 0, shake = 0, punch = 0 }

	-- A little white light from the front, and the colour of the roll from inside, behind and below. Lamps take a
	-- moment to come on this far from the restaurant, so most of the light is the ambient set in Cutscene.play.
	make("PointLight", { Range = 34, Brightness = 0.5, Color = rgb(255, 244, 228), Parent = hidden(folder, Vector3.one, STAGE * CFrame.new(5, 8, -11)) })
	for _, spot in { STAGE * CFrame.new(-6, 5, 5), STAGE * CFrame.new(6, -2, -3), STAGE * CFrame.new(0.6, 1.8, -0.4) } do
		local light = make("PointLight", { Range = 16, Brightness = 0.35, Parent = hidden(folder, Vector3.one, spot) })
		table.insert(set.colored, function(color)
			light.Color = color
		end)
	end
	-- One ring of light faces the camera, another races across the floor.
	for i, facing in { Enum.ParticleOrientation.FacingCamera, Enum.ParticleOrientation.VelocityPerpendicular } do
		rings[i] = particles(hidden(folder, Vector3.one, STAGE * CFrame.new(0, if i == 1 then 2 else -0.2, if i == 1 then 3 else 0)), RING, {
			Enabled = false,
			Lifetime = NumberRange.new(0.6),
			Speed = NumberRange.new(0.01),
			Orientation = facing,
			Size = NumberSequence.new(4, 36),
			Transparency = NumberSequence.new(0.1, 1),
			LightEmission = 1,
			LightInfluence = 0,
		})
		follow(set, rings[i])
	end
	-- A pedestal with a lit rim, and energy being sucked into the microwave
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	neon(folder, Vector3.new(0.5, 11, 11), STAGE * CFrame.new(0, -0.3, 0) * flat, rgb(12, 9, 12), Enum.PartType.Cylinder)
	local rim = neon(folder, Vector3.new(0.16, 11.5, 11.5), STAGE * CFrame.new(0, -0.2, 0) * flat, Color3.new(), Enum.PartType.Cylinder)
	table.insert(set.colored, function(color)
		rim.Color = color:Lerp(Color3.new(), 0.35)
	end)
	local energy = particles(hidden(folder, Vector3.one * 19, STAGE * CFrame.new(0, 2, 0)), SPARKLE, {
		Name = "Energy",
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NumberSequence.new(1.6),
		Rate = 90,
		Lifetime = NumberRange.new(0.4, 0.6),
		Speed = NumberRange.new(13, 17),
		Size = NumberSequence.new(0.7, 0.1),
		Transparency = NumberSequence.new(0.7, 0.1),
		LightEmission = 1,
		LightInfluence = 0,
	})
	follow(set, energy)
	-- Comets circle it, faster and faster
	for i = 1, 4 do
		local comet = neon(folder, Vector3.one * 0.22, STAGE, Color3.new(1, 1, 1), Enum.PartType.Ball)
		local head, tail = make("Attachment", { Position = Vector3.new(0, 0.2, 0), Parent = comet }), make("Attachment", { Position = Vector3.new(0, -0.2, 0), Parent = comet })
		local trail = make("Trail", { Attachment0 = head, Attachment1 = tail, Lifetime = 0.45, MinLength = 0.05, FaceCamera = true, LightEmission = 1, LightInfluence = 0, WidthScale = NumberSequence.new(1, 0), Transparency = NumberSequence.new(0.1, 1), Parent = comet })
		table.insert(set.colored, function(color)
			trail.Color = ColorSequence.new(color)
			comet.Color = color:Lerp(Color3.new(), 0.3)
		end)
		set.comets[i] = comet
	end
	return set
end

-- The sting that goes with a roll
function SceneStage.sting(tier: number): string?
	return LOOKS[tier].sting
end

-- The number just gained a zero.
function SceneStage.enterTier(set: Set, screen: Screen, tier: number)
	local roll = Config.Rolls[tier]
	for _, wall in set.walls do
		TweenService:Create(wall, TweenInfo.new(0.35), { Color = LOOKS[tier].sky }):Play()
	end
	if LAYERS[tier] then
		local folder = make("Folder", { Parent = set.folder })
		set.layers[tier] = folder
		set.moving[tier] = LAYERS[tier](set, folder) :: any
	end
	for _, color in set.colored do
		color(roll.color)
	end
	screen.tier(tier)
	Sounds.play("ding", nil, 0.7 + tier * 0.12)
	if tier >= Config.SCENE_TIER then
		set.shake = 0.3
		set.pulse()
	end
end

function SceneStage.reveal(set: Set, screen: Screen, result: Config.Rolled)
	local tier = result.tier
	screen.reveal(result, Rarity.name(tier, Progress.dishName(player, result)))
	Rarity.dress(set.dish, tier)
	Rarity.glow(set.dish, tier)
	set.pulse()
	local energy = set.folder:FindFirstChild("Energy", true) :: ParticleEmitter
	energy.Enabled = false

	-- For a blink everything is black and white, then the colour floods back in.
	local lens, calm = set.lens, GuiService.ReducedMotionEnabled
	if not calm then
		lens.color.Saturation, lens.color.Contrast = -1, 0.7
		lens.bloom.Intensity = 1
		lens.blur.Size = 26
		TweenService:Create(lens.blur, TweenInfo.new(0.4), { Size = 0 }):Play()
	end
	TweenService:Create(lens.color, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Saturation = 0.2, Contrast = 0.1 }):Play()
	TweenService:Create(lens.bloom, TweenInfo.new(0.9), { Intensity = if tier == #Config.Rolls then 0.12 else 0.35 }):Play()

	-- A bubble of light bursts out of it.
	local bubble = neon(set.folder, Vector3.one, HERO, Config.Rolls[tier].color, Enum.PartType.Ball)
	bubble.Transparency = 0.35
	TweenService:Create(bubble, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * 30, Transparency = 1 }):Play()
	Debris:AddItem(bubble, 0.5)

	if tier == Config.SCENE_TIER or tier == #Config.Rolls then
		return -- the microwave lives
	end

	set.shake = 1.1
	Sounds.play("boom")
	Sounds.play("shatter")
	if tier > 4 then
		Sounds.play("fireworks")
	end
	for _, piece in set.microwave:GetChildren() do
		if piece:IsA("BasePart") then
			piece.Anchored = false
			local away = piece.Position - HERO.Position + Vector3.new(math.random() - 0.5, 0.9, 0.4 + math.random() * 0.6)
			piece.AssemblyLinearVelocity = away.Unit * math.random(26, 58)
			piece.AssemblyAngularVelocity = Vector3.new(math.random(-16, 16), math.random(-16, 16), math.random(-16, 16))
		end
	end
	Debris:AddItem(set.microwave, 3)
	local sky = hidden(set.folder, Vector3.new(26, 1, 10), STAGE * CFrame.new(0, 11, 0))
	for _, color in CONFETTI do
		particles(sky, SQUARE, {
			Rate = 9,
			Lifetime = NumberRange.new(2.4, 3.4),
			Speed = NumberRange.new(1, 5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -5, 0),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-260, 260),
			Size = NumberSequence.new(0.28),
			LightInfluence = 0,
			Color = ColorSequence.new(color),
		}):Emit(16)
	end
end

return SceneStage
