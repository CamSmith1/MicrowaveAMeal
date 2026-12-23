--!strict
-- Where new players get to, and how often the big things happen. Shown on the Creator Dashboard.
local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

-- The first session in order. Changing this order starts a new funnel on the dashboard.
local STEPS = { "Joined", "First wait", "Level 10", "First Dinner Rush", "First Mystery Meal", "First Overload" }
local live = game.GameId ~= 0 and not RunService:IsStudio()

local Analytics = {}

-- Each step is sent once per player, ever.
function Analytics.step(player: Player, data: Config.Data, name: string)
	if data.Seen[name] then
		return
	end
	data.Seen[name] = true
	if live then
		pcall(function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, table.find(STEPS, name) :: number, name)
		end)
	end
end

function Analytics.join(player: Player, data: Config.Data)
	-- Saves from before this existed are not new players, so they stay out of the funnel.
	if not data.Seen.Joined and data.LastSeen > 0 then
		for _, name in STEPS do
			data.Seen[name] = true
		end
	end
	Analytics.step(player, data, "Joined")
end

function Analytics.count(player: Player, event: string, value: number)
	if live then
		pcall(function()
			AnalyticsService:LogCustomEvent(player, event, value)
		end)
	end
end

return Analytics
