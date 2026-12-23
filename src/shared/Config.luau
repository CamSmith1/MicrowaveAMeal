--!strict
-- Every number in the game lives here, together with the formulas both sides use.
local Config = {}

Config.TICK = 0.1

-- 0:03 The ten microwaves ------------------------------------------------------
-- Your own kitchen turns into the next one of these when you reach its rebirth count.
export type Tier = { name: string, rebirths: number, mult: number, wall: Color3, floor: Color3, material: Enum.Material }
local rgb = Color3.fromRGB
Config.Tiers = {
	{ name = "Student Flat", rebirths = 0, mult = 1, wall = rgb(217, 179, 95), floor = rgb(252, 232, 190), material = Enum.Material.Plastic },
	{ name = "Family Kitchen", rebirths = 1, mult = 2, wall = rgb(197, 152, 100), floor = rgb(238, 217, 190), material = Enum.Material.WoodPlanks },
	{ name = "Office Break Room", rebirths = 3, mult = 4, wall = rgb(112, 119, 134), floor = rgb(198, 202, 210), material = Enum.Material.Carpet },
	{ name = "Petrol Station", rebirths = 6, mult = 8, wall = rgb(196, 50, 44), floor = rgb(238, 165, 160), material = Enum.Material.Concrete },
	{ name = "Restaurant", rebirths = 10, mult = 16, wall = rgb(140, 148, 162), floor = rgb(212, 217, 222), material = Enum.Material.CeramicTiles },
	{ name = "Industrial", rebirths = 15, mult = 32, wall = rgb(222, 166, 44), floor = rgb(253, 222, 158), material = Enum.Material.DiamondPlate },
	{ name = "Laboratory", rebirths = 21, mult = 64, wall = rgb(100, 205, 232), floor = rgb(196, 243, 252), material = Enum.Material.Marble },
	{ name = "Nuclear", rebirths = 28, mult = 128, wall = rgb(82, 96, 50), floor = rgb(182, 188, 168), material = Enum.Material.Pavement },
	{ name = "Plasma", rebirths = 36, mult = 256, wall = rgb(142, 70, 188), floor = rgb(212, 178, 235), material = Enum.Material.SmoothPlastic },
	{ name = "Black Hole", rebirths = 45, mult = 512, wall = rgb(30, 25, 50), floor = rgb(150, 148, 160), material = Enum.Material.Slate },
} :: { Tier }

function Config.bestTier(rebirths: number): number
	local best = 1
	for index, tier in Config.Tiers do
		if rebirths >= tier.rebirths then
			best = index
		end
	end
	return best
end

-- 0:09 Density, the main dial -----------------------------------------------------
-- Rebirths in between are filled in smoothly. Lower a number to make that rebirth faster.
Config.Density = {
	{ 0, 230 },
	{ 1, 470 },
	{ 3, 880 },
	{ 6, 1600 },
	{ 10, 2500 },
	{ 15, 3800 },
	{ 21, 5000 },
	{ 28, 5700 },
	{ 36, 5700 },
	{ 45, 4900 },
}
Config.LEVEL_GROWTH = 1.05
-- "The first five levels take under 10 seconds each" at the base 10 Heat/s.
Config.FIRST_LEVELS = 5
Config.FIRST_LEVEL_HEAT = 80

