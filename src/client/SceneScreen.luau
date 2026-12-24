--!strict
-- The flat half of a cutscene: letterbox, the words, and everything that shines or breaks on top of the stage.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Images = require(script.Parent.Images)
local Ui = require(script.Parent.Ui)

local make, text = Ui.make, Ui.text
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local LINES, LINES_EVERY = 34, 0.07
local TEARS, TEARS_EVERY = 9, 0.1
local SCRAMBLE = "#@%&?!/<>01"
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 120, 120)),
	ColorSequenceKeypoint.new(0.2, rgb(255, 214, 110)),
	ColorSequenceKeypoint.new(0.4, rgb(140, 240, 150)),
	ColorSequenceKeypoint.new(0.6, rgb(130, 214, 255)),
	ColorSequenceKeypoint.new(0.8, rgb(214, 160, 255)),
	ColorSequenceKeypoint.new(1, rgb(255, 120, 120)),
})
-- What goes wrong when a dinner is Glitched
local ERRORS = {
	{ "dinner.exe", "The middle could not be found." },
	{ "Warning", "Unexpected item in the baking area." },
	{ "microwave.sys", "Are you sure you want to eat this?" },
	{ "Error 404", "Cheese not found." },
	{ "Low memory", "Too many lasagnas are open." },
	{ "fork.dll", "The fork is missing, or was microwaved." },
	{ "Error", "Error." },
	{ "Update", "Your peas are out of date." },
	{ "Problem", "There was a problem showing the problem." },
	{ "dinner.exe", "Dinner has stopped responding to its name." },
}
local ERRORS_BY = 1.15 -- seconds until they are all up

type Words = { label: TextLabel, scale: UIScale, shine: UIGradient }
type Coin = { image: ImageLabel, x: number, delay: number, speed: number, spin: number }
export type Reveal = {
	big: string?, -- replaces the number
	name: string,
	payoff: string,
	line: string,
	coins: number,
	gentle: boolean?, -- no flash and no echoes
}

local SceneScreen = {}

