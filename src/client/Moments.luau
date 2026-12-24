--!strict
-- Small things to do while dinner cooks. Some just need hitting, wherever they turn up; the rest are games from
-- MiniGames, played on a card. The server decides when they happen and what they pay; ignoring them costs nothing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Hud = require(script.Parent.Hud)
local Images = require(script.Parent.Images)
local MiniGames = require(script.Parent.MiniGames)
local Progress = require(script.Parent.Progress)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local make, text = Ui.make, Ui.text
local rgb = Color3.fromRGB
local GREAT = rgb(140, 240, 110)
local player = Players.LocalPlayer

local Moments = {}
local kind: string? = nil
local startedAt = 0
local send: (string, any?) -> () = function() end

local function left(): number
	return if kind then Config.Moments[kind].seconds - (os.clock() - startedAt) else 0
end

local function finish(answer: any)
	if kind then
		kind = nil
		send("Moment", answer)
	end
end

-- Things to hit --------------------------------------------------------------------------------------------
local LOOKS = {
	Spark = { icon = "icon_heat", color = Ui.ORANGE },
	Boil = { icon = "food_2", color = Ui.PURPLE },
	Alarm = { icon = "icon_rush", color = Ui.RED },
}
local tapsLeft = 0
local spark: TextButton
local sparkText: TextLabel

local function showTaps()
	if kind then
		sparkText.Text = Config.Moments[kind].title .. (if tapsLeft > 1 then " " .. tapsLeft else "")
	end
end

local function moveSpark()
	spark.Position = UDim2.fromScale(0.36 + math.random() * 0.28, 0.36 + math.random() * 0.2)
end

local function hit()
	if not kind or Hud.menuOpen then
		return
	end
	Sounds.play("key", nil, 0.9 + ((Config.Moments[kind].taps or 1) - tapsLeft) * 0.06)
	tapsLeft -= 1
	if tapsLeft > 0 then
		showTaps()
		if kind == "Alarm" then
			moveSpark() -- it does not want to be silenced
		end
	else
		finish(true)
	end
end

spark = Ui.button({ Name = "Spark", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(132, 120), BackgroundColor3 = Ui.ORANGE, Text = "", Visible = false, ZIndex = 5, Parent = Hud.gui }, hit)
local sparkIcon = Ui.icon("icon_heat", { Position = UDim2.fromOffset(26, 4), Size = UDim2.fromOffset(80, 80), Parent = spark })
sparkText = text({ Position = UDim2.fromOffset(8, 84), Size = UDim2.new(1, -16, 0, 26), TextColor3 = Ui.WHITE, Text = "", Parent = spark })

-- The fly never sits still, and gets faster with every swat.
local fly = make("TextButton", { Name = "Fly", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(104, 84), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Visible = false, ZIndex = 6, Parent = Hud.gui })
for _, side in { -1, 1 } do
	make("Frame", { Name = "Wing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * 25, 0.42, 0), Size = UDim2.fromOffset(42, 25), Rotation = side * -28, BackgroundColor3 = rgb(214, 236, 248), BackgroundTransparency = 0.25, ZIndex = 6, Parent = fly }, { Ui.round(13), Ui.border(2, rgb(90, 110, 124)) })
end
make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromOffset(28, 42), BackgroundColor3 = rgb(38, 44, 52), ZIndex = 7, Parent = fly }, { Ui.round(14), Ui.border(2, rgb(14, 16, 20)) })
for _, side in { -1, 1 } do
	make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * 8, 0.34, 0), Size = UDim2.fromOffset(15, 15), BackgroundColor3 = rgb(206, 44, 40), ZIndex = 8, Parent = fly }, { Ui.round(8) })
end
make("UIStroke", { Thickness = 3, Color = Ui.BROWN, Parent = text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromOffset(120, 30), TextColor3 = Ui.WHITE, Text = Config.Moments.Fly.title, ZIndex = 8, Parent = fly }) })
local flyTime = 0
local buzz = Sounds.create("fly")

local function swat()
	if kind == "Fly" and not Hud.menuOpen then
		flyTime += 2 + math.random() * 3 -- off to somewhere else
		hit()
	end
end
fly.Activated:Connect(swat)

local function updateFly(dt: number)
	local taps = Config.Moments.Fly.taps or 1
	flyTime += dt * (1 + (taps - tapsLeft) * 0.45)
	local x = 0.5 + math.sin(flyTime * 1.7) * 0.15 + math.sin(flyTime * 3.9) * 0.05
	local y = 0.42 + math.cos(flyTime * 2.3) * 0.11 + math.sin(flyTime * 5.1) * 0.03
	fly.Rotation = math.cos(flyTime * 1.7) * 26 + math.sin(os.clock() * 40) * 4
	fly.Position = UDim2.fromScale(x, y)
	for _, wing in fly:GetChildren() do
		if wing.Name == "Wing" then
			(wing :: Frame).Size = UDim2.fromOffset(42, 14 + math.abs(math.sin(os.clock() * 50)) * 14)
		end
	end
end

-- Games on a card -------------------------------------------------------------------------------------------------
local SIZE = MiniGames.SIZE
local card = make("Frame", { Name = "MomentCard", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -154), Size = UDim2.fromOffset(SIZE.X + 40, SIZE.Y + 80), BackgroundColor3 = Ui.CREAM, Visible = false, Active = true, ZIndex = 5, Parent = Hud.gui }, { Ui.round(22), Ui.border(4) })
local cardScale = make("UIScale", { Parent = card })
local title = Ui.left({ Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -200, 0, 28), Text = "", Parent = card })
local clock = make("Frame", { Position = UDim2.new(1, -170, 0, 18), Size = UDim2.fromOffset(150, 16), BackgroundColor3 = rgb(110, 74, 56), Parent = card }, { Ui.round(8) })
local clockFill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.ORANGE, Parent = clock }, { Ui.round(8) })
local bar = make("Frame", { Position = UDim2.fromOffset(20, 46), Size = UDim2.new(1, -40, 0, 6), BackgroundColor3 = Ui.SAND, BorderSizePixel = 0, Parent = card }, { Ui.round(3) })
local barFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.GREEN, BorderSizePixel = 0, Parent = bar }, { Ui.round(3) })
local playing: MiniGames.Game? = nil
local area: Frame? = nil

