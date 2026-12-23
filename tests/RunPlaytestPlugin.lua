-- Temporary Studio plugin: starts Play mode, only in the generated test place.
if workspace:GetAttribute("MicrowaveMealTest") and not game:GetService("RunService"):IsRunning() then
	task.wait(4)
	local ok, result = pcall(function()
		return game:GetService("StudioTestService"):ExecutePlayModeAsync({})
	end)
	print("[PLAYTEST] FINISHED", ok, result)
end