function SceneScreen.new(onSkip: () -> ())
	local calm = GuiService.ReducedMotionEnabled
	local gui = make("ScreenGui", { Name = "MicrowaveCutscene", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 30, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })

	-- Light creeping in from both sides
	local edges = {}
	for i, x in { 0, 1 } do
		edges[i] = make("Frame", { AnchorPoint = Vector2.new(x, 0), Position = UDim2.fromScale(x, 0), Size = UDim2.fromScale(0.22, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui }, {
			make("UIGradient", { Transparency = if x == 0 then NumberSequence.new(0.35, 1) else NumberSequence.new(1, 0.35) }),
		})
	end
	-- Speed lines, pointing at the middle, and torn strips of picture
	local lines: { Frame } = {}
	for i = 1, LINES do
		lines[i] = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, BorderSizePixel = 0, Visible = false, Parent = gui })
	end
	local tears: { Frame } = {}
	for i = 1, TEARS do
		tears[i] = make("Frame", { BackgroundColor3 = if i % 3 == 0 then WHITE elseif i % 3 == 1 then rgb(0, 240, 255) else rgb(255, 0, 170), BorderSizePixel = 0, Visible = false, ZIndex = 6, Parent = gui })
	end
	for _, y in { 0, 1 } do
		make("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0.09), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 2, Parent = gui })
	end

	local page = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4, Parent = gui })
	local function words(y: number, height: number, font: Enum.Font, outline: number): Words
		local label = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.fromScale(0.94, height), Font = font, TextColor3 = WHITE, Text = "", ZIndex = 4, Parent = page })
		make("UIStroke", { Thickness = outline, Color = rgb(24, 12, 10), Parent = label })
		return { label = label, scale = make("UIScale", { Parent = label }), shine = make("UIGradient", { Parent = label }) }
	end
	local title = words(0.18, 0.15, Enum.Font.LuckiestGuy, 6)
	local name = words(0.285, 0.05, Enum.Font.FredokaOne, 3)
	local number = words(0.725, 0.19, Enum.Font.LuckiestGuy, 7)
	local payoff = words(0.855, 0.058, Enum.Font.FredokaOne, 4)
	local line = words(0.955, 0.045, Enum.Font.FredokaOne, 0)
	payoff.label.TextColor3, line.label.TextColor3 = Ui.YELLOW, Ui.CREAM

	local skip = Ui.button({ Name = "Skip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 60), Size = UDim2.fromOffset(96, 44), BackgroundColor3 = Ui.GREY, Text = "SKIP", ZIndex = 25, Parent = gui }, onSkip)
	skip.Selectable = false
	local cover = make("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = 10, Parent = gui })
	local whisper = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.06), TextColor3 = Ui.CREAM, Text = "", ZIndex = 12, Parent = gui })
	local coins: { Coin } = {}

	local function pop(target: Words, size: number, seconds: number)
		target.scale.Scale = size
		TweenService:Create(target.scale, TweenInfo.new(seconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	-- Ghosts of the words, flying out of the screen
	local function echo(target: Words, count: number)
		for i = 1, if calm then 0 else count do
			local ghost = target.label:Clone()
			ghost.ZIndex = 3
			ghost.TextTransparency = 0.45
			local stroke, scale = ghost:FindFirstChildOfClass("UIStroke"), ghost:FindFirstChildOfClass("UIScale")
			if stroke then
				stroke:Destroy()
			end
			if scale then
				scale.Scale = 1
				TweenService:Create(scale, TweenInfo.new(0.4 + i * 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.2 + i * 0.28 }):Play()
			end
			ghost.Parent = page
			local fade = TweenService:Create(ghost, TweenInfo.new(0.4 + i * 0.12), { TextTransparency = 1 })
			fade.Completed:Once(function()
				ghost:Destroy()
			end)
			fade:Play()
		end
	end

	local screen = {}
	local realNumber, realTitle = "", ""
	screen.tearing = false -- the picture comes apart, and the words with it
	screen.hearts = false
	screen.quiet = false -- nothing races, nothing glows

	function screen.big(value: string)
		realNumber = value
		number.label.Text = value
	end

	function screen.cover(color: Color3, transparency: number)
		cover.BackgroundColor3 = color
		cover.BackgroundTransparency = transparency
	end

	-- One line in the middle of a dark screen, with everything else out of the way
	function screen.whisper(words_: string?)
		whisper.Text = words_ or ""
		page.Visible = words_ == nil
	end

	function screen.paint(color: Color3, rainbow: boolean?)
		local shine = if rainbow
			then RAINBOW
			else ColorSequence.new({ ColorSequenceKeypoint.new(0, color), ColorSequenceKeypoint.new(0.4, color), ColorSequenceKeypoint.new(0.5, color:Lerp(WHITE, 0.85)), ColorSequenceKeypoint.new(0.6, color), ColorSequenceKeypoint.new(1, color) })
		number.shine.Color, title.shine.Color = shine, shine
		for _, edge in edges do
			edge.BackgroundColor3 = color
		end
		pop(number, 1.3, 0.3)
	end

	function screen.title(words_: string)
		realTitle = words_
		title.label.Text = words_
		pop(title, 1.4, 0.3)
		echo(number, 1)
	end

	function screen.reveal(show: Reveal)
		if show.big then
			screen.big(show.big)
		end
		if not show.gentle then
			cover.BackgroundColor3 = WHITE
			cover.BackgroundTransparency = if calm then 0.7 else 0.05
			TweenService:Create(cover, TweenInfo.new(0.55), { BackgroundTransparency = 1 }):Play()
			echo(title, 3)
			echo(number, 3)
		end
		pop(title, if show.gentle then 0.6 else 2.4, 0.4)
		pop(number, if show.gentle then 0.6 else 1.6, 0.4)
		name.label.Text = show.name
		pop(name, 0.3, 0.5)
		payoff.label.Text = show.payoff
		pop(payoff, 0.3, 0.6)
		line.label.Text = show.line
		-- It rains money
		for i = 1, show.coins do
			local size = math.random(5, 11) / 100
			local image = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, -1), Size = UDim2.fromScale(size, size), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 1, Parent = gui })
			Images.apply(image, "icon_tips")
			coins[i] = { image = image, x = math.random(), delay = math.random() * 1.6, speed = 0.5 + math.random() * 0.6, spin = math.random(-260, 260) }
		end
	end

	-- Error windows piling up: `t` is seconds since the first one, nil clears them away.
	local windows: { Frame } = {}
	function screen.errors(t: number?)
		if not t then
			for _, window in windows do
				window:Destroy()
			end
			table.clear(windows)
			return
		end
		while #windows < #ERRORS and t >= (#windows / #ERRORS) ^ 0.7 * ERRORS_BY do
			local i = #windows + 1
			local error_ = ERRORS[i]
			local window = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.2 + (i * 0.37) % 0.6, 0.22 + (i * 0.29) % 0.52), Size = UDim2.fromScale(0.3, 0.2), BackgroundColor3 = rgb(236, 233, 220), ZIndex = 13 + i, Parent = gui }, { Ui.border(2, rgb(20, 60, 160)) })
			local top = make("Frame", { Size = UDim2.fromScale(1, 0.24), BackgroundColor3 = rgb(24, 92, 214), BorderSizePixel = 0, ZIndex = 13 + i, Parent = window })
			Ui.left({ Position = UDim2.fromScale(0.03, 0.12), Size = UDim2.fromScale(0.8, 0.76), TextColor3 = WHITE, Text = error_[1], ZIndex = 13 + i, Parent = top })
			text({ Position = UDim2.fromScale(0.89, 0.12), Size = UDim2.fromScale(0.09, 0.76), BackgroundColor3 = rgb(214, 60, 44), TextColor3 = WHITE, Text = "X", ZIndex = 13 + i, Parent = top }).BackgroundTransparency = 0
			text({ Position = UDim2.fromScale(0.05, 0.32), Size = UDim2.fromScale(0.9, 0.3), TextColor3 = rgb(30, 30, 34), Text = error_[2], ZIndex = 13 + i, Parent = window })
			text({ Position = UDim2.fromScale(0.38, 0.7), Size = UDim2.fromScale(0.24, 0.2), TextColor3 = rgb(30, 30, 34), Text = if i % 3 == 0 then "Oh no" else "OK", BackgroundColor3 = rgb(210, 206, 192), ZIndex = 13 + i, Parent = window }).BackgroundTransparency = 0
			windows[i] = window
		end
	end

	-- The blue screen. `done` is 0 to 1; nil takes it away.
	local crash: Frame? = nil
	local percent: TextLabel? = nil
	function screen.crash(done: number?)
		if not done then
			if crash then
				crash:Destroy()
				crash = nil
			end
			return
		end
		if not crash then
			local blue = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 104, 190), BorderSizePixel = 0, ZIndex = 24, Parent = gui })
			local function say(y: number, height: number, words_: string): TextLabel
				return Ui.left({ Position = UDim2.fromScale(0.14, y), Size = UDim2.fromScale(0.72, height), TextColor3 = WHITE, Text = words_, ZIndex = 24, Parent = blue })
			end
			say(0.12, 0.2, ":(")
			say(0.38, 0.055, "Your dinner ran into a problem and needs to be reheated.")
			say(0.45, 0.055, "We're just collecting some crumbs, and then we'll serve it for you.")
			percent = say(0.57, 0.065, "")
			say(0.74, 0.035, "Stop code: CHEESE_NOT_HANDLED")
			crash = blue
		end
		if percent then
			percent.Text = string.format("%d%% complete", math.floor(done * 100))
		end
	end

	-- `power` is how much energy there is, about the number of zeros so far. `since` is seconds after the reveal,
	-- below 0 before it. `left` is seconds to the end: the last stretch holds still, so there is time to read.
	local nextLines, nextTears = 0, 0
	local hearts: { { label: TextLabel, x: number, delay: number } } = {}
	function screen.update(now: number, power: number, since: number, left: number)
		local still = since >= 0 and left < Config.RESULT_HOLD + 0.4
		local sweep = Vector2.new((now * 1.1) % 2 - 1, 0)
		number.shine.Offset, title.shine.Offset = sweep, sweep
		local pulse = if since >= 0 then 0.62 + math.sin(now * 5) * 0.12 else math.max(0.4, 1 - power * 0.06)
		for _, edge in edges do
			edge.BackgroundTransparency = if screen.quiet then 1 else pulse
		end

		local racing = not calm and not screen.quiet and (if since >= 0 then since < 0.7 else power > 1.6)
		if now >= nextLines or not racing then
			nextLines = now + LINES_EVERY
			for i, streak in lines do
				streak.Visible = racing
				if racing then
					local angle = (i + math.random()) / LINES * 2 * math.pi
					local reach = 0.62 + math.random() * 0.25
					streak.Position = UDim2.fromScale(0.5 + math.cos(angle) * reach * 0.62, 0.5 + math.sin(angle) * reach * 0.8)
					streak.Size = UDim2.new(0.1 + math.random() * 0.16, 0, 0, math.random(2, 5))
					streak.Rotation = math.deg(math.atan2(math.sin(angle) * 0.8 * 9, math.cos(angle) * 0.62 * 16))
				end
			end
		end

		local tearing = screen.tearing and not calm and not still
		if now >= nextTears or not tearing then
			nextTears = now + TEARS_EVERY
			for _, tear in tears do
				tear.Visible = tearing and math.random() < 0.5
				tear.Position = UDim2.fromScale(math.random() * 0.8 - 0.1, math.random())
				tear.Size = UDim2.new(0.15 + math.random() * 0.4, 0, 0, math.random(3, 16))
				tear.BackgroundTransparency = 0.35 + math.random() * 0.4
			end
			local function mangle(words_: string): string
				return (words_:gsub("%w", function(letter)
					local at = math.random(#SCRAMBLE)
					return if math.random() < 0.3 then SCRAMBLE:sub(at, at) else letter
				end))
			end
			local garbled = tearing and math.random() < (if since >= 0 and since > 0.8 then 0.2 else 0.7)
			number.label.Text = if garbled then mangle(realNumber) else realNumber
			title.label.Text = if garbled then mangle(realTitle) else realTitle
		end

		for _, coin in coins do
			local fallen = (since - coin.delay) * coin.speed
			coin.image.Position = UDim2.fromScale(coin.x, -0.1 + fallen + fallen * fallen * 0.25)
			coin.image.Rotation = now * coin.spin
		end

		if screen.hearts then
			if #hearts == 0 then
				for i = 1, 18 do
					hearts[i] = { label = text({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.05, 0.05 + math.random() * 0.05), Text = "❤️", TextColor3 = WHITE, ZIndex = 3, Parent = gui }), x = math.random(), delay = math.random() * 5 }
				end
			end
			for i, heart in hearts do
				local age = (since - heart.delay) / 4
				heart.label.Visible = age > 0
				if age > 0 then
					heart.label.Position = UDim2.fromScale(heart.x + math.sin(now * 1.4 + i) * 0.02, 1.05 - (age % 1) * 1.1)
					heart.label.TextTransparency = 0.2 + (age % 1) * 0.7
				end
			end
		end
	end

	function screen.destroy()
		gui:Destroy()
	end

	return screen
end

return SceneScreen