function Config.density(rebirths: number): number
	local points = Config.Density
	local low, high = points[#points - 1], points[#points] -- past 45 the last slope carries on
	for i = 1, #points - 1 do
		if rebirths <= points[i + 1][1] then
			low, high = points[i], points[i + 1]
			break
		end
	end
	local t = (rebirths - low[1]) / (high[1] - low[1])
	return low[2] * (high[2] / low[2]) ^ t
end

function Config.rebirthText(count: number): string
	return if count == 1 then "1 rebirth" else count .. " rebirths"
end

function Config.levelCap(rebirths: number): number
	return 25 + 5 * rebirths
end

function Config.heatForLevel(rebirths: number, level: number): number
	local heat = Config.density(rebirths) * Config.LEVEL_GROWTH ^ level
	if rebirths == 0 and level <= Config.FIRST_LEVELS then
		return math.min(heat, Config.FIRST_LEVEL_HEAT)
	end
	return heat
end

-- Save data shape ----------------------------------------------------------------------
export type Data = {
	Level: number,
	Heat: number,
	Tips: number,
	Rebirths: number,
	Forks: number,
	HasMeal: boolean,
	Upgrades: { [string]: number },
	Perks: { [string]: number },
	Buddies: { [string]: number },
	Aromas: { [string]: number },
	Equipped: { string },
	Aroma: string,
	Pity: { [string]: number },
	Passes: { [string]: boolean },
	RushDone: boolean,
	MusicOff: boolean,
	LastSeen: number,
	Daily: { Day: number, Streak: number },
	Found: { [string]: boolean }, -- buddy book: "rarity-grade" of every buddy ever owned
	Secrets: { [string]: boolean }, -- secret dinners seen, by index
	Seen: { [string]: boolean }, -- first-time steps already sent to analytics
}

-- 0:06 Food Buddies and Aromas -----------------------------------------------------------
export type Rarity = { name: string, odds: number, buddy: number, aroma: number, color: Color3, buddyName: string, aromaName: string }
Config.Rarities = {
	{ name = "Common", odds = 60, buddy = 0.1, aroma = 0.05, color = rgb(200, 206, 218), buddyName = "Frozen Pea", aromaName = "Damp Cardboard" },
	{ name = "Uncommon", odds = 25, buddy = 0.2, aroma = 0.1, color = rgb(140, 216, 160), buddyName = "Nugget", aromaName = "Warm Toast" },
	{ name = "Rare", odds = 10, buddy = 0.5, aroma = 0.2, color = rgb(124, 176, 248), buddyName = "Meatball", aromaName = "Garlic Butter" },
	{ name = "Epic", odds = 4, buddy = 1, aroma = 0.5, color = rgb(206, 154, 250), buddyName = "Burrito", aromaName = "Smoky Chipotle" },
	{ name = "Legendary", odds = 0.9, buddy = 3, aroma = 1, color = rgb(255, 208, 56), buddyName = "Mince and Cheese Pie", aromaName = "Fresh Bakery" },
	{ name = "Mythic", odds = 0.1, buddy = 10, aroma = 3, color = rgb(255, 140, 180), buddyName = "Sentient Lasagne", aromaName = "Nonna's Kitchen" },
} :: { Rarity }

export type Machine = { name: string, rebirths: number, cost: number, mult: number, color: Color3 }
Config.Machines = {
	{ name = "Flat Vending", rebirths = 0, cost = 150, mult = 1, color = rgb(44, 108, 214) },
	{ name = "Break Room Vending", rebirths = 3, cost = 2000, mult = 2, color = rgb(120, 128, 144) },
	{ name = "Restaurant Pass", rebirths = 10, cost = 40000, mult = 4, color = rgb(200, 64, 50) },
	{ name = "Lab Dispenser", rebirths = 21, cost = 750000, mult = 8, color = rgb(70, 200, 226) },
	{ name = "Plasma Replicator", rebirths = 36, cost = 12000000, mult = 16, color = rgb(150, 70, 210) },
} :: { Machine }

Config.BULK_SPINS = 10
Config.PITY_SPINS = 50
Config.PITY_RARITY = 4 -- Epic
Config.LUCK_FROM_RARITY = 3 -- luck raises Rare and better; Common shrinks to make room
Config.MERGE_COUNT = 3
Config.Grades = { { name = "", mult = 1 }, { name = "Golden ", mult = 2 }, { name = "Burnt ", mult = 4 } }

-- Items are stored as "machine-rarity-grade".
function Config.itemKey(machine: number, rarity: number, grade: number): string
	return machine .. "-" .. rarity .. "-" .. grade
end

function Config.parseItem(key: string): (number?, number?, number?)
	local machine, rarity, grade = key:match("^(%d+)%-(%d+)%-(%d+)$")
	local m, r, g = tonumber(machine), tonumber(rarity), tonumber(grade)
	if m and r and g and Config.Machines[m] and Config.Rarities[r] and Config.Grades[g] then
		return m, r, g
	end
	return nil, nil, nil
end

function Config.itemValue(kind: string, key: string): number
	local machine, rarity, grade = Config.parseItem(key)
	if not machine or not rarity or not grade then
		return 0
	end
	local base = if kind == "Buddy" then Config.Rarities[rarity].buddy else Config.Rarities[rarity].aroma
	return base * Config.Machines[machine].mult * Config.Grades[grade].mult
end

function Config.itemName(kind: string, key: string): string
	local _, rarity, grade = Config.parseItem(key)
	if not rarity or not grade then
		return "?"
	end
	local info = Config.Rarities[rarity]
	return Config.Grades[grade].name .. (if kind == "Buddy" then info.buddyName else info.aromaName)
end

function Config.luck(data: Data): number
	return 1 + 0.1 * data.Perks.LuckyFork
end

-- Percent chances per rarity after luck; always adds up to 100.
function Config.odds(luck: number): { number }
	local odds, total = {}, 0
	for i = 2, #Config.Rarities do
		odds[i] = Config.Rarities[i].odds * (if i >= Config.LUCK_FROM_RARITY then luck else 1)
		total += odds[i]
	end
	odds[1] = 100 - total
	return odds
end

function Config.buddySlots(data: Data): number
	return 3 + data.Perks.FourthBuddy
end

-- 0:02 Heat and Flavour ------------------------------------------------------------------------
Config.BASE_HEAT = 10
Config.REBIRTH_BONUS = 0.1

-- Game passes. Create them on the Creator Dashboard and paste the ids; 0 keeps a pass switched off.
Config.Passes = {
	{ id = "DoubleHeat", assetId = 0, name = "2x Heat", blurb = "Double Heat, forever" },
	{ id = "VipMicrowave", assetId = 0, name = "VIP Microwave", blurb = "x1.5 Heat at any microwave" },
	{ id = "AutoServe", assetId = 0, name = "Auto-Serve", blurb = "Dinner Rush runs itself while you wait" },
}
Config.PASS_HEAT = { DoubleHeat = 2, VipMicrowave = 1.5 } :: { [string]: number }

function Config.rebirthBonus(rebirths: number): number
	return 1 + Config.REBIRTH_BONUS * rebirths
end

function Config.buddyBoost(data: Data): number
	local boost = 1
	for _, key in data.Equipped do
		boost += Config.itemValue("Buddy", key)
	end
	return boost
end

function Config.aromaBoost(data: Data): number
	return 1 + Config.itemValue("Aroma", data.Aroma)
end

-- The buddy book: a small permanent bonus for every buddy and secret dinner ever found.
Config.BOOK_BONUS = 0.02
-- Reaching max level by waiting sometimes serves one of these instead. Models/Secrets has them in the same order.
Config.Secrets = { "Someone's Left Shoe", "A Smaller Microwave", "The Moon, Reheated", "An Annoyed Pigeon", "A Rubber Duck" }
Config.SECRET_CHANCE = 0.05
Config.SECRET_FORKS = 1

function Config.bookCount(data: Data): number
	local count = 0
	for _ in data.Found do
		count += 1
	end
	for _ in data.Secrets do
		count += 1
	end
	return count
end

function Config.bookSize(): number
	return #Config.Rarities * #Config.Grades + #Config.Secrets
end

function Config.bookBoost(data: Data): number
	return 1 + Config.BOOK_BONUS * Config.bookCount(data)
end

-- Power Surge: now and then everyone on the server earns more, and more still the more people are waiting.
Config.SURGE_EVERY = 600
Config.SURGE_SECONDS = 60
Config.SURGE_MULT = 2
Config.SURGE_PER_COOK = 0.1
function Config.surgeMult(cooks: number): number
	return Config.SURGE_MULT + Config.SURGE_PER_COOK * math.max(0, cooks - 1)
end

-- For each Roblox friend in the same server.
Config.FRIEND_BONUS = 0.1
function Config.friendBoost(friends: number): number
	return 1 + Config.FRIEND_BONUS * friends
end

-- What the player's own save earns; the server adds Power Surges and friends on top.
function Config.heatPerSecond(data: Data, tierIndex: number): number
	local passes = 1
	for id, mult in Config.PASS_HEAT do
		if data.Passes[id] then
			passes *= mult
		end
	end
	return Config.BASE_HEAT
		* Config.Tiers[tierIndex].mult
		* Config.rebirthBonus(data.Rebirths)
		* Config.buddyBoost(data)
		* Config.aromaBoost(data)
		* Config.bookBoost(data)
		* (1 + 0.1 * (data.Upgrades.Stool + data.Upgrades.Lead))
		* passes
end

local function flavourAt(level: number, rebirths: number, seasoning: number): number
	return 10 * level * Config.Tiers[Config.bestTier(rebirths)].mult * Config.rebirthBonus(rebirths) * seasoning
end

function Config.flavour(data: Data): number
	return flavourAt(data.Level, data.Rebirths, 1 + 0.1 * data.Upgrades.Seasoning)
end

-- Little things to do while waiting. Rewards are seconds of your own Heat; ignoring them costs nothing.
Config.MOMENT_GAP = { min = 14, max = 22 }
-- `taps` is how many it takes; the Timer is stopped instead and graded below.
export type Moment = { seconds: number, taps: number, reward: number, label: string, done: string }
Config.Moments = {
	Spark = { seconds = 5, taps = 1, reward = 6, label = "TAP!", done = "Spark caught!" },
	Boil = { seconds = 5, taps = 10, reward = 14, label = "BOILING!", done = "Saved the sauce!" },
	Alarm = { seconds = 6, taps = 3, reward = 12, label = "SILENCE!", done = "Peace at last." },
	Timer = { seconds = 5, taps = 0, reward = 0, label = "", done = "" },
} :: { [string]: Moment }
Config.MomentKinds = { "Spark", "Boil", "Alarm", "Timer" }
Config.FASTEST_TAP = 0.04
Config.TIMER_TARGET = 1 -- stop the countdown here
Config.TimerGrades = {
	{ within = 0.1, reward = 25, name = "PERFECT!" },
	{ within = 0.35, reward = 12, name = "Nice!" },
}

-- `left` is what the countdown showed when it was stopped.
function Config.momentReward(kind: string, left: number): (number, string)
	local moment = Config.Moments[kind]
	if moment.taps > 0 then
		return moment.reward, moment.done
	end
	for _, grade in Config.TimerGrades do
		if math.abs(left - Config.TIMER_TARGET) <= grade.within then
			return grade.reward, grade.name
		end
	end
	return 0, if left > Config.TIMER_TARGET then "Too early. Still frozen." else "Too late. Slightly burnt."
end

-- 0:04 The Dinner Rush -----------------------------------------------------------------------------
Config.SERVE_SECONDS = 1.5
-- Every customer in a run is served a bit faster than the last, up to the maximum.
Config.RUSH_SPEEDUP = 0.04
Config.RUSH_MAX_SPEED = 3
Config.INSPECTOR_EVERY = 10
-- Above about 1.6 a maxed Seasoning cannot beat the next inspector at 0, 1, 3 and 6 rebirths.
Config.INSPECTOR_PICKINESS = 1.5
Config.INSPECTOR_TIPS = 5
-- Free Auto-Serve for everyone at this rebirth, at half speed. Set to math.huge to switch it off.
Config.FREE_AUTO_SERVE_REBIRTH = 10
Config.FREE_AUTO_SERVE_SPEED = 0.5
Config.AUTO_SERVE_PAUSE = 3

function Config.isInspector(n: number): boolean
	return n % Config.INSPECTOR_EVERY == 0
end

function Config.pickiness(n: number): number
	return 20 * 1.12 ^ n * (if Config.isInspector(n) then Config.INSPECTOR_PICKINESS else 1)
end

function Config.tips(n: number, tipBoost: number): number
	return 5 * 1.15 ^ n * (if Config.isInspector(n) then Config.INSPECTOR_TIPS else 1) * tipBoost
end

function Config.tipBoost(data: Data): number
	return 1 + 0.1 * data.Upgrades.TipJar
end

-- How much faster than the first customer the nth one is served.
function Config.rushSpeed(n: number): number
	return math.min(Config.RUSH_MAX_SPEED, 1 + Config.RUSH_SPEEDUP * (n - 1))
end

function Config.serveSeconds(data: Data, n: number): number
	return Config.SERVE_SECONDS / (1 + 0.2 * data.Perks.QuickService) / Config.rushSpeed(n)
end

-- Tips and customers from one run at the level cap with no upgrades.
function Config.fullRun(rebirths: number): (number, number)
	local flavour = flavourAt(Config.levelCap(rebirths), rebirths, 1)
	local total, n = 0, 0
	while flavour >= Config.pickiness(n + 1) do
		n += 1
		total += Config.tips(n, 1)
	end
	return total, n
end

-- Two significant figures, so prices read like prices.
local function nice(value: number): number
	local step = 10 ^ math.max(0, math.floor(math.log10(value)) - 1)
	return math.ceil(value / step) * step
end

-- 0:05 The Overload ------------------------------------------------------------------------------------
Config.MYSTERY_RUNS = 3.5
Config.OVERLOAD_SECONDS = 6

function Config.mysteryCost(rebirths: number): number
	return nice(Config.fullRun(rebirths) * Config.MYSTERY_RUNS)
end

-- Daily rewards: `runs` is Tips as a share of one full Dinner Rush at your rebirth. Missing a day starts over.
export type Daily = { runs: number, forks: number }
Config.DailyRewards = {
	{ runs = 0.5, forks = 0 },
	{ runs = 0.75, forks = 0 },
	{ runs = 1, forks = 0 },
	{ runs = 1.25, forks = 0 },
	{ runs = 1.5, forks = 0 },
	{ runs = 2, forks = 0 },
	{ runs = 2, forks = 1 },
} :: { Daily }

function Config.dayOf(time: number): number
	return math.floor(time / 86400)
end

-- Whether today's reward is unclaimed, and which day of the week-long streak it is.
function Config.dailyState(data: Data, today: number): (boolean, number)
	local last, streak = data.Daily.Day, data.Daily.Streak
	if last >= today then
		return false, math.max(1, streak)
	end
	return true, if last == today - 1 then streak % #Config.DailyRewards + 1 else 1
end

function Config.dailyReward(day: number, rebirths: number): (number, number)
	local reward = Config.DailyRewards[day]
	return nice(Config.fullRun(rebirths) * reward.runs), reward.forks
end

-- One badge per kitchen, in the order of Config.Tiers. Create them on the Creator Dashboard
-- and paste the ids; 0 keeps a badge switched off.
Config.KitchenBadges = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }

