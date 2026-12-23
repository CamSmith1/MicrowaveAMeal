--!strict
-- The always-on screen: Heat bar, luck, money, run counter, Overload checklist and messages.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local Foods = require(Shared.Models.Foods)
local Images = require(script.Parent.Images)
local Progress = require(script.Parent.Progress)
local Rarity = require(script.Parent.Rarity)
local Ui = require(script.Parent.Ui)

local make, text, icon = Ui.make, Ui.text, Ui.icon
local player = Players.LocalPlayer
local Hud = {}

local WAITING_LINES = {
	"Hmmmmmmmmmmmmm.",
	"It goes round. It goes round again.",
	"Do not open the door early.",
	"You could be doing anything. You chose this.",
	"The middle is still frozen. It is always frozen.",
	"Stare harder. It helps.",
	"Smells like progress.",
	"This is the game. You are winning.",
	"The longer it cooks, the luckier it gets.",
	"One dinner, one chance. No pressure.",
}

local gui = make("ScreenGui", {
	Name = "MicrowaveHud",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
Hud.gui = gui
local scale = make("UIScale", { Parent = gui })
-- Each entry moves one piece of the left column between the full and the phone layout.
local movers: { (compact: boolean) -> () } = {}

-- Top: hint and run counter --------------------------------------------------------
local hintPill = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(620, 38), BackgroundColor3 = Color3.fromRGB(44, 24, 20), BackgroundTransparency = 0.25, Parent = gui }, { Ui.round(19) })
local hint = text({ Position = UDim2.fromOffset(18, 7), Size = UDim2.new(1, -36, 1, -14), TextColor3 = Ui.WHITE, Text = "", Parent = hintPill })

local runPill = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 52), Size = UDim2.fromOffset(480, 52), BackgroundColor3 = Ui.RED, Visible = false, Parent = gui }, { Ui.round(26), Ui.border(4) })
icon("icon_rush", { Size = UDim2.fromOffset(62, 62), Position = UDim2.fromOffset(-12, -7), Parent = runPill })
local runText = text({ Size = UDim2.new(1, -78, 1, -18), Position = UDim2.fromOffset(58, 9), TextColor3 = Ui.WHITE, Text = "", Parent = runPill })

-- Left: currencies and menu buttons ----------------------------------------------------
local function pill(iconName: string, y: number, row: number): TextLabel
	local frame = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 28, 0.5, y), Size = UDim2.fromOffset(180, 48), BackgroundColor3 = Ui.CREAM, Parent = gui }, { Ui.round(24), Ui.border(4) })
	icon(iconName, { Size = UDim2.fromOffset(62, 62), Position = UDim2.fromOffset(-14, -9), Parent = frame })
	table.insert(movers, function(compact)
		frame.Position = if compact then UDim2.fromOffset(28, 34 + row * 56) else UDim2.new(0, 28, 0.5, y)
	end)
	return Ui.left({ Size = UDim2.new(1, -66, 1, -14), Position = UDim2.fromOffset(54, 7), Text = "0", Parent = frame })
end
local tipsText = pill("icon_tips", -208, 0)
local forksText = pill("icon_fork", -151, 1)

