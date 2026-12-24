--!strict
-- Pop-up menus: kitchen upgrades, luck, Food Buddies and Aromas, Golden Fork perks and the spin screen.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local Cutscene = require(script.Parent.Cutscene)
local Images = require(script.Parent.Images)
local Hud = require(script.Parent.Hud)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local make, text = Ui.make, Ui.text
local player = Players.LocalPlayer
local Panels = {}

local data: Config.Data? = nil
local canSpin = false
local bookTab: () -> ()
local send: (string, any?, any?, any?) -> () = function() end
local frames: { [string]: Frame } = {}
local open: string? = nil
local autoSpin = false
local refreshers: { [string]: () -> () } = {}

local GOLD_TINT, BURNT_TINT = Color3.fromRGB(255, 226, 120), Color3.fromRGB(120, 96, 88)

local function tips(): number
	return player:GetAttribute("Tips") :: number? or 0
end

local function show(name: string?)
	open = name
	autoSpin = false
	Hud.menuOpen = name ~= nil
	for id, frame in frames do
		frame.Visible = id == name
	end
	if name then
		refreshers[name]()
	end
end

function Panels.toggle(name: string)
	Sounds.play("beep")
	show(if open == name then nil else name)
end

function Panels.close()
	show(nil)
end

local function window(name: string, title: string, size: Vector2): Frame
	local frame = make("Frame", { Name = name .. "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = Ui.CREAM, Visible = false, Active = true, ZIndex = 10, Parent = Hud.gui }, { Ui.round(24), Ui.border(5) })
	Ui.left({ Name = "Title", Position = UDim2.fromOffset(24, 14), Size = UDim2.new(1, -100, 0, 36), Text = title, Parent = frame })
	Ui.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = Ui.RED, Text = "X", Parent = frame }, function()
		Panels.toggle(name)
	end)
	frames[name] = frame
	return frame
end

local function list(parent: Instance, position: UDim2, size: UDim2): ScrollingFrame
	return make("ScrollingFrame", { Position = position, Size = size, BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = Ui.SOFT, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = parent })
end

type Row = { title: TextLabel, buy: TextButton }
local function shopRow(parent: Instance, y: number, blurb: string, onBuy: () -> ()): Row
	local row = make("Frame", { Position = UDim2.fromOffset(4, y), Size = UDim2.new(1, -18, 0, 62), BackgroundColor3 = Ui.SAND, Parent = parent }, { Ui.round(14) })
	local title = Ui.left({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -190, 0, 25), Text = "", Parent = row })
	Ui.left({ Position = UDim2.fromOffset(16, 35), Size = UDim2.new(1, -190, 0, 19), TextColor3 = Ui.SOFT, Text = blurb, Parent = row })
	local buy = Ui.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(142, 44), BackgroundColor3 = Ui.GREEN, TextSize = 20, Text = "", Parent = row }, function()
		Sounds.play("beep")
		onBuy()
	end)
	return { title = title, buy = buy }
end

local function price(button: TextButton, label: string, affordable: boolean)
	button.Text = label
	button.BackgroundColor3 = if affordable then Ui.GREEN else Ui.GREY
end

-- One row per kitchen upgrade or Fork perk. Each returns the function that keeps it up to date.
local function upgradeRow(parent: Instance, y: number, upgrade: Config.Upgrade): (Config.Data) -> ()
	local row = shopRow(parent, y, upgrade.blurb, function()
		send("Upgrade", upgrade.id)
	end)
	return function(save)
		local owned = save.Upgrades[upgrade.id]
		row.title.Text = string.format("%s  %d/%d", upgrade.name, owned, upgrade.max)
		if owned >= upgrade.max then
			price(row.buy, "MAXED", false)
		else
			local cost = Config.upgradeCost(upgrade.id, owned, save.Rebirths)
			price(row.buy, Format.number(cost) .. " Tips", tips() >= cost)
		end
	end
end

