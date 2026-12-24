--!strict
-- The card for a Dinner Rush: how rare this dinner rolled, and so what every Tip is multiplied by.
-- A roll without a cutscene counts up big in the middle of the screen, stays there long enough to read, and then
-- moves down out of the way.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local Hud = require(script.Parent.Hud)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local make, text = Ui.make, Ui.text
local SETTLE = 0.35 -- seconds it takes to move down
local CENTRE = UDim2.fromScale(0.5, 0.56)
local CENTRE_SCALE = 1.4
local POP = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local Rolls = {}
local player = Players.LocalPlayer
local rolled: Config.Rolled? = nil
local startedAt = 0
local shownTier = 0
local landed = true

local border = Ui.border(5)
local card = make("Frame", { Name = "RollCard", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(600, 94), BackgroundColor3 = Color3.fromRGB(44, 24, 20), Visible = false, Parent = Hud.gui }, { Ui.round(24), border })
local cardScale = make("UIScale", { Parent = card })
local number = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(200, 37), Size = UDim2.fromOffset(360, 54), Text = "", Parent = card })
local numberScale = make("UIScale", { Parent = number })
local prize = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(484, 37), Size = UDim2.fromOffset(204, 50), Text = "", Parent = card })
local prizeScale = make("UIScale", { Parent = prize })
local footer = text({ Position = UDim2.fromOffset(20, 68), Size = UDim2.new(1, -40, 0, 18), TextColor3 = Ui.SAND, Text = "", Parent = card })

local function pop(scale: UIScale, size: number)
	scale.Scale = size
	TweenService:Create(scale, POP, { Scale = 1 }):Play()
end

local function showTier(tier: number)
	local roll = Config.Rolls[tier]
	shownTier = tier
	number.TextColor3, prize.TextColor3, border.Color = roll.color, roll.color, roll.color
	prize.Text = string.format("%s\n%s TIPS", roll.name:upper(), Format.times(roll.mult))
	pop(numberScale, 1.25)
	pop(prizeScale, 1.2)
end

-- `seen` is for a roll that a cutscene has already counted up.
function Rolls.show(new: Config.Rolled, seen: boolean)
	rolled = new
	startedAt = if seen then -math.huge else os.clock()
	landed = false
	shownTier = 0
	footer.Text = string.format("Luck %s  |  %s", Format.times(new.luck), if new.record then "Your best roll ever!" else "Best ever 1 in " .. Format.commas(player:GetAttribute("BestRoll") :: number? or 0))
	if not seen then
		Sounds.play("whoosh", nil, 1.6)
	end
end

function Rolls.update()
	local serving = player:GetAttribute("Serving") == true
	-- The roll can arrive a moment before Serving does, so give it that moment.
	if not serving and not player:GetAttribute("RunOver") and os.clock() - startedAt > 1 then
		rolled = nil
	end
	local now = rolled
	card.Visible = now ~= nil and not Hud.menuOpen
	if not now then
		return
	end
	-- It ends up below the customers, and above the button that turns up when they are gone.
	local age = os.clock() - startedAt
	local settled = math.clamp((age - Config.ROLL_CLIMB - Config.RESULT_HOLD) / SETTLE, 0, 1)
	settled = settled * settled * (3 - 2 * settled)
	card.Position = CENTRE:Lerp(UDim2.new(0.5, 0, 1, if player:GetAttribute("RunOver") then -226 else -154), settled)
	cardScale.Scale = CENTRE_SCALE + (1 - CENTRE_SCALE) * settled
	if landed then
		return
	end
	local x = math.clamp(age / Config.ROLL_CLIMB, 0, 1)
	local value = if x >= 1 then now.roll else math.floor(now.roll ^ (1 - (1 - x) ^ 2))
	number.Text = "1 in " .. Format.commas(value)
	local tier = Config.rollTier(value)
	if tier ~= shownTier then
		showTier(tier)
		if x < 1 then
			Sounds.play("ding", nil, 0.7 + tier * 0.2)
		end
	end
	if x >= 1 then
		landed = true
		pop(numberScale, 1.4)
		pop(prizeScale, 1.3)
		Sounds.play("register", nil, 0.9 + now.tier * 0.05)
	end
end

return Rolls
