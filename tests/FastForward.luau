-- Shortens every timer so one playtest can see the whole loop.
return function(Config)
	for _, point in Config.DinnerHeat do
		point[2] = point[2] / 10
	end
	for _, point in Config.MysteryRuns do
		point[2] = point[2] / 14
	end
	Config.SERVE_SECONDS = 0.55
	Config.Machines[1].cost = 2
	Config.SECRET_CHANCE = 0 -- a lucky Fork would upset the counting
	Config.MOMENT_GAP = { min = 1, max = 1.5 }
end
