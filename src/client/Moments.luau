--!strict
-- Small things to do while dinner cooks: catch a spark, calm a boil, silence the smoke alarm,
-- or stop the countdown at 1.00.
-- The server decides when they happen and what they pay; ignoring them costs nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Hud = require(script.Parent.Hud)
local Images = require(script.Parent.Images)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local make, text = Ui.make, Ui.text
local GREAT = Color3.fromRGB(140, 240, 110)

local Moments = {}
local kind: string? = nil
local startedAt = 0
local tapsLeft = 0
local LOOKS = {
	Spark = { icon = "icon_heat", color = Ui.ORANGE },
	Boil = { icon = "food_2", color = Ui.PURPLE },
	Alarm = { icon = "icon_rush", color = Ui.RED },
}
local send: (string, any?) -> () = function() end

local function left(): number
	return if kind then Config.Moments[kind].seconds - (os.clock() - startedAt) else 0
end

local spark: TextButton
local sparkText: TextLabel

local function showTaps()
	if kind then
		sparkText.Text = Config.Moments[kind].label .. (if tapsLeft > 1 then " " .. tapsLeft else "")
	end
end

local function moveSpark()
	spark.Position = UDim2.fromScale(0.38 + math.random() * 0.24, 0.4 + math.random() * 0.15)
end

function Moments.answer()
	if not kind or Hud.menuOpen then
		return
	end
	Sounds.play("key")
	if tapsLeft > 1 then
		tapsLeft -= 1
		showTaps()
		if kind == "Alarm" then
			moveSpark() -- it does not want to be silenced
		end
		return
	end
	local shown = left()
	kind = nil
	send("Moment", shown)
end

spark = Ui.button({ Name = "Spark", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(132, 120), BackgroundColor3 = Ui.ORANGE, Text = "", Visible = false, ZIndex = 5, Parent = Hud.gui }, Moments.answer)
local sparkIcon = Ui.icon("icon_heat", { Position = UDim2.fromOffset(26, 4), Size = UDim2.fromOffset(80, 80), Parent = spark })
sparkText = text({ Position = UDim2.fromOffset(8, 84), Size = UDim2.new(1, -16, 0, 26), TextColor3 = Ui.WHITE, Text = "", Parent = spark })

local timer = make("Frame", { Name = "Timer", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -154), Size = UDim2.fromOffset(400, 108), BackgroundColor3 = Ui.CREAM, Visible = false, ZIndex = 5, Parent = Hud.gui }, { Ui.round(20), Ui.border(4) })
Ui.left({ Position = UDim2.fromOffset(20, 10), Size = UDim2.fromOffset(210, 22), TextColor3 = Ui.SOFT, Text = string.format("Stop it at %.2f", Config.TIMER_TARGET), Parent = timer })
local clock = Ui.left({ Position = UDim2.fromOffset(20, 36), Size = UDim2.fromOffset(200, 60), Font = Enum.Font.Code, Text = "", Parent = timer })
Ui.button({ Name = "Stop", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(140, 76), BackgroundColor3 = Ui.RED, TextSize = 32, Text = "STOP", Parent = timer }, Moments.answer)

function Moments.update()
	if kind and left() <= 0 then
		kind = nil
	end
	-- An open menu covers the middle of the screen, so a moment waits behind it.
	spark.Visible = kind ~= nil and kind ~= "Timer" and not Hud.menuOpen
	timer.Visible = kind == "Timer" and not Hud.menuOpen
end

function Moments.start(remote: RemoteEvent, sender: (string, any?) -> ())
	send = sender
	remote.OnClientEvent:Connect(function(stage: string, a: any, b: any)
		if stage == "Start" then
			kind, startedAt = a, os.clock()
			tapsLeft = Config.Moments[a].taps
			local look = LOOKS[a]
			if look then
				Images.apply(sparkIcon, look.icon)
				spark.BackgroundColor3 = look.color
				showTaps()
				moveSpark()
			end
			Sounds.play(if a == "Alarm" then "done" elseif a == "Boil" then "sizzle" else "tip")
		elseif stage == "Stop" then
			kind = nil
		elseif stage == "Result" then
			local good = a > 0
			Hud.toast(if good then string.format("%s +%d seconds of Heat", b, a) else b, if good then GREAT else nil, 1.8)
			Sounds.play(if good then "ding" else "fail")
		end
		Moments.update()
	end)
	UserInputService.InputBegan:Connect(function(input, handled)
		if not handled and (input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX) then
			Moments.answer()
		end
	end)
	game:GetService("RunService").RenderStepped:Connect(function()
		if timer.Visible then
			clock.Text = string.format("%.2f", math.max(0, left()))
		end
	end)
end

return Moments