-- On a phone a menu button is only its icon, in rows of three above the thumbstick.
local slots = 0
local function compactButton(button: TextButton, label: TextLabel, picture: ImageLabel)
	local slot = slots
	slots += 1
	local position, size, picturePosition = button.Position, button.Size, picture.Position
	table.insert(movers, function(compact)
		label.Visible = not compact
		button.Size = if compact then UDim2.fromOffset(64, 56) else size
		button.Position = if compact then UDim2.fromOffset(20 + slot % 3 * 72, 150 + slot // 3 * 64) else position
		picture.Position = if compact then UDim2.new(0.5, -picture.Size.X.Offset / 2, 0.5, -picture.Size.Y.Offset / 2) else picturePosition
	end)
end

local dots: { [string]: Frame } = {}
local function menuButton(name: string, label: string, iconName: string, y: number, color: Color3)
	local button = Ui.button({ Name = name, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 28, 0.5, y), Size = UDim2.fromOffset(180, 50), BackgroundColor3 = color, Text = "", Parent = gui }, function()
		Hud.openPanel(name)
	end)
	local picture = icon(iconName, { Size = UDim2.fromOffset(58, 58), Position = UDim2.fromOffset(-10, -5), Parent = button })
	local words = text({ Size = UDim2.new(1, -62, 1, -20), Position = UDim2.fromOffset(52, 10), TextColor3 = Ui.WHITE, Text = label, Parent = button })
	compactButton(button, words, picture)
	dots[name] = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Ui.RED, Visible = false, Parent = button }, { Ui.round(9), Ui.border(3) })
end
Hud.openPanel = function(_name: string) end
menuButton("Upgrades", "UPGRADES", "icon_upgrades", -90, Ui.ORANGE)
menuButton("Luck", "LUCK", "icon_level", -32, Color3.fromRGB(226, 84, 138))
menuButton("Buddies", "BUDDIES", "buddy_3", 26, Ui.PURPLE)
menuButton("Perks", "FORK PERKS", "icon_fork", 84, Color3.fromRGB(222, 158, 30))
menuButton("Daily", "DAILY", "mystery_meal", 142, Ui.GREEN)

-- Music switch
Hud.toggleMusic = function() end
local music = Ui.button({ Name = "Music", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 28, 0.5, 197), Size = UDim2.fromOffset(180, 44), BackgroundColor3 = Color3.fromRGB(58, 150, 146), Text = "", Parent = gui }, function()
	Hud.toggleMusic()
end)
local musicIcon = icon("icon_music", { Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(-8, -5), Parent = music })
local musicText = text({ Size = UDim2.new(1, -62, 1, -18), Position = UDim2.fromOffset(52, 9), TextColor3 = Ui.WHITE, Text = "", Parent = music })
compactButton(music, musicText, musicIcon)

function Hud.layout(size: Vector2, touch: boolean)
	scale.Scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.5, 1.4)
	for _, move in movers do
		move(touch and size.Y < 600)
	end
end
local function relayout()
	Hud.layout(workspace.CurrentCamera.ViewportSize, UserInputService.TouchEnabled)
end
relayout()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(relayout)

function Hud.setMusic(on: boolean)
	musicText.Text = if on then "MUSIC ON" else "MUSIC OFF"
	music.BackgroundColor3 = if on then Color3.fromRGB(58, 150, 146) else Ui.GREY
end

function Hud.setDot(name: string, visible: boolean)
	dots[name].Visible = visible
end

-- Right: what the next Overload needs ----------------------------------------------------------
local overload = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 0), Size = UDim2.fromOffset(236, 138), BackgroundColor3 = Ui.CREAM, Parent = gui }, { Ui.round(20), Ui.border(4) })
icon("icon_overload", { Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(-20, -22), Parent = overload })
local overloadTitle = text({ Position = UDim2.fromOffset(46, 10), Size = UDim2.new(1, -58, 0, 26), Text = "", Parent = overload })
local levelNeed = Ui.left({ Position = UDim2.fromOffset(18, 44), Size = UDim2.new(1, -32, 0, 22), Text = "", Parent = overload })
local mealNeed = Ui.left({ Position = UDim2.fromOffset(18, 70), Size = UDim2.new(1, -32, 0, 22), Text = "", Parent = overload })
local overloadNote = Ui.left({ Position = UDim2.fromOffset(18, 100), Size = UDim2.new(1, -32, 0, 20), TextColor3 = Ui.SOFT, Text = "", Parent = overload })

