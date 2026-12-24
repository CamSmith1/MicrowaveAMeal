-- Temporary Studio plugin: starts Play mode, only in the generated test place.
if workspace:GetAttribute("MicrowaveMealTest") and not game:GetService("RunService"):IsRunning() then
	-- New places have this lighting, and only a plugin can set it.
	local Lighting = game:GetService("Lighting")
	Lighting.LightingStyle, Lighting.PrioritizeLightingQuality = Enum.LightingStyle.Realistic, true
	-- A Studio that is still loading ends the session at once, without a result. Then it is worth another go.
	local ok, result
	for _ = 1, 4 do
		task.wait(5)
		ok, result = pcall(function()
			return game:GetService("StudioTestService"):ExecutePlayModeAsync({})
		end)
		if not ok or result ~= nil then
			break
		end
		print("[PLAYTEST] Studio was not ready, trying again")
	end
	if result == nil then
		print("[PLAYTEST] FAIL the game never started")
	end
	print("[PLAYTEST] FINISHED", ok, result)
end
