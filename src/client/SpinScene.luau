--!strict
-- The cutscene for a good spin. A capsule drops out of the machine, or a jar hops off the spice rack, and shakes: once
-- for every rarity it gets past. Then it opens.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ModelBuilder = require(Shared.ModelBuilder)
local Props = require(Shared.Models.Buddies)
local SceneKit = require(script.Parent.SceneKit)
local SceneScreen = require(script.Parent.SceneScreen)
local Sounds = require(script.Parent.Sounds)

local STAGE = SceneKit.STAGE
local hidden, particles = SceneKit.hidden, SceneKit.particles
local rgb = Color3.fromRGB

local INTRO, DROP, STEP, PAUSE = 0.35, 0.6, 0.38, 0.45
local SHOW = { [4] = 1.4, [5] = 2.6, [6] = 4.4 } -- seconds of show for Epic, Legendary and Mythic
local STINGS = { [4] = "tada", [5] = "prize", [6] = "triumph" }
local REST = STAGE * CFrame.new(0, 1.5, -1.6) -- where the capsule lands
local FROM = STAGE * CFrame.new(0, 1.4, 3.6) -- and where it comes from
local LINES = {
	Buddy = {
		[4] = "It is wrapped up in its own feelings.",
		[5] = "Do not ask how hot the middle is.",
		[6] = "Seven layers, and every one of them has an opinion.",
	},
	Aroma = {
		[4] = "The smoke alarm has already heard about it.",
		[5] = "People are following you now.",
		[6] = "You have not eaten enough. You never have.",
	},
}

type Set = SceneKit.Set
type Screen = typeof(SceneScreen.new(function() end))

local SpinScene = {}

function SpinScene.seconds(rarity: number): number
	return INTRO + DROP + STEP * (rarity - 1) + PAUSE + SHOW[rarity] + Config.RESULT_HOLD
end

-- The capsule: a coloured ball in a slightly bigger clear one, with a band where it twists open
local function buildCapsule(): Model
	local grey = rgb(200, 206, 218)
	return ModelBuilder.build("Capsule", {
		{ Name = "Colour", Shape = "Ball", Size = Vector3.one * 2.5, CFrame = CFrame.new(0, -0.12, 0), Color = grey, Material = Enum.Material.SmoothPlastic },
		{ Name = "Clear", Shape = "Ball", Size = Vector3.one * 2.56, CFrame = CFrame.new(0, 0.16, 0), Color = rgb(244, 248, 255), Material = Enum.Material.SmoothPlastic, Transparency = 0.35 },
		{ Name = "Band", Shape = "Cylinder", Size = Vector3.new(0.3, 2.66, 2.66), CFrame = CFrame.Angles(0, 0, math.pi / 2), Color = rgb(60, 60, 72), Material = Enum.Material.SmoothPlastic },
	})
end

local function buildJar(): Model
	local up = CFrame.Angles(0, 0, math.pi / 2)
	return ModelBuilder.build("Jar", {
		{ Name = "Colour", Shape = "Cylinder", Size = Vector3.new(1.9, 2.1, 2.1), CFrame = CFrame.new(0, -0.35, 0) * up, Color = rgb(200, 206, 218), Material = Enum.Material.SmoothPlastic },
		{ Name = "Glass", Shape = "Cylinder", Size = Vector3.new(2.7, 2.35, 2.35), CFrame = CFrame.new(0, 0, 0) * up, Color = rgb(226, 240, 250), Material = Enum.Material.SmoothPlastic, Transparency = 0.6 },
		{ Name = "Label", Shape = "Block", Size = Vector3.new(1.3, 0.9, 0.1), CFrame = CFrame.new(0, -0.2, -1.17), Color = rgb(250, 240, 214), Material = Enum.Material.SmoothPlastic },
		{ Name = "Clear", Shape = "Cylinder", Size = Vector3.new(0.6, 2.5, 2.5), CFrame = CFrame.new(0, 1.6, 0) * up, Color = rgb(196, 156, 74), Material = Enum.Material.Metal },
	})