-- Kitchen upgrades: cheap, fast, gone at the next Overload. `share` is the first price as a
-- share of one full Dinner Rush at your rebirth, so they always feel affordable.
export type Upgrade = { id: string, name: string, blurb: string, share: number, max: number }
Config.Upgrades = {
	{ id = "Stool", name = "Comfy Stool", blurb = "+10% Heat", share = 0.08, max = 5 },
	{ id = "Lead", name = "Extension Lead", blurb = "+10% Heat", share = 0.12, max = 5 },
	{ id = "Seasoning", name = "Seasoning", blurb = "+10% Flavour", share = 0.1, max = 5 },
	{ id = "TipJar", name = "Bigger Tip Jar", blurb = "+10% Tips", share = 0.1, max = 5 },
} :: { Upgrade }
Config.UPGRADE_GROWTH = 1.6

Config.UpgradeById = {} :: { [string]: Upgrade }
for _, upgrade in Config.Upgrades do
	Config.UpgradeById[upgrade.id] = upgrade
end

function Config.upgradeCost(id: string, owned: number, rebirths: number): number
	return nice(Config.fullRun(rebirths) * Config.UpgradeById[id].share * Config.UPGRADE_GROWTH ^ owned)
end

-- Golden Fork perks: kept forever.
export type Perk = { id: string, name: string, blurb: string, costs: { number } }
Config.Perks = {
	{ id = "HeadStart", name = "Head Start", blurb = "Begin each rebirth at level 5, 10, then 15", costs = { 1, 2, 3 } },
	{ id = "DeepPockets", name = "Deep Pockets", blurb = "Keep 5% of Tips through an Overload, per level", costs = { 2, 2, 2, 2 } },
	{ id = "HotLeftovers", name = "Hot Leftovers", blurb = "Offline rate from 50% to 75%", costs = { 4 } },
	{ id = "LongLeftovers", name = "Long Leftovers", blurb = "Offline limit from 8 hours to 12, then 16", costs = { 3, 3 } },
	{ id = "QuickService", name = "Quick Service", blurb = "Customers served 20% faster, per level", costs = { 2, 2, 2 } },
	{ id = "LuckyFork", name = "Lucky Fork", blurb = "+10% luck on spins, per level", costs = { 1, 1, 1, 1, 1 } },
	{ id = "FourthBuddy", name = "Fourth Buddy", blurb = "One more Food Buddy slot", costs = { 8 } },
} :: { Perk }
Config.PerkById = {} :: { [string]: Perk }
for _, perk in Config.Perks do
	Config.PerkById[perk.id] = perk