local function clearCard()
	playing = nil
	if area then
		area:Destroy()
		area = nil
	end
end

local function deal(name: string, ask: any)
	clearCard()
	local new = make("Frame", { Position = UDim2.fromOffset(20, 60), Size = UDim2.fromOffset(SIZE.X, SIZE.Y), BackgroundTransparency = 1, Parent = card })
	area = new
	title.Text = Config.Moments[name].title
	barFill.Size = UDim2.fromScale(0, 1)
	local fraction = (player:GetAttribute("Level") :: number? or 1) / Config.levelCap(player:GetAttribute("Rebirths") :: number? or 0)
	playing = MiniGames.Games[name]({
		card = new,
		ask = ask,
		food = "food_" .. Progress.foodIndex(fraction),
		left = left,
		progress = function(x)
			barFill.Size = UDim2.fromScale(math.clamp(x, 0, 1), 1)
		end,
		finish = finish,
	})
	cardScale.Scale = 0.5
	TweenService:Create(cardScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- One pointer for mouse, finger and right stick.
local pointer: Vector2? = nil
local stick = Vector2.zero
local function pointerOn(frame: Frame): Vector2?
	if stick.Magnitude > 0.25 then
		return SIZE / 2 + stick * Vector2.new(SIZE.X, SIZE.Y) * 0.5
	end
	return if pointer then (pointer - frame.AbsolutePosition) / (frame.AbsoluteSize.X / SIZE.X) else nil
end

-- For keys, gamepads and the playtest ---------------------------------------------------------------------------------
function Moments.answer()
	if not kind or Hud.menuOpen then
		return
	end
	if kind == "Fly" then
		swat()
	elseif Config.Moments[kind].taps then
		hit()
	elseif playing and playing.poke then
		playing.poke()
	end
end

function Moments.key(digit: number)
	if kind and not Hud.menuOpen and playing and playing.key then
		playing.key(digit)
	end
end

function Moments.update(dt: number)
	if kind and left() <= 0 then
		kind = nil
	end
	-- An open menu covers the middle of the screen, so a moment waits behind it.
	local showing = kind ~= nil and not Hud.menuOpen
	local isCard = kind ~= nil and MiniGames.Games[kind] ~= nil
	spark.Visible = showing and not isCard and kind ~= "Fly"
	fly.Visible = showing and kind == "Fly"
	card.Visible = showing and isCard
	buzz.Playing = fly.Visible
	if fly.Visible then
		updateFly(dt)
	end
	if card.Visible and kind and area and playing then
		clockFill.Size = UDim2.fromScale(math.clamp(left() / Config.Moments[kind].seconds, 0, 1), 1)
		if playing.update then
			playing.update(dt, pointerOn(area))
		end
	elseif not kind and playing then
		clearCard()
	end
end

local DIGITS = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", [0] = "Zero" }
local PAD = { [Enum.KeyCode.ButtonX] = 1, [Enum.KeyCode.ButtonY] = 2, [Enum.KeyCode.ButtonB] = 3 }
local START_SOUNDS = { Alarm = "done", Boil = "sizzle", Spark = "tip", Catch = "popping", Ice = "ice" }

function Moments.start(remote: RemoteEvent, sender: (string, any?) -> ())
	send = sender
	remote.OnClientEvent:Connect(function(stage: string, a: any, b: any, luckier: boolean?)
		if stage == "Start" then
			clearCard()
			kind, startedAt = a, os.clock()
			tapsLeft = Config.Moments[a].taps or 0
			local look = LOOKS[a]
			if look then
				Images.apply(sparkIcon, look.icon)
				spark.BackgroundColor3 = look.color
				showTaps()
				moveSpark()
			elseif MiniGames.Games[a] then
				deal(a, b)
			end
			Sounds.play(START_SOUNDS[a] or "whoosh", nil, if START_SOUNDS[a] then 1 else 1.7)
		elseif stage == "Stop" then
			kind = nil
		elseif stage == "Result" then
			local good = a > 0
			Hud.toast(if good then string.format("%s +%ds of Heat%s", b, a, if luckier then ", and a bit luckier" else "") else b, if good then GREAT else nil, 1.8)
			Sounds.play(if good then "ding" else "fail")
		end
	end)
	UserInputService.InputBegan:Connect(function(input, handled)
		if input.UserInputType == Enum.UserInputType.Touch then
			pointer, stick = Vector2.new(input.Position.X, input.Position.Y), Vector2.zero
		end
		if handled then
			return
		end
		if kind == "Quiz" and PAD[input.KeyCode] then
			Moments.key(PAD[input.KeyCode])
		elseif input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
			Moments.answer()
		else
			for digit, name in DIGITS do
				if input.KeyCode.Name == name or input.KeyCode.Name == "Keypad" .. name then
					Moments.key(digit)
				end
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			pointer, stick = Vector2.new(input.Position.X, input.Position.Y), Vector2.zero
		elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
			stick = Vector2.new(input.Position.X, -input.Position.Y)
		end
	end)
	RunService.RenderStepped:Connect(Moments.update)
end

return Moments