end

function SpinScene.build(kind: string, rarity: number): Set
	local machine = if kind == "Buddy" then Props.Vending else Props.SpiceRack
	local prop = ModelBuilder.build(machine.Name, machine.Parts)
	local hero: Model
	if kind == "Buddy" then
		local data = Props.Buddies[rarity]
		hero = ModelBuilder.build(data.Name, data.Parts)
		hero:ScaleTo(0.05)
	else
		hero = buildJar()
	end
	local set = SceneKit.new(rgb(20, 16, 24), prop, hero)
	prop:PivotTo(STAGE * CFrame.new(0, 0, 4.8))
	return set
end

-- `key` is the item, `isNew` whether it is a first for the Buddy book.
function SpinScene.perform(set: Set, screen: Screen, kind: string, key: string, isNew: boolean, nextFrame: () -> (number?, number))
	local _, rarity = Config.parseItem(key)
	local top = rarity or 4
	local info = Config.Rarities[top]
	local thing = if kind == "Buddy" then buildCapsule() else set.hero
	thing.Parent = set.folder
	local colour, lid = thing:FindFirstChild("Colour") :: BasePart, thing:FindFirstChild("Clear") :: BasePart
	local opensAt = INTRO + DROP + STEP * (top - 1) + PAUSE
	local total = SpinScene.seconds(top)

	local shown, opened = 0, false
	local turn = SceneKit.rays(set, set.pedestal, 10, 0.3, if top > 4 then 0.45 else 0.25)
	local shoot: ((number) -> ())?, sweep: ((number) -> ())? = nil, nil
	local wisps: { Part } = {}
	local function step(tier: number)
		shown = tier
		local color = Config.Rarities[tier].color
		colour.Color = color
		SceneKit.paint(set, color, color:Lerp(Color3.new(), 0.84))
		screen.paint(color, false)
		screen.title(Config.Rarities[tier].name:upper())
		SceneKit.pulse(set)
		Sounds.play("ding", nil, 0.6 + tier * 0.16)
	end
	Sounds.play("vend")

	while true do
		local clock, dt = nextFrame()
		if not clock or clock >= total then
			break
		end
		local now, since = clock, clock - opensAt
		turn(now)
		if now < INTRO + 0.2 then
			screen.cover(Color3.new(1, 1, 1), math.min(1, now / INTRO))
		end

		if not opened then
			-- Out it comes, over the edge and onto the stand.
			local fall = math.clamp((now - INTRO) / DROP, 0, 1)
			local at = FROM:Lerp(REST, fall) * CFrame.new(0, math.sin(fall * math.pi) * 2.6, 0) * CFrame.Angles((1 - fall) * (if kind == "Buddy" then -6 else 0), 0, 0)
			local shaking = now - INTRO - DROP
			if shaking >= 0 then
				local wanted = math.min(top, 1 + math.floor(shaking / STEP))
				while shown < wanted do
					step(shown + 1)
				end
				local x = (shaking / STEP) % 1
				local nerves = if shaking > STEP * (top - 1) then 1 else 1 - x
				at *= CFrame.new(0, if shaking < STEP * top then math.sin(x * math.pi) * 0.7 else 0, 0) * CFrame.Angles(0, 0, math.sin(now * 46) * 0.16 * nerves)
			end
			thing:PivotTo(at)
			set.prop:PivotTo(STAGE * CFrame.new(math.sin(now * 60) * 0.06 * (1 - fall), 0, 4.8))
			if since >= 0 then
				opened = true
				local boost = Config.itemValue(kind, key)
				screen.reveal({
					big = Config.itemName(kind, key):upper(),
					name = string.format("%s  |  %.4g%% base chance", if kind == "Buddy" then "Food Buddy" else "Aroma", info.odds),
					payoff = string.format("+%s HEAT BOOST%s", tostring(math.round(boost * 100) / 100), if isNew then "   |   NEW IN YOUR BUDDY BOOK" else ""),
					line = LINES[kind][top],
					coins = 0,
				})
				SceneKit.burst(set, info.color, 0.35)
				SceneKit.confetti(set)
				local sting = Sounds.create(STINGS[top])
				sting.Parent = set.folder
				sting:Play()
				set.shake = 0.5 + top * 0.1
				-- The lid flies off, and a capsule's other half falls away.
				TweenService:Create(lid, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = lid.CFrame * CFrame.new(0, 0, 0) + Vector3.new(3, 9, 3), Transparency = 1 }):Play()
				if kind == "Buddy" then
					for _, name in { "Colour", "Band" } do
						TweenService:Create(thing:FindFirstChild(name) :: BasePart, TweenInfo.new(0.5), { Position = REST.Position - Vector3.new(0, 4, -2), Transparency = 1 }):Play()
					end
				else
					Sounds.play("steam")
					particles(hidden(set.folder, Vector3.new(1.4, 0.2, 1.4), REST * CFrame.new(0, 2.4, 0)), SceneKit.SMOKE, { Rate = 26, Lifetime = NumberRange.new(1.4, 2.4), Speed = NumberRange.new(3, 5), SpreadAngle = Vector2.new(16, 16), Size = NumberSequence.new(0.8, 4), Transparency = NumberSequence.new(0.55, 1), LightEmission = 0.6, Color = ColorSequence.new(info.color) })
					for i = 1, 6 do
						wisps[i] = SceneKit.comet(set, set.folder, 0.4)
					end
				end
				if top > 4 then
					Sounds.play("fireworks")
					shoot = SceneKit.fireworks(set, info.color, if top == 6 then 0.26 else 0.42)
					sweep = SceneKit.spotlights(set, top)
				end
				SceneKit.paint(set, info.color, info.color:Lerp(Color3.new(), 0.8))
			end
		else
			local grow = TweenService:GetValue(math.min(1, since / 0.5), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			local rise = 1.1 * (1 - math.exp(-since * 4)) -- clear of its own name
			if kind == "Buddy" then
				local hop = math.abs(math.sin(since * 4.2)) * 0.8 * math.exp(-since * 0.25)
				set.hero:ScaleTo(math.max(0.05, 2.1 * grow))
				set.hero:PivotTo(STAGE * CFrame.new(0, 0.1 + rise + hop, -1.6) * CFrame.Angles(0, math.sin(since * 1.3) * 0.5 + math.max(0, 1 - since) ^ 2 * 9, 0))
			else
				thing:PivotTo(REST * CFrame.new(0, rise + math.sin(since * 2) * 0.1, 0) * CFrame.Angles(0, since * 0.6, math.sin(since * 3) * 0.05))
				-- The smell winds its way up.
				for i, wisp in wisps do
					local climb = (since * 0.42 + i / 6) % 1
					local angle = climb * 9 + i * math.pi / 3
					local reach = 0.6 + climb * 3.4
					wisp.Transparency = climb
					wisp.CFrame = REST * CFrame.new(math.cos(angle) * reach, 1.4 + rise + climb * 7, math.sin(angle) * reach)
				end
			end
			if shoot and since < SHOW[top] then
				shoot(since)
			end
			if sweep then
				sweep(now)
			end
		end

		screen.update(now, math.max(0, shown), since, total - now)
		SceneKit.circle(set, now * 3, if opened then 4.4 + math.min(3, since * 6) else 5, opened and top > 4)
		local whip = if opened then (if top > 4 then 2 * math.pi else math.pi * 0.5) * math.exp(-since * 5) else 0
		local angle = if opened then -0.3 + since * 0.12 - whip else math.sin(now) * 0.12
		local distance = if opened then 10.6 - 2.4 * math.exp(-since * 4) else 12.4 - shown * 0.55
		local target = (STAGE * CFrame.new(0, if opened then 2.7 else 2.3, -1)).Position
		SceneKit.film(set, now, dt, target + CFrame.Angles(0, angle, 0):VectorToWorldSpace(Vector3.new(0, 1.4, -distance)), target)
	end
end

return SpinScene
