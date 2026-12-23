--!strict
-- The flat half of a cutscene: letterbox, the climbing number, and everything that shines on top of the stage.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local Images = require(script.Parent.Images)
local Ui = require(script.Parent.Ui)

local make, text = Ui.make, Ui.text
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local LINES, LINES_EVERY = 34, 0.07
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 120, 120)),
	ColorSequenceKeypoint.new(0.2, rgb(255, 214, 110)),
	ColorSequenceKeypoint.new(0.4, rgb(140, 240, 150)),
	ColorSequenceKeypoint.new(0.6, rgb(130, 214, 255)),
	ColorSequenceKeypoint.new(0.8, rgb(214, 160, 255)),
	ColorSequenceKeypoint.new(1, rgb(255, 120, 120)),
})

type Words = { label: TextLabel, scale: UIScale, shine: UIGradient }
type Coin = { image: ImageLabel, x: number, delay: number, speed: number, spin: number }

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
	-- Speed lines, pointing at the middle
	local lines: { Frame } = {}
	for i = 1, LINES do
		lines[i] = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, BorderSizePixel = 0, Visible = false, Parent = gui })
	end
	for _, y in { 0, 1 } do
		make("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0.09), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, ZIndex = 2, Parent = gui })
	end

	local function words(y: number, height: number, font: Enum.Font, outline: number): Words
		local label = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.fromScale(0.94, height), Font = font, TextColor3 = WHITE, Text = "", ZIndex = 4, Parent = gui })
		make("UIStroke", { Thickness = outline, Color = rgb(24, 12, 10), Parent = label })
		return { label = label, scale = make("UIScale", { Parent = label }), shine = make("UIGradient", { Parent = label }) }
	end
	local title = words(0.18, 0.15, Enum.Font.LuckiestGuy, 6)
	local dinner = words(0.285, 0.05, Enum.Font.FredokaOne, 3)
	local number = words(0.725, 0.19, Enum.Font.LuckiestGuy, 7)
	local payoff = words(0.855, 0.058, Enum.Font.FredokaOne, 4)
	local line = words(0.955, 0.045, Enum.Font.FredokaOne, 0)
	payoff.label.TextColor3, line.label.TextColor3 = Ui.YELLOW, Ui.CREAM

	local skip = Ui.button({ Name = "Skip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 60), Size = UDim2.fromOffset(96, 44), BackgroundColor3 = Ui.GREY, Text = "SKIP", ZIndex = 5, Parent = gui }, onSkip)
	skip.Selectable = false
	local cover = make("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = 10, Parent = gui })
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
			ghost.Parent = gui
			local fade = TweenService:Create(ghost, TweenInfo.new(0.4 + i * 0.12), { TextTransparency = 1 })
			fade.Completed:Once(function()
				ghost:Destroy()
			end)
			fade:Play()
		end
	end

	local screen = {}

	function screen.number(value: number)
		number.label.Text = "1 in " .. Format.commas(value)
	end

	function screen.cover(color: Color3, transparency: number)
		cover.BackgroundColor3 = color
		cover.BackgroundTransparency = transparency
	end

	function screen.tier(tier: number)
		local color = Config.Rolls[tier].color
		local shine = if tier == #Config.Rolls
			then RAINBOW
			else ColorSequence.new({ ColorSequenceKeypoint.new(0, color), ColorSequenceKeypoint.new(0.4, color), ColorSequenceKeypoint.new(0.5, color:Lerp(WHITE, 0.85)), ColorSequenceKeypoint.new(0.6, color), ColorSequenceKeypoint.new(1, color) })
		number.shine.Color, title.shine.Color = shine, shine
		for _, edge in edges do
			edge.BackgroundColor3 = color
		end
		pop(number, 1.3, 0.3)
		if tier >= Config.SCENE_TIER then
			title.label.Text = Config.Rolls[tier].name:upper()
			pop(title, 1.4, 0.3)
			echo(number, 1)
		end
	end

	function screen.reveal(rolled: Config.Rolled, name: string)
		local roll = Config.Rolls[rolled.tier]
		cover.BackgroundColor3 = WHITE
		cover.BackgroundTransparency = if calm then 0.7 else 0.05
		TweenService:Create(cover, TweenInfo.new(0.55), { BackgroundTransparency = 1 }):Play()
		pop(title, 2.4, 0.4)
		pop(number, 1.6, 0.4)
		echo(title, 3)
		echo(number, 3)
		dinner.label.Text = name
		pop(dinner, 0.3, 0.5)
		payoff.label.Text = string.format("%s TIPS FOR THIS WHOLE RUSH%s", Format.times(roll.mult), if rolled.record then "   |   YOUR BEST ROLL EVER" else "")
		pop(payoff, 0.3, 0.6)
		line.label.Text = roll.line
		-- It rains money
		for i = 1, if rolled.tier > Config.SCENE_TIER then 8 + (rolled.tier - Config.SCENE_TIER) * 8 else 0 do
			local size = math.random(5, 11) / 100
			local image = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, -1), Size = UDim2.fromScale(size, size), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 1, Parent = gui })
			Images.apply(image, "icon_tips")
			coins[i] = { image = image, x = math.random(), delay = math.random() * 1.6, speed = 0.5 + math.random() * 0.6, spin = math.random(-260, 260) }
		end
	end

	-- `power` is how many zeros the number has so far; `since` is seconds after the reveal, below 0 before it.
	local nextLines = 0
	function screen.update(now: number, power: number, since: number)
		local sweep = Vector2.new((now * 1.1) % 2 - 1, 0)
		number.shine.Offset, title.shine.Offset = sweep, sweep
		local pulse = if since >= 0 then 0.62 + math.sin(now * 5) * 0.12 else 1 - power * 0.06
		for _, edge in edges do
			edge.BackgroundTransparency = pulse
		end

		local racing = not calm and (if since >= 0 then since < 0.7 else power > 1.6)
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

		for _, coin in coins do
			local fallen = (since - coin.delay) * coin.speed
			coin.image.Position = UDim2.fromScale(coin.x, -0.1 + fallen + fallen * fallen * 0.25)
			coin.image.Rotation = now * coin.spin
		end
	end

	function screen.destroy()
		gui:Destroy()
	end

	return screen
end

return SceneScreen
