--!strict
-- Small derived values from a player's replicated numbers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ModelBuilder = require(Shared.ModelBuilder)
local Foods = require(Shared.Models.Foods)
local Secrets = require(Shared.Models.Secrets)

local Progress = {}

function Progress.secondsLeft(player: Player): number
	local rebirths, level = player:GetAttribute("Rebirths") :: number?, player:GetAttribute("Level") :: number?
	if not rebirths or not level then
		return 0
	end
	local need = Config.heatForLevel(rebirths, level) - (player:GetAttribute("Heat") :: number)
	return need / math.max(1, player:GetAttribute("HeatRate") :: number)
end

function Progress.atCap(player: Player): boolean
	return (player:GetAttribute("Level") :: number? or 1) >= Config.levelCap(player:GetAttribute("Rebirths") :: number? or 0)
end

-- Peas at the bottom of the level bar, golden lasagna at the cap.
function Progress.foodIndex(fraction: number): number
	return math.clamp(1 + math.floor(fraction * 7 + 1e-6), 1, 8)
end

local function dishData(rebirths: number, level: number, secret: number): any
	return if secret > 0 then Secrets[secret] else Foods.Foods[Progress.foodIndex(level / Config.levelCap(rebirths))]
end

-- A new model of a dinner that was just rolled, or else of the one a player would call theirs.
function Progress.buildDish(player: Player, rolled: Config.Rolled?): Model
	local secret = if rolled then rolled.secret else player:GetAttribute("Secret") :: number? or 0
	local level = if rolled then rolled.level else player:GetAttribute("Dish") :: number? or 1
	local data = dishData(player:GetAttribute("Rebirths") :: number? or 0, level, secret)
	return ModelBuilder.build(data.Name, data.Parts)
end

function Progress.dishName(player: Player, rolled: Config.Rolled): string
	return if rolled.secret > 0 then Config.Secrets[rolled.secret] else dishData(player:GetAttribute("Rebirths") :: number? or 0, rolled.level, 0).Name
end

return Progress