end

function Config.startLevel(data: Data): number
	return math.max(1, data.Perks.HeadStart * 5)
end

function Config.offlineSeconds(data: Data, away: number): number
	local limit = (8 + 4 * data.Perks.LongLeftovers) * 3600
	return math.clamp(away, 0, limit) * (0.5 + 0.25 * data.Perks.HotLeftovers)
end

-- 0:07 The map ------------------------------------------------------------------------------------------------

-- Rooms are described in their own space: floor centre at the origin, open front towards -Z.
Config.FLOOR_Y = 1
-- The food court around everything: inner floor area and ceiling height.
Config.HALL_CENTRE = Vector3.new(0, 0, -20.5)
Config.HALL_SIZE = Vector3.new(254, 34, 93)
export type Room = { name: string, cframe: CFrame, size: Vector3 }

local function hubRoom(name: string, x: number, size: Vector3): Room
	return { name = name, cframe = CFrame.new(x, Config.FLOOR_Y, -20 + size.Z / 2), size = size }
end

-- One kitchen per player, side by side along the walkway. Set the place's max players to match.
Config.KITCHEN_COUNT = 8
Config.KITCHEN_SIZE = Vector3.new(30, 13, 30)
function Config.kitchenCFrame(index: number): CFrame
	return CFrame.new(-105 + 30 * (index - 1), Config.FLOOR_Y, -51) * CFrame.Angles(0, math.pi, 0)
end
Config.STATION = CFrame.new(0, 0, 11.9) -- the microwave, in kitchen space
Config.Diner = hubRoom("Dinner Rush", -74, Vector3.new(50, 15, 42))
Config.Chamber = hubRoom("Overload Chamber", -30, Vector3.new(30, 15, 32))
Config.SpinCorner = hubRoom("Buddies and Aromas", 52, Vector3.new(72, 17, 28))

Config.STAND = CFrame.new(0, 0, -4.6) * CFrame.Angles(0, math.pi, 0) -- in station space, facing the microwave
Config.LEAVE_DISTANCE = 4.5

-- Where a cook stands in the diner, in room space.
Config.SERVE_CENTRE = Vector3.new(0, 0, 9.5)
Config.SERVE_SIZE = Vector3.new(36, 0.2, 7)
Config.COUNTER_Z = 4
Config.OVERLOAD_MICROWAVE = CFrame.new(0, 3, 8) -- chamber space

function Config.machineBay(index: number): CFrame
	return Config.SpinCorner.cframe * CFrame.new((3 - index) * 14, 0, Config.SpinCorner.size.Z / 2 - 3)
end

return Config
