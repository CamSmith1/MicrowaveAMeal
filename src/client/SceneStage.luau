--!strict
-- What happens to a dinner: a microwave on the stage, one more layer of trouble for every zero of the roll, and the
-- moment the dinner comes out.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local ModelBuilder = require(Shared.ModelBuilder)
local Foods = require(Shared.Models.Foods)
local Microwaves = require(Shared.Models.Microwaves)
local Progress = require(script.Parent.Progress)
local Rarity = require(script.Parent.Rarity)
local SceneFinales = require(script.Parent.SceneFinales)
local SceneKit = require(script.Parent.SceneKit)
local SceneScreen = require(script.Parent.SceneScreen)
local Sounds = require(script.Parent.Sounds)

local STAGE = SceneKit.STAGE
local SPARKLE, SMOKE = SceneKit.SPARKLE, SceneKit.SMOKE
local neon, hidden, particles, follow, rays, strike = SceneKit.neon, SceneKit.hidden, SceneKit.particles, SceneKit.follow, SceneKit.rays, SceneKit.strike
local rgb = Color3.fromRGB
local player = Players.LocalPlayer

type Set = SceneKit.Set
type Screen = typeof(SceneScreen.new(function() end))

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
	{ sky = rgb(30, 0, 26), sting = "winner" },
	{ sky = rgb(4, 14, 26), sting = "triumph" },
	{ sky = rgb(6, 4, 4) },
}

-- What each row adds to the stage. The biggest are in SceneFinales. -----------------------------------------
type Layer = (set: Set, folder: Folder) -> ((number, number) -> ())?
local LAYERS: { [number]: Layer } = table.clone(SceneFinales.Layers)

-- Sizzling: embers come up from below.
LAYERS[3] = function(set: Set, folder: Folder)
	follow(set, particles(hidden(folder, Vector3.new(16, 0.2, 10), STAGE * CFrame.new(0, -2.5, 1)), SPARKLE, {
		Rate = 70,
		Lifetime = NumberRange.new(1, 2.2),
		Speed = NumberRange.new(4, 10),
		SpreadAngle = Vector2.new(18, 18),
		Size = NumberSequence.new(0.5, 0),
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

local SceneStage = {}

function SceneStage.build(rolled: Config.Rolled): Set
	local data = Microwaves[Config.bestTier(player:GetAttribute("Rebirths") :: number? or 0)]
	return SceneKit.new(LOOKS[1].sky, ModelBuilder.build(data.Name, data.Parts), Progress.buildDish(player, rolled))
end

function SceneStage.sting(tier: number): string?
	return LOOKS[tier].sting
end

-- The number just gained a zero.
function SceneStage.enterTier(set: Set, screen: Screen, tier: number)
	local roll = Config.Rolls[tier]
	if LAYERS[tier] then
		local folder = Instance.new("Folder")
		folder.Parent = set.folder
		set.layers[tier] = folder
		set.moving[tier] = LAYERS[tier](set, folder) :: any
	end
	SceneKit.paint(set, roll.color, LOOKS[tier].sky)
	screen.paint(roll.color, tier == Config.EVENLY_HEATED)
	screen.tearing = tier == SceneFinales.GLITCHED
	Sounds.play("ding", nil, 0.7 + tier * 0.12)
	if tier >= Config.SCENE_TIER then
		screen.title(if tier == SceneFinales.HOMEMADE then "???" else roll.name:upper())
		SceneKit.pulse(set)
	end
end

-- Whether the microwave gets through this one in one piece.
function SceneStage.survives(tier: number): boolean
	return tier == Config.SCENE_TIER or tier == Config.EVENLY_HEATED
end

function SceneStage.reveal(set: Set, screen: Screen, rolled: Config.Rolled)
	local tier = rolled.tier
	local roll, gentle = Config.Rolls[tier], tier == SceneFinales.HOMEMADE
	screen.title(roll.name:upper())
	screen.reveal({
		name = Rarity.name(tier, Progress.dishName(player, rolled)),
		payoff = string.format("%s TIPS FOR THIS WHOLE RUSH%s", Format.times(roll.mult), if rolled.record then "   |   YOUR BEST ROLL EVER" else ""),
		line = roll.line,
		coins = if gentle or tier <= Config.SCENE_TIER then 0 else math.min(48, 8 + (tier - Config.SCENE_TIER) * 8),
		gentle = gentle,
	})
	Rarity.dress(set.hero, tier)
	if gentle then
		return
	end
	Rarity.glow(set.hero, tier)
	SceneKit.burst(set, roll.color, if tier == Config.EVENLY_HEATED then 0.12 else 0.35)
	if not SceneStage.survives(tier) then
		SceneKit.blowUp(set)
		SceneKit.confetti(set)
		if tier > 4 then
			Sounds.play("fireworks")
		end
	end
end

return SceneStage
