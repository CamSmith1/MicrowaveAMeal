--!strict
-- What a roll does to the food itself: gold, glowing green, or worse. The same on the counter, on the plates and
-- in the cutscene. Rows are those of Config.Rolls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)

local rgb = Color3.fromRGB
local PLAIN = 3 -- up to here dinner still looks like dinner
-- `other` takes turns with `color` from piece to piece; `blend` runs smoothly from one to the other instead.
local TINTS: { [number]: { color: Color3, amount: number, other: Color3?, blend: boolean? } } = {
	[4] = { color = rgb(222, 146, 18), amount = 0.85 },
	[5] = { color = rgb(120, 255, 50), amount = 0.7 },
	[6] = { color = rgb(196, 30, 92), amount = 0.75 },
	[7] = { color = rgb(104, 56, 190), amount = 0.8 },
	[8] = { color = rgb(255, 236, 190), amount = 0.45 },
	[9] = { color = rgb(255, 0, 200), amount = 1, other = rgb(18, 10, 18) },
	[10] = { color = rgb(40, 190, 186), amount = 0.85, other = rgb(120, 50, 200), blend = true },
	[11] = { color = rgb(255, 222, 176), amount = 0.12 },
}

local Rarity = {}

function Rarity.dress(dish: Model, tier: number)
	local tint = TINTS[tier]
	if not tint then
		return
	end
	local pieces = dish:GetChildren()
	for i, piece in pieces do
		if piece:IsA("BasePart") and piece.Name ~= "Root" then
			local color = tint.color
			if tint.other then
				color = color:Lerp(tint.other, if tint.blend then i / #pieces else i % 2)
			end
			piece.Color = piece.Color:Lerp(color, tint.amount)
			piece.Material = Enum.Material.SmoothPlastic
		end
	end
	Ui.make("Highlight", { FillColor = tint.color, FillTransparency = 0.8, OutlineColor = tint.color:Lerp(Color3.new(1, 1, 1), 0.6), OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.Occluded, Parent = dish })
end

-- White light washes a dinner out long before coloured light does, so the whiter a lamp is, the dimmer it has to be.
function Rarity.dim(color: Color3): number
	return 1 - 0.65 * math.min(color.R, color.G, color.B)
end

-- Light and sparkles for a dish that stays on show, from the first row that gets a cutscene.
function Rarity.glow(dish: Model, tier: number)
	local root = dish.PrimaryPart
	if tier < Config.SCENE_TIER or not root then
		return
	end
	local color, strength = Config.Rolls[tier].color, math.min(6, tier - Config.SCENE_TIER + 1)
	Ui.make("PointLight", { Color = color, Range = 10 + strength * 2, Brightness = (0.25 + strength * 0.12) * Rarity.dim(color), Parent = root })
	Ui.make("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(color),
		Rate = 6 + strength * 6,
		Lifetime = NumberRange.new(0.6, 1.4),
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(70, 70),
		Size = NumberSequence.new(0.35, 0),
		LightEmission = 1,
		LightInfluence = 0,
		Parent = root,
	})
end

-- "Golden Cup Noodles". Ordinary dinners keep their ordinary names.
function Rarity.name(tier: number, dinner: string): string
	return if tier > PLAIN then Config.Rolls[tier].name .. " " .. dinner else dinner
end

return Rarity
