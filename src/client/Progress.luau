--!strict
-- Small derived values from a player's replicated numbers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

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

return Progress