-- Above it: the next Power Surge, or how long this one lasts
local surge = make("Frame", { Name = "Surge", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, -116), Size = UDim2.fromOffset(236, 46), BackgroundColor3 = Ui.CREAM, Parent = gui }, { Ui.round(23), Ui.border(4) })
icon("icon_heat", { Size = UDim2.fromOffset(54, 54), Position = UDim2.fromOffset(-14, -6), Parent = surge })
local surgeText = text({ Position = UDim2.fromOffset(44, 10), Size = UDim2.new(1, -58, 1, -20), Text = "", Parent = surge })

-- Bottom: Heat bar --------------------------------------------------------------------------------
local panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(620, 104), BackgroundColor3 = Ui.CREAM, Parent = gui }, { Ui.round(22), Ui.border(4) })
local foodIcon = icon("food_1", { Size = UDim2.fromOffset(120, 120), Position = UDim2.fromOffset(-22, -20), Parent = panel })
local levelText = Ui.left({ Position = UDim2.fromOffset(106, 8), Size = UDim2.fromOffset(310, 24), Text = "", Parent = panel })
local flavourText = text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -46, 0, 8), Size = UDim2.fromOffset(150, 24), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Ui.RED, Text = "", Parent = panel })
icon("icon_flavour", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 2), Size = UDim2.fromOffset(34, 34), Parent = panel })
local bar = make("Frame", { Position = UDim2.fromOffset(106, 38), Size = UDim2.fromOffset(498, 32), BackgroundColor3 = Color3.fromRGB(110, 74, 56), ClipsDescendants = true, Parent = panel }, { Ui.round(16) })
local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.WHITE, Parent = bar }, { Ui.round(16), make("UIGradient", { Color = ColorSequence.new(Ui.YELLOW, Ui.RED) }) })
local barText = text({ Size = UDim2.new(1, 0, 1, -8), Position = UDim2.fromOffset(0, 4), TextColor3 = Ui.WHITE, ZIndex = 3, Text = "", Parent = bar })
icon("icon_heat", { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(92, 30), ZIndex = 4, Parent = panel })
local rateText = text({ Position = UDim2.fromOffset(106, 76), Size = UDim2.fromOffset(498, 20), TextColor3 = Ui.SOFT, Text = "", Parent = panel })

-- On its corner: how lucky the dinner is by now
local luck = make("Frame", { Name = "Luck", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 0, 10), Size = UDim2.fromOffset(140, 40), BackgroundColor3 = Ui.GREY, Parent = panel }, { Ui.round(20), Ui.border(4) })
local luckText = text({ Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 1, -16), TextColor3 = Ui.WHITE, Text = "", Parent = luck })
local luckScale = make("UIScale", { Parent = luck })
local shownLuck = 0

local function showLuck(value: number, beginner: boolean)
	luckText.Text = (if beginner then "BEGINNER'S LUCK " else "LUCK ") .. Format.times(value)
	luck.Size = UDim2.fromOffset(if beginner then 240 else 140, 40)
	luck.BackgroundColor3 = if value >= 10 then Ui.ORANGE elseif value >= 2 then Ui.GREEN else Ui.GREY
	if math.floor(value) > shownLuck then
		luckScale.Scale = 1.25
		TweenService:Create(luckScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	shownLuck = math.floor(value)
end

-- What to do next with a dinner that is done, or gone. The name is the request it sends.
Hud.act = function(_action: string) end
local nextAction = ""
local actionButton = Ui.button({ Name = "Action", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -154), Size = UDim2.fromOffset(300, 60), BackgroundColor3 = Ui.GREEN, TextSize = 30, Text = "", Visible = false, Parent = gui }, function()
	Hud.act(nextAction)
end)

-- Messages ---------------------------------------------------------------------------------------------
-- An open menu fills the middle of the screen, so messages move below it.
Hud.menuOpen = false
local toastSerial = 0
local toast = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.33), Size = UDim2.fromOffset(700, 50), TextColor3 = Ui.YELLOW, Text = "", Visible = false, ZIndex = 40, Parent = gui })
make("UIStroke", { Thickness = 4, Color = Ui.BROWN, Parent = toast })
local toastScale = make("UIScale", { Parent = toast })
local toastStar = icon("icon_level", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(80, 80), Visible = false, ZIndex = 40, Parent = toast })