local function perkRow(parent: Instance, y: number, perk: Config.Perk): (Config.Data) -> ()
	local row = shopRow(parent, y, perk.blurb, function()
		send("Perk", perk.id)
	end)
	return function(save)
		local owned = save.Perks[perk.id]
		local cost = perk.costs[owned + 1]
		row.title.Text = string.format("%s  %d/%d", perk.name, owned, #perk.costs)
		price(row.buy, if cost then cost .. (if cost == 1 then " Fork" else " Forks") else "MAXED", cost ~= nil and save.Forks >= cost)
	end
end

local function refreshRows(rows: { (Config.Data) -> () }): () -> ()
	return function()
		local save = data
		if save then
			for _, refresh in rows do
				refresh(save)
			end
		end
	end
end

-- Kitchen upgrades and passes ----------------------------------------------------------------
do
	local frame = window("Upgrades", "Kitchen upgrades", Vector2.new(560, 470))
	Ui.left({ Position = UDim2.fromOffset(24, 50), Size = UDim2.new(1, -48, 0, 20), TextColor3 = Ui.SOFT, Text = "Fast power for this run. Gone at the next Overload.", Parent = frame })
	local body = list(frame, UDim2.fromOffset(18, 80), UDim2.new(1, -30, 1, -94))
	local rows = {}
	for i, upgrade in Config.Upgrades do
		rows[i] = upgradeRow(body, (i - 1) * 70, upgrade)
	end
	for _, pass in Config.Passes do
		if pass.assetId ~= 0 then
			local row = shopRow(body, #rows * 70, pass.blurb, function()
				MarketplaceService:PromptGamePassPurchase(player, pass.assetId)
			end)
			row.title.Text = pass.name
			table.insert(rows, function(save)
				price(row.buy, if save.Passes[pass.id] then "OWNED" else "GET", not save.Passes[pass.id])
			end)
		end
	end
	refreshers.Upgrades = refreshRows(rows)
end

-- Golden Fork perks ---------------------------------------------------------------------------------
do
	local frame = window("Perks", "Golden Fork perks", Vector2.new(600, 470))
	Ui.left({ Position = UDim2.fromOffset(24, 50), Size = UDim2.new(1, -48, 0, 20), TextColor3 = Ui.SOFT, Text = "One Fork per Overload. Perks are kept forever.", Parent = frame })
	local body = list(frame, UDim2.fromOffset(18, 80), UDim2.new(1, -30, 1, -94))
	local rows = {}
	for i, perk in Config.Perks do
		rows[i] = perkRow(body, (i - 1) * 70, perk)
	end
	refreshers.Perks = refreshRows(rows)
end

-- Luck: everything that makes dinners rarer in one place, and what it does to the real odds -----------------
do
	local frame = window("Luck", "Luck", Vector2.new(640, 556))
	local summary = Ui.left({ Position = UDim2.fromOffset(24, 50), Size = UDim2.new(1, -48, 0, 20), TextColor3 = Ui.SOFT, Text = "", Parent = frame })
	local body = list(frame, UDim2.fromOffset(18, 80), UDim2.new(1, -30, 0, 286))
	local rows = {}
	for _, upgrade in Config.Upgrades do
		if upgrade.luck then
			table.insert(rows, upgradeRow(body, #rows * 70, upgrade))
		end
	end
	for _, perk in Config.Perks do
		if perk.luck then
			table.insert(rows, perkRow(body, #rows * 70, perk))
		end
	end
	Ui.left({ Position = UDim2.fromOffset(24, 376), Size = UDim2.new(1, -48, 0, 20), TextColor3 = Ui.SOFT, Text = "Your chances with a finished dinner", Parent = frame })
	local chances = {}
	for i = 1, #Config.Rolls - 2 do
		local roll = Config.Rolls[i + 2]
		local cell = make("Frame", { Position = UDim2.fromOffset(22 + (i - 1) % 5 * 120, 402 + (i - 1) // 5 * 70), Size = UDim2.fromOffset(114, 64), BackgroundColor3 = Color3.fromRGB(44, 24, 20), Parent = frame }, { Ui.round(12), Ui.border(3, roll.color) })
		text({ Position = UDim2.fromOffset(6, 5), Size = UDim2.new(1, -12, 0, 17), TextColor3 = roll.color, Text = roll.name, Parent = cell })
		chances[i] = text({ Position = UDim2.fromOffset(6, 22), Size = UDim2.new(1, -12, 0, 22), TextColor3 = Ui.WHITE, Text = "", Parent = cell })
		text({ Position = UDim2.fromOffset(6, 46), Size = UDim2.new(1, -12, 0, 13), TextColor3 = Ui.SAND, Text = string.format("1 in %s  |  %s", Format.number(roll.odds), Format.times(roll.mult)), Parent = cell })
	end
	local refresh = refreshRows(rows)
	refreshers.Luck = function()
		refresh()
		local save = data
		if save then
			local luck = Config.dinnerLuck(save, Config.levelCap(save.Rebirths))
			summary.Text = string.format("A dinner gets luckier as it cooks. Yours rolls with luck %s when it is done.", Format.times(luck))
			for i, chance in chances do
				chance.Text = Format.chance(math.min(1, luck / Config.Rolls[i + 2].odds))
			end
		end
	end
end

-- Inventory -----------------------------------------------------------------------------------------------
local function itemPicture(kind: string, key: string, props: { [string]: any }): ImageLabel
	local _, rarity, grade = Config.parseItem(key)
	local label = Ui.icon(if kind == "Buddy" then "buddy_" .. (rarity or 1) else "icon_aroma", props)
	if kind == "Aroma" and rarity then
		label.ImageColor3 = Config.Rarities[rarity].color:Lerp(Ui.WHITE, 0.25)
	elseif grade == 2 then
		label.ImageColor3 = GOLD_TINT
	elseif grade == 3 then
		label.ImageColor3 = BURNT_TINT
	end
	return label
end

do
	local frame = window("Buddies", "", Vector2.new(700, 480))
	local title = frame:FindFirstChild("Title") :: TextLabel
	local summary = Ui.left({ Position = UDim2.fromOffset(24, 50), Size = UDim2.new(1, -48, 0, 20), TextColor3 = Ui.SOFT, Text = "", Parent = frame })
	local kind = "Buddy"
	local tabs: { [string]: TextButton } = {}
	bookTab = function()
		kind = "Book"
	end
	for i, tab in { { "Buddy", "Buddies" }, { "Aroma", "Aromas" }, { "Book", "Book" } } do
		tabs[tab[1]] = Ui.button({ Position = UDim2.fromOffset(22 + (i - 1) * 121, 78), Size = UDim2.fromOffset(112, 38), TextSize = 20, Text = tab[2], Parent = frame }, function()
			kind = tab[1]
			refreshers.Buddies()
		end)
	end
	local equipBest = Ui.button({ Position = UDim2.fromOffset(390, 78), Size = UDim2.fromOffset(136, 38), BackgroundColor3 = Ui.GREEN, TextSize = 18, Text = "EQUIP BEST", Parent = frame }, function()
		Sounds.play("beep")
		send("EquipBest", kind)
	end)
	local mergeAll = Ui.button({ Position = UDim2.fromOffset(536, 78), Size = UDim2.fromOffset(136, 38), BackgroundColor3 = Ui.ORANGE, TextSize = 18, Text = "MERGE ALL", Parent = frame }, function()
		Sounds.play("ding")
		send("MergeAll")
	end)
	local body = list(frame, UDim2.fromOffset(20, 126), UDim2.new(1, -32, 1, -140))
	make("UIGridLayout", { CellSize = UDim2.fromOffset(154, 176), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
	local empty = text({ Position = UDim2.fromScale(0.15, 0.5), Size = UDim2.new(0.7, 0, 0, 30), TextColor3 = Ui.SOFT, Text = "", Parent = frame })

	local function card(key: string, count: number, equipped: number, total: number)
		local machine, rarity, grade = Config.parseItem(key)
		if not machine or not rarity or not grade then
			return
		end
		local value = Config.itemValue(kind, key)
		local mergeable = kind == "Buddy" and total >= Config.MERGE_COUNT and grade < #Config.Grades
		local cell = make("Frame", { BackgroundColor3 = Config.Rarities[rarity].color, LayoutOrder = -math.floor(value * 1000), Parent = body }, { Ui.round(14), Ui.border(if equipped > 0 then 5 else 2, if equipped > 0 then Ui.GREEN else Ui.BROWN) })
		itemPicture(kind, key, { Position = UDim2.fromOffset(38, 4), Size = UDim2.fromOffset(78, 72), Parent = cell })
		text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(34, 20), Text = "x" .. count, Parent = cell })
		text({ Position = UDim2.fromOffset(6, 76), Size = UDim2.new(1, -12, 0, 20), Text = Config.itemName(kind, key), Parent = cell })
		text({ Position = UDim2.fromOffset(6, 97), Size = UDim2.new(1, -12, 0, 17), Text = string.format("+%s Heat boost", tostring(math.round(value * 100) / 100)), Parent = cell })
		local width = if mergeable then 0.5 else 1
		Ui.button({ Position = UDim2.new(0, 8, 1, -50), Size = UDim2.new(width, -14, 0, 40), BackgroundColor3 = if equipped > 0 then Ui.RED else Ui.GREEN, TextSize = 16, Text = if equipped > 0 then "TAKE OFF" else "EQUIP", TextScaled = mergeable, Parent = cell }, function()
			Sounds.play("beep")
			if kind == "Aroma" then
				send("EquipAroma", key)
			else
				send(if equipped > 0 then "UnequipBuddy" else "EquipBuddy", key)
			end
		end)
		if mergeable then
			Ui.button({ Position = UDim2.new(0.5, 4, 1, -50), Size = UDim2.new(0.5, -12, 0, 40), BackgroundColor3 = Ui.ORANGE, TextSize = 16, Text = "MERGE 3", TextScaled = true, Parent = cell }, function()
				Sounds.play("ding")
				send("Merge", key)
			end)
		end
	end

	-- The book: every buddy at every grade, then the secret dinners. Blank until found.
	local function page(order: number, found: boolean, name: string, hint: string, color: Color3, picture: ImageLabel)
		local cell = make("Frame", { BackgroundColor3 = if found then color else Ui.SAND, LayoutOrder = order, Parent = body }, { Ui.round(14), Ui.border(2) })
		picture.Parent = cell
		if not found then
			picture.ImageColor3 = Color3.new()
			picture.ImageTransparency = 0.45
		end
		text({ Position = UDim2.fromOffset(6, 104), Size = UDim2.new(1, -12, 0, 24), Text = if found then name else "???", Parent = cell })
		text({ Position = UDim2.fromOffset(6, 134), Size = UDim2.new(1, -12, 0, 20), TextColor3 = Ui.SOFT, Text = if found then string.format("+%d%% Heat", Config.BOOK_BONUS * 100) else hint, Parent = cell })
	end
	local function drawBook(save: Config.Data)
		local props = function(): { [string]: any }
			return { Position = UDim2.fromOffset(32, 8), Size = UDim2.fromOffset(90, 90) }
		end
		for grade, info in Config.Grades do
			for rarity, details in Config.Rarities do
				local key = Config.itemKey(1, rarity, grade)
				page(grade * 10 + rarity, save.Found[rarity .. "-" .. grade] == true, Config.itemName("Buddy", key), if grade == 1 then details.name .. " spin" else "Merge three", details.color, itemPicture("Buddy", key, props()))
			end
		end
		for index, name in Config.Secrets do
			page(100 + index, save.Secrets[tostring(index)] == true, name, "Secret dinner", Ui.YELLOW, Ui.icon("mystery_meal", props()))
		end
	end

	refreshers.Buddies = function()
		local save = data
		if not save then
			return
		end
		for id, tab in tabs do
			tab.BackgroundColor3 = if id == kind then Ui.PURPLE else Ui.GREY
		end
		title.Text = if kind == "Buddy" then "Food Buddies" elseif kind == "Aroma" then "Aromas" else "Buddy book"
		equipBest.Visible = kind ~= "Book"
		mergeAll.Visible = kind == "Buddy"
		summary.Text = if kind == "Buddy"
			then string.format("Equipped %d/%d  |  Heat x%.2f  |  Three the same merge into a Golden, three Goldens into a Burnt", #save.Equipped, Config.buddySlots(save), Config.buddyBoost(save))
			elseif kind == "Book" then string.format("Found %d/%d  |  Heat x%.2f, forever  |  Secret dinners turn up at max level", Config.bookCount(save), Config.bookSize(), Config.bookBoost(save))
			else string.format("Wear one at a time  |  Heat x%.2f", Config.aromaBoost(save))
		for _, child in body:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		if kind == "Book" then
			empty.Text = ""
			drawBook(save)
			return
		end
		local bag = if kind == "Buddy" then save.Buddies else save.Aromas
		empty.Text = if next(bag) then "" else "Nothing yet. Spin for one by the front door!"
		for key, count in bag do
			local equipped = 0
			if kind == "Aroma" then
				equipped = if save.Aroma == key then 1 else 0
			else
				for _, worn in save.Equipped do
					equipped += if worn == key then 1 else 0
				end
			end
			-- Spares of an equipped buddy get their own card so they can be equipped too.
			if equipped > 0 and count > equipped and kind == "Buddy" then
				card(key, count - equipped, 0, count)
				card(key, equipped, equipped, count)
			else
				card(key, count, equipped, count)
			end
		end
	end
end

-- Daily reward ------------------------------------------------------------------------------------------
local function today(): number
	return Config.dayOf(workspace:GetServerTimeNow())
end

do
	local frame = window("Daily", "Daily dinner", Vector2.new(700, 300))
	Ui.left({ Position = UDim2.fromOffset(24, 50), Size = UDim2.new(1, -48, 0, 20), TextColor3 = Ui.SOFT, Text = "Come back every day. Miss one and the week starts over.", Parent = frame })
	local cells = {}
	for i = 1, #Config.DailyRewards do
		local cell = make("Frame", { Position = UDim2.fromOffset(22 + (i - 1) * 95, 84), Size = UDim2.fromOffset(86, 120), Parent = frame }, { Ui.round(14), Ui.border(3) })
		text({ Position = UDim2.fromOffset(6, 8), Size = UDim2.new(1, -12, 0, 22), Text = "Day " .. i, Parent = cell })
		Ui.icon(if Config.DailyRewards[i].forks > 0 then "icon_fork" else "icon_tips", { Position = UDim2.fromOffset(19, 32), Size = UDim2.fromOffset(48, 48), Parent = cell })
		cells[i] = { frame = cell, reward = text({ Position = UDim2.fromOffset(5, 82), Size = UDim2.new(1, -10, 0, 32), Text = "", Parent = cell }) }
	end
	local claim = Ui.button({ Position = UDim2.fromOffset(22, 224), Size = UDim2.new(1, -44, 0, 54), TextSize = 26, Text = "", Parent = frame }, function()
		Sounds.play("ding")
		send("Daily")
	end)
	refreshers.Daily = function()
		local save = data
		if not save then
			return
		end
		local ready, day = Config.dailyState(save, today())
		for i, cell in cells do
			local amount, forks = Config.dailyReward(i, save.Rebirths)
			local claimed = i < day or (i == day and not ready)
			cell.frame.BackgroundColor3 = if claimed then Ui.GREEN elseif i == day then Ui.YELLOW else Ui.SAND
			cell.reward.Text = if claimed then "Claimed" else Format.number(amount) .. " Tips" .. (if forks > 0 then "\n+1 Fork" else "")
		end
		price(claim, if ready then "CLAIM DAY " .. day else "COME BACK TOMORROW", ready)
	end
end

function Panels.dailyReady(): boolean
	return data ~= nil and (Config.dailyState(data, today())) == true
end

-- Spin screen: odds first, then the button ---------------------------------------------------------------------
local spinKind, spinMachine = "Buddy", 1
local showResult: (string, { string }) -> ()
local spinNow: () -> boolean
do
	local frame = window("Spin", "", Vector2.new(620, 430))
	local title = frame:FindFirstChild("Title") :: TextLabel
	local rows = {}
	for i, rarity in Config.Rarities do
		local row = make("Frame", { Position = UDim2.fromOffset(22, 62 + (i - 1) * 42), Size = UDim2.fromOffset(330, 37), BackgroundColor3 = rarity.color, Parent = frame }, { Ui.round(10) })
		rows[i] = {
			name = Ui.left({ Position = UDim2.fromOffset(10, 7), Size = UDim2.fromOffset(180, 23), Text = "", Parent = row }),
			odds = text({ Position = UDim2.fromOffset(194, 7), Size = UDim2.fromOffset(62, 23), Text = "", Parent = row }),
			value = text({ Position = UDim2.fromOffset(262, 7), Size = UDim2.fromOffset(60, 23), Text = "", Parent = row }),
		}
	end
	-- One machine in the restaurant, five kinds of spin: the arrows change which.
	for i, step in { -1, 1 } do
		Ui.button({ Position = UDim2.new(1, -168 + (i - 1) * 50, 0, 12), Size = UDim2.fromOffset(44, 42), BackgroundColor3 = Ui.ORANGE, TextSize = 26, Text = if step < 0 then "<" else ">", Parent = frame }, function()
			Sounds.play("beep")
			autoSpin = false
			spinMachine = (spinMachine - 1 + step) % #Config.Machines + 1
			refreshers.Spin()
		end)
	end
	title.Size = UDim2.new(1, -200, 0, 36)
	local stage = make("Frame", { Position = UDim2.fromOffset(372, 62), Size = UDim2.fromOffset(226, 247), BackgroundColor3 = Ui.SAND, Parent = frame }, { Ui.round(16) })
	local picture = Ui.icon("mystery_meal", { Position = UDim2.fromOffset(48, 10), Size = UDim2.fromOffset(130, 130), Parent = stage })
	local pictureScale = make("UIScale", { Parent = picture })
	local resultName = text({ Position = UDim2.fromOffset(10, 144), Size = UDim2.new(1, -20, 0, 28), Text = "", Parent = stage })
	local resultValue = text({ Position = UDim2.fromOffset(10, 174), Size = UDim2.new(1, -20, 0, 22), Text = "", Parent = stage })
	local tally = text({ Position = UDim2.fromOffset(10, 200), Size = UDim2.new(1, -20, 0, 40), Text = "", Parent = stage })
	local pity = Ui.left({ Position = UDim2.fromOffset(24, 326), Size = UDim2.fromOffset(330, 22), TextColor3 = Ui.SOFT, Text = "", Parent = frame })
	local function spinButton(column: number, onClick: () -> ()): TextButton
		return Ui.button({ Position = UDim2.fromOffset(22 + column * 195, 358), Size = UDim2.fromOffset(186, 54), TextSize = 20, Text = "", Parent = frame }, function()
			Sounds.play("beep")
			onClick()
		end)
	end
	local spin = spinButton(0, function()
		send("Spin", spinKind, spinMachine, 1)
	end)
	local bulk = spinButton(1, function()
		send("Spin", spinKind, spinMachine, Config.BULK_SPINS)
	end)
	local auto = spinButton(2, function()
		Panels.toggleAutoSpin()
	end)

	-- One auto-spin step: ten at a time while that is affordable. False when it has to stop.
	spinNow = function(): boolean
		local save, machine = data, Config.Machines[spinMachine]
		if not save or not canSpin or save.Rebirths < machine.rebirths or tips() < machine.cost then
			return false
		end
		send("Spin", spinKind, spinMachine, if tips() >= machine.cost * Config.BULK_SPINS then Config.BULK_SPINS else 1)
		return true
	end

	refreshers.Spin = function()
		local save = data
		if not save then
			return
		end
		local machine = Config.Machines[spinMachine]
		title.Text = machine.name .. (if spinKind == "Buddy" then ": Food Buddies" else ": Aromas")
		local odds = Config.odds(Config.luck(save))
		for i, rarity in Config.Rarities do
			rows[i].name.Text = if spinKind == "Buddy" then rarity.buddyName else rarity.aromaName
			rows[i].odds.Text = string.format("%.4g%%", odds[i])
			rows[i].value.Text = "+" .. tostring((if spinKind == "Buddy" then rarity.buddy else rarity.aroma) * machine.mult)
		end
		pity.Text = string.format("Epic or better guaranteed in %d spins", Config.PITY_SPINS - (save.Pity[spinKind .. spinMachine] or 0))
		if not canSpin or save.Rebirths < machine.rebirths then
			pity.Text = if canSpin then "Opens at " .. machine.rebirths .. " rebirths" else "Not available in your region"
			price(spin, "LOCKED", false)
			price(bulk, "LOCKED", false)
			price(auto, "LOCKED", false)
		else
			local bulkCost = machine.cost * Config.BULK_SPINS
			price(spin, "SPIN  " .. Format.number(machine.cost), tips() >= machine.cost)
			price(bulk, string.format("SPIN x%d  %s", Config.BULK_SPINS, Format.number(bulkCost)), tips() >= bulkCost)
			price(auto, if autoSpin then "STOP" else "AUTO SPIN", tips() >= machine.cost)
			if autoSpin then
				auto.BackgroundColor3 = Ui.RED
			end
		end
	end

	-- Shows the best of the batch, with a count of everything else in it.
	showResult = function(kind: string, keys: { string })
		local key, rarity = "", 0
		local counts = table.create(#Config.Rarities, 0)
		for _, candidate in keys do
			local _, itsRarity = Config.parseItem(candidate)
			if itsRarity then
				counts[itsRarity] += 1
				if itsRarity > rarity then
					key, rarity = candidate, itsRarity
				end
			end
		end
		if rarity == 0 then
			return
		end
		local parts = {}
		if #keys > 1 then
			for i = #counts, 1, -1 do
				if counts[i] > 0 then
					table.insert(parts, counts[i] .. " " .. Config.Rarities[i].name)
				end
			end
		end
		tally.Text = table.concat(parts, ", ")
		Images.apply(picture, if kind == "Buddy" then "buddy_" .. rarity else "icon_aroma")
		picture.ImageColor3 = if kind == "Aroma" then Config.Rarities[rarity].color:Lerp(Ui.WHITE, 0.25) else Ui.WHITE
		stage.BackgroundColor3 = Config.Rarities[rarity].color
		resultName.Text = Config.itemName(kind, key)
		resultValue.Text = Config.Rarities[rarity].name .. "  +" .. tostring(Config.itemValue(kind, key))
		pictureScale.Scale = 0.2
		TweenService:Create(pictureScale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		Sounds.play("ding", nil, 0.7 + rarity * 0.12)
	end
end

function Panels.openBook()
	bookTab()
	show("Buddies")
end

function Panels.toggleAutoSpin()
	autoSpin = not autoSpin
	refreshers.Spin()
end

function Panels.openSpin(kind: string)
	spinKind, spinMachine = kind, Config.bestMachine(player:GetAttribute("Rebirths") :: number? or 0)
	show("Spin")
end

-- A good one gets its cutscene before it turns up in the menu.
function Panels.result(kind: string, keys: { string })
	local best, top = "", 0
	for _, key in keys do
		local _, rarity = Config.parseItem(key)
		if rarity and rarity > top then
			best, top = key, rarity
		end
	end
	local hurried = #keys > 1 or autoSpin
	local scene = top >= Config.SPIN_SCENE + (if hurried then 1 else 0)
	-- The save with this spin in it arrives after the result, so the book still shows what was known before.
	local isNew = kind == "Buddy" and data ~= nil and not data.Found[top .. "-1"]
	-- After a quick second click, its result waits for the cutscene of the first.
	while Cutscene.isPlaying() do
		task.wait()
	end
	if scene then
		Cutscene.spin(kind, best, isNew)
	end
	showResult(kind, keys)
end

local function refreshDots(save: Config.Data)
	local upgrade, perk, luck = false, false, false
	for _, item in Config.Upgrades do
		local owned = save.Upgrades[item.id]
		if owned < item.max and tips() >= Config.upgradeCost(item.id, owned, save.Rebirths) then
			upgrade, luck = true, luck or item.luck == true
		end
	end
	for _, item in Config.Perks do
		local cost = item.costs[save.Perks[item.id] + 1]
		if cost and save.Forks >= cost then
			perk, luck = true, luck or item.luck == true
		end
	end
	Hud.setDot("Upgrades", upgrade)
	Hud.setDot("Perks", perk)
	Hud.setDot("Luck", luck)
	Hud.setDot("Daily", Panels.dailyReady())
end

function Panels.setData(new: Config.Data, spinsAllowed: boolean)
	data, canSpin = new, spinsAllowed
	refreshDots(new)
	if open then
		refreshers[open]()
	end
end

function Panels.getData(): Config.Data?
	return data
end

local AUTO_SPIN_EVERY = 0.6
local lastTips, lastAuto = -1, 0
function Panels.update()
	local save = data
	if autoSpin and not Cutscene.isPlaying() and os.clock() - lastAuto >= AUTO_SPIN_EVERY then
		lastAuto = os.clock()
		if not spinNow() then
			autoSpin = false
			refreshers.Spin()
		end
	end
	if not save or tips() == lastTips then
		return
	end
	lastTips = tips()
	-- Prices depend on Tips; the inventory does not, and rebuilding it would eat clicks.
	if open and open ~= "Buddies" then
		refreshers[open]()
	end
	refreshDots(save)
end

function Panels.start(sender: (string, any?, any?, any?) -> ())
	send = sender
	Hud.openPanel = Panels.toggle
end

return Panels
