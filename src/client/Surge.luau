--!strict
-- What a Power Surge looks like: the lights dip, then the whole food court runs hot.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Hud = require(script.Parent.Hud)
local Sounds = require(script.Parent.Sounds)

local HOT = Color3.fromRGB(255, 224, 178)
local LAMP_BOOST = 1.8

local Surge = {}

function Surge.start(diner: Instance)
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "SurgeTint"
	tint.Parent = Lighting
	local running = false

	local function to(seconds: number, brightness: number, color: Color3)
		TweenService:Create(tint, TweenInfo.new(seconds), { Brightness = brightness, TintColor = color }):Play()
		task.wait(seconds)
	end
	-- Each lamp remembers its own brightness, because some turn up in the middle of a surge: whoever joins during one
	-- has none at first.
	local function lamps(scale: number)
		for _, light in diner:WaitForChild("Restaurant"):GetDescendants() do
			if light:IsA("PointLight") then
				local calm = light:GetAttribute("Calm") :: number? or light.Brightness
				light:SetAttribute("Calm", calm)
				light.Brightness = calm * scale
			end
		end
	end

	local function refresh()
		local on = (workspace:GetAttribute("SurgeEndsAt") :: number? or 0) > 0
		if on == running then
			return
		end
		running = on
		if on then
			Hud.toast("POWER SURGE! Extra Heat for everyone waiting", nil, 3.5)
			Sounds.play("zap")
			lamps(LAMP_BOOST)
			-- Two slow dips, gentle enough not to strobe.
			for _ = 1, 2 do
				to(0.35, -0.2, Color3.new(1, 1, 1))
				to(0.35, 0.03, HOT)
			end
		else
			Sounds.play("powerdown")
			lamps(1)
			to(1, 0, Color3.new(1, 1, 1))
		end
	end
	workspace:GetAttributeChangedSignal("SurgeEndsAt"):Connect(refresh)
	task.spawn(refresh)
end

return Surge