function Hud.toast(message: string, color: Color3?, seconds: number?, star: boolean?)
	toastSerial += 1
	local serial = toastSerial
	toast.Text = message
	toast.TextColor3 = color or Ui.YELLOW
	toast.Visible = true
	toast.Position = if Hud.menuOpen then UDim2.new(0.5, 0, 1, -150) else UDim2.fromScale(0.5, 0.33)
	toastStar.Visible = (star or false) and not Hud.menuOpen
	toastScale.Scale = 0.4
	TweenService:Create(toastScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(seconds or 1.8, function()
		if serial == toastSerial then
			toast.Visible = false
		end
	end)
end

function Hud.flash()
	local flash = make("Frame", { Size = UDim2.fromScale(3, 3), Position = UDim2.fromScale(-1, -1), BackgroundColor3 = Color3.fromRGB(255, 240, 200), ZIndex = 50, Parent = gui })
	local tween = TweenService:Create(flash, TweenInfo.new(0.9), { BackgroundTransparency = 1 })
	tween.Completed:Once(function()
		flash:Destroy()
	end)
	tween:Play()
end

function Hud.intro()
	local logo = icon("logo", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(560, 380), ZIndex = 60, Parent = gui })
	local logoScale = make("UIScale", { Scale = 0.2, Parent = logo })
	TweenService:Create(logoScale, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(3, function()
		local out = TweenService:Create(logoScale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
		out.Completed:Once(function()
			logo:Destroy()
		end)
		out:Play()
	end)
end

local served = 0
local dinner = "" -- the full name of the one being served
function Hud.startRun(rolled: Config.Rolled)
	served = 0
	dinner = Rarity.name(rolled.tier, Progress.dishName(player, rolled))
	runText.Text = "Order up!"
end
function Hud.showRun(result: Config.Served)
	served = result.n
	runText.Text = if result.over
		then string.format("All gone! %d served, +%s Tips", result.n, Format.number(result.total))
		else string.format("Served %d  |  +%s Tips  |  %.1fx speed", result.n, Format.number(result.total), Config.rushSpeed(result.n + 1))
end

-- Refresh ---------------------------------------------------------------------------------------------------
local function get(name: string): any
	return player:GetAttribute(name)
end

local shownPicture = "food_1"
function Hud.update()
	local level = get("Level")
	if not level then
		hint.Text = "Plugging in the microwaves..."
		return
	end
	local rebirths, tips, rate = get("Rebirths"), get("Tips"), get("HeatRate")
	local cap = Config.levelCap(rebirths)
	local atCap = level >= cap
	local waiting, serving, over, hasMeal = get("Waiting"), get("Serving"), get("RunOver"), get("HasMeal")
	local cost = Config.mysteryCost(rebirths)

	if get("Overloading") then
		hint.Text = "FULL POWER. Stand back. Or don't."
	elseif serving then
		hint.Text = "Green bubbles can be pleased. This dinner stays this rare until it is gone."
	elseif over then
		hint.Text = "That dinner is gone. The next one starts from scratch."
	elseif atCap then
		hint.Text = if hasMeal
			then "Don't serve this one! Take it to the purple Overload chamber."
			elseif tips >= cost then "Buy the Mystery Meal in the Overload chamber, and overload this dinner."
			else "Dinner's ready! Serve it at the Dinner Rush."
	elseif rebirths == 0 and level >= Config.FIRST_SERVE_LEVEL and not get("RushDone") then
		hint.Text = "That's edible! Take it to the Dinner Rush counter."
	elseif waiting then
		hint.Text = WAITING_LINES[math.floor(workspace:GetServerTimeNow() / 7) % #WAITING_LINES + 1]
	else
		hint.Text = if get("Kitchen") then "Walk up to your microwave and cook a dinner." else "Every kitchen is taken. You're next in line."
	end

	local now = workspace:GetServerTimeNow()
	local surgeEnds = workspace:GetAttribute("SurgeEndsAt") :: number? or 0
	if surgeEnds > now then
		surge.BackgroundColor3 = Ui.YELLOW
		surgeText.Text = string.format("SURGE x%.1f  %s", workspace:GetAttribute("SurgeMult") :: number, Format.clock(surgeEnds - now))
	else
		surge.BackgroundColor3 = Ui.CREAM
		surgeText.Text = "Power Surge " .. Format.clock((workspace:GetAttribute("NextSurgeAt") :: number? or now) - now)
	end

	if not serving and not over then
		runText.Text = ""
		dinner = ""
		served = 0
	end
	runPill.Visible = (serving or over) and runText.Text ~= ""
	nextAction = if over then "Cook" elseif waiting and atCap then "Serve" else ""
	actionButton.Visible = nextAction ~= "" and not Hud.menuOpen
	actionButton.Text = if over then "COOK ANOTHER" elseif hasMeal then "OVERLOAD IT" else "SERVE IT"
	showLuck(get("Luck"), get("Beginner"))
	tipsText.Text = Format.number(tips)
	forksText.Text = Format.number(get("Forks"))

	local dish, secret = get("Dish"), get("Secret")
	local foodIndex = Progress.foodIndex(dish / cap)
	local picture = if secret > 0 then "mystery_meal" else "food_" .. foodIndex
	if picture ~= shownPicture then
		shownPicture = picture
		Images.apply(foodIcon, picture)
	end
	levelText.Text = string.format("Lv %d/%d  %s", dish, cap, if serving and dinner ~= "" then dinner elseif secret > 0 then Config.Secrets[secret] else Foods.Foods[foodIndex].Name)
	flavourText.Text = "Flavour " .. Format.number(get("Flavour"))
	if serving then
		-- The bar empties as the customers eat it.
		local portions = math.max(1, Config.customers(get("Flavour")))
		fill.Size = UDim2.fromScale(math.clamp(1 - served / portions, 0, 1), 1)
		barText.Text = string.format("%d of %d portions left", math.max(0, portions - served), portions)
	elseif atCap then
		fill.Size = UDim2.fromScale(1, 1)
		barText.Text = "DONE"
	else
		local need = Config.heatForLevel(rebirths, level)
		fill.Size = UDim2.fromScale(math.clamp(get("Heat") / need, 0, 1), 1)
		barText.Text = string.format("%s / %s Heat  (%s)", Format.number(get("Heat")), Format.number(need), Format.clock(Progress.secondsLeft(player)))
	end
	rateText.Text = string.format("%s  |  %s Heat/s  |  %s (x%.1f)", Config.Tiers[get("Room")].name, Format.number(rate), Config.rebirthText(rebirths), Config.rebirthBonus(rebirths))
	local friends = get("Friends") or 0
	if friends > 0 then
		rateText.Text ..= string.format("  |  %d %s +%d%%", friends, if friends == 1 then "friend" else "friends", math.round((Config.friendBoost(friends) - 1) * 100))
	end

	overloadTitle.Text = "OVERLOAD " .. (rebirths + 1)
	levelNeed.Text = (if atCap then "✔ " else "• ") .. string.format("Level %d/%d", level, cap)
	levelNeed.TextColor3 = if atCap then Ui.GREEN else Ui.BROWN
	mealNeed.Text = if hasMeal then "✔ Mystery Meal" else "• Meal: " .. Format.number(cost) .. " Tips"
	mealNeed.TextColor3 = if hasMeal then Ui.GREEN else Ui.BROWN
	local nextTier = Config.Tiers[Config.bestTier(rebirths) + 1]
	overloadNote.Text = if nextTier then string.format("%s at %s", nextTier.name, Config.rebirthText(nextTier.rebirths)) else "+10% Heat and Flavour"
end

return Hud
