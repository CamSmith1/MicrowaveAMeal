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

-- Reads a list of { rebirths, value } pairs, filled in smoothly in between. Past the last pair its slope carries on.
local function dial(points: { { number } }, rebirths: number): number
	local low, high = points[#points - 1], points[#points]
	for i = 1, #points - 1 do
		if rebirths <= points[i + 1][1] then
			low, high = points[i], points[i + 1]
			break
		end
	end
	return low[2] * (high[2] / low[2]) ^ ((rebirths - low[1]) / (high[1] - low[1]))
end

-- 0:09 Heat per dinner, the main dial ------------------------------------------------
-- What one dinner takes from frozen to max level. Serving uses the dinner up, so a rebirth takes about five.
-- Lower a number to make that rebirth faster.
Config.DinnerHeat = {
	{ 0, 1000 },
	{ 1, 8000 },
	{ 3, 9e4 },
	{ 6, 6.5e5 },
	{ 10, 5e6 },
	{ 15, 2.6e7 },
	{ 21, 2.4e8 },
	{ 28, 1.6e9 },
	{ 36, 1.2e10 },
	{ 45, 1e11 },
}
Config.LEVEL_SLOWDOWN = 3 -- the last level of a dinner takes this many times as long as the first
-- New players are sent to serve their first dinner here: just good enough for the first inspector.
Config.FIRST_SERVE_LEVEL = 10

function Config.rebirthText(count: number): string
	return if count == 1 then "1 rebirth" else count .. " rebirths"
end

function Config.levelCap(rebirths: number): number
	return 25 + 5 * rebirths
end

-- Heat from the start of a level to a finished dinner.
function Config.heatToDone(rebirths: number, level: number): number
	local steps = Config.levelCap(rebirths) - 1
	local growth = Config.LEVEL_SLOWDOWN ^ (1 / (steps - 1))
	return dial(Config.DinnerHeat, rebirths) * (growth ^ steps - growth ^ (level - 1)) / (growth ^ steps - 1)
end

function Config.heatForLevel(rebirths: number, level: number): number
	return Config.heatToDone(rebirths, level) - Config.heatToDone(rebirths, level + 1)
end

-- Below this share of the level bar a dinner is still frozen and cannot be served.
Config.FROZEN_BELOW = 0.15
function Config.isFrozen(rebirths: number, level: number): boolean
	return level < Config.levelCap(rebirths) * Config.FROZEN_BELOW
end

-- Save data shape ----------------------------------------------------------------------
export type Data = {
	Level: number, -- the dinner that is cooking; serving it starts the next one from scratch
	Heat: number,
	Care: number, -- moments done for this dinner; each makes it luckier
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
	BestRoll: number, -- the N of the luckiest "1 in N" ever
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

-- The best machine open at this many rebirths.
function Config.bestMachine(rebirths: number): number
	local best = 1
	for index, machine in Config.Machines do
		if rebirths >= machine.rebirths then
			best = index
		end
	end
	return best
end

-- Spins this rare get a cutscene. Ten at a time or on Auto Spin, only Legendary and better do.
Config.SPIN_SCENE = 4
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
	{ id = "AutoServe", assetId = 0, name = "Auto-Serve", blurb = "Finished dinners serve themselves while you wait" },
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

function Config.flavour(data: Data, level: number): number
	return flavourAt(level, data.Rebirths, 1 + 0.1 * data.Upgrades.Seasoning)
end

-- Little things to do while waiting. They pay seconds of your own Heat, and every one done makes this dinner a bit
-- luckier. Ignoring them costs nothing.
Config.MOMENT_GAP = { min = 5, max = 9 }
Config.CARE_LUCK = 0.05
Config.CARE_MAX = 10
-- `seconds` is how long it stays, `fastest` as quick as anybody could honestly be. `taps` is for the ones that just
-- need hitting. Client/MiniGames has the rest.
export type Moment = { seconds: number, fastest: number, reward: number, title: string, done: string, taps: number? }
Config.Moments = {
	Spark = { seconds = 5, fastest = 0, reward = 4, title = "TAP!", done = "Spark caught!", taps = 1 },
	Boil = { seconds = 5, fastest = 0.35, reward = 8, title = "BOILING!", done = "Saved the sauce!", taps = 10 },
	Alarm = { seconds = 6, fastest = 0.08, reward = 7, title = "SILENCE!", done = "Peace at last.", taps = 3 },
	Fly = { seconds = 9, fastest = 0.08, reward = 8, title = "SWAT!", done = "It was only hungry.", taps = 3 },
	Timer = { seconds = 5, fastest = 0, reward = 16, title = "STOP AT 1.00", done = "PERFECT!" },
	Stir = { seconds = 9, fastest = 0.5, reward = 9, title = "STIR IT ROUND", done = "The cold bit has moved." },
	Ice = { seconds = 8, fastest = 0.2, reward = 8, title = "BREAK THE ICE", done = "Hello in there!" },
	Keypad = { seconds = 10, fastest = 0.2, reward = 10, title = "PUNCH IT IN", done = "Beep beep boop." },
	Wipe = { seconds = 9, fastest = 0.4, reward = 9, title = "WIPE THE DOOR", done = "You can see it now. Sorry." },
	Catch = { seconds = 7, fastest = 2, reward = 11, title = "CATCH THE POPCORN", done = "Caught %d of %d!" },
	Quiz = { seconds = 12, fastest = 0.2, reward = 9, title = "QUICK QUESTION", done = "Correct! Somehow." },
} :: { [string]: Moment }
Config.MomentKinds = { "Spark", "Boil", "Alarm", "Fly", "Timer", "Stir", "Ice", "Keypad", "Wipe", "Catch", "Quiz" }
Config.POPCORN = 8 -- pieces to catch
Config.TIMER_TARGET = 1 -- stop the countdown here
Config.TimerGrades = {
	{ within = 0.1, reward = 16, name = "PERFECT!" },
	{ within = 0.35, reward = 8, name = "Nice!" },
}

-- What a finished moment pays, and what to say about it. `answer` is whatever that kind sends back; `expected` is what
-- the server asked for, if it asked for something.
function Config.momentReward(kind: string, answer: unknown, expected: unknown): (number, string)
	local moment = Config.Moments[kind]
	if kind == "Timer" then
		local left = if type(answer) == "number" then answer else math.huge
		for _, grade in Config.TimerGrades do
			if math.abs(left - Config.TIMER_TARGET) <= grade.within then
				return grade.reward, grade.name
			end
		end
		return 0, if left > Config.TIMER_TARGET then "Too early. Still frozen." else "Too late. Slightly burnt."
	elseif kind == "Catch" then
		local caught = if type(answer) == "number" and answer == answer then math.clamp(math.floor(answer), 0, Config.POPCORN) else 0
		if caught * 2 < Config.POPCORN then
			return 0, string.format("Only %d of %d. The floor is full.", caught, Config.POPCORN)
		end
		return math.round(moment.reward * caught / Config.POPCORN), string.format(moment.done, caught, Config.POPCORN)
	elseif expected ~= nil and answer ~= expected then
		return 0, if kind == "Quiz" then "Wrong. The microwave is disappointed." else "That is the code for soup."
	end
	return moment.reward, moment.done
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

-- How many customers in a row a dinner can please.
function Config.customers(flavour: number): number
	local n = 0
	while flavour >= Config.pickiness(n + 1) do
		n += 1
	end
	return n
end

-- Tips and customers from one finished dinner with no upgrades, before rolls.
function Config.fullRun(rebirths: number): (number, number)
	local total, count = 0, Config.customers(flavourAt(Config.levelCap(rebirths), rebirths, 1))
	for n = 1, count do
		total += Config.tips(n, 1)
	end
	return total, count
end

-- Dinner rolls ------------------------------------------------------------------------------------------
-- A dinner rolls "1 in N" once, just as serving starts. It stays that rare for the whole rush, and every Tip is
-- multiplied by it.
-- The odds are real. With luck x1, one dinner in N rolls 1 in N or better; luck x5 makes that five in N.
-- `reveal` is seconds of show once it is out. The biggest have an `interlude` before that.
export type Roll = { odds: number, name: string, mult: number, reveal: number, interlude: number?, color: Color3, line: string }
Config.Rolls = {
	{ odds = 1, name = "Edible", mult = 1, reveal = 0, color = rgb(214, 204, 190), line = "" },
	{ odds = 10, name = "Tasty", mult = 1.2, reveal = 0, color = rgb(140, 240, 110), line = "" },
	{ odds = 100, name = "Sizzling", mult = 2, reveal = 1.4, color = rgb(255, 146, 52), line = "Hot on both sides. At the same time." },
	{ odds = 1e3, name = "Golden", mult = 5, reveal = 2, color = rgb(255, 208, 56), line = "The cheese has formed a crown." },
	{ odds = 1e4, name = "Radioactive", mult = 20, reveal = 2.6, color = rgb(130, 255, 70), line = "Perfectly safe. Probably." },
	{ odds = 1e5, name = "Supernova", mult = 100, reveal = 3.2, color = rgb(255, 104, 160), line = "Visible from several other kitchens." },
	{ odds = 1e6, name = "Cosmic", mult = 500, reveal = 4, color = rgb(178, 128, 255), line = "The turntable stopped. Everything else is spinning." },
	{ odds = 1e7, name = "Evenly Heated", mult = 2500, reveal = 6, color = rgb(255, 250, 236), line = "Even the middle is hot." },
	{ odds = 1e8, name = "Glitched", mult = 1e4, reveal = 5, interlude = 3.4, color = rgb(255, 60, 214), line = "This dinner was not supposed to load." },
	{ odds = 1e9, name = "Infinite", mult = 5e4, reveal = 6, interlude = 3.6, color = rgb(84, 240, 232), line = "It is microwaves all the way down." },
	{ odds = 1e10, name = "Homemade", mult = 2.5e5, reveal = 9, interlude = 2.6, color = rgb(255, 206, 150), line = "Nobody microwaved this. Nobody knows how." },
} :: { Roll }

-- What a player hears as a dinner is rolled...
export type Rolled = {
	auto: boolean, -- Auto-Serve's dinner, not the one at the counter
	level: number,
	secret: number, -- which secret dinner it is, 0 for none
	luck: number,
	roll: number, -- the N of "1 in N"
	tier: number, -- its row in Config.Rolls
	record: boolean, -- the player's best ever
	scene: boolean, -- worth a cutscene
}
-- ...and about every customer after that.
export type Served = {
	auto: boolean,
	over: boolean, -- nobody left to please; the dinner is gone
	n: number, -- customers pleased so far
	tips: number, -- Tips this one paid
	total: number, -- Tips the run paid
}

-- A dinner gets luckier as it cooks, mostly near the end: x1 when frozen, x50 when done.
Config.MEAL_LUCK = 50
Config.BEGINNER_LUCK = 4 -- on top, for a player's very first Dinner Rush
function Config.dinnerLuck(data: Data, level: number): number
	local cooked = (level - 1) / (Config.levelCap(data.Rebirths) - 1)
	return (1 + (Config.MEAL_LUCK - 1) * cooked ^ 2) * (1 + Config.CARE_LUCK * data.Care) * Config.luckBoost(data) * (if data.RushDone then 1 else Config.BEGINNER_LUCK)
end

-- Everything bought for luck, multiplied together.
function Config.luckBoost(data: Data): number
	local upgrades, perks = data.Upgrades, data.Perks
	return Config.luck(data) * (1 + 0.25 * upgrades.Ladle) * (1 + 0.5 * upgrades.Cookies) * 1.5 ^ perks.FourLeaf
end

-- `pick` is random between 0 and 1. Returns the N of "1 in N".
function Config.roll(pick: number, luck: number): number
	return math.floor(luck / math.max(pick, 1e-13))
end

-- Which row of Config.Rolls a "1 in N" belongs to.
function Config.rollTier(n: number): number
	local best = 1
	for index, roll in Config.Rolls do
		if n >= roll.odds then
			best = index
		end
	end
	return best
end

Config.EVENLY_HEATED = 8 -- the one where everything goes quiet
-- Rolls below SCENE_TIER count up on a card; from there on they get a cutscene. Auto-Serve starts one row later,
-- because it goes on in the background. From LOUD_TIER the whole server gets a message.
Config.SCENE_TIER = 3
Config.LOUD_TIER = 5
Config.ROLL_CLIMB = 1.2 -- seconds a roll without a cutscene counts up for
Config.RESULT_HOLD = 1.2 -- every result then stays put this long, so there is time to read it
Config.ROLL_SECONDS = Config.ROLL_CLIMB + Config.RESULT_HOLD + 0.4 -- customers wait for all of it
Config.SCENE_INTRO = 0.5
Config.SCENE_PER_ZERO = 0.6 -- every climb starts at the same speed, so nobody can tell how far it will go

-- Seconds the number climbs for, and seconds the whole cutscene takes. The customers wait for it.
function Config.sceneSeconds(n: number): (number, number)
	local climb, roll = Config.SCENE_PER_ZERO * math.log10(n), Config.Rolls[Config.rollTier(n)]
	return climb, Config.SCENE_INTRO + climb + (roll.interlude or 0) + roll.reveal + Config.RESULT_HOLD
end

-- Two significant figures, so prices read like prices.
local function nice(value: number): number
	local step = 10 ^ math.max(0, math.floor(math.log10(value)) - 1)
	return math.ceil(value / step) * step
end

-- 0:05 The Overload ------------------------------------------------------------------------------------
-- Price of the Mystery Meal in full Dinner Rushes, before rolls. Rolls double a rush on average at first and pay
-- far more once luck is upgraded, so this is roughly four dinners all the way.
Config.MysteryRuns = { { 0, 6 }, { 45, 40 } }
Config.OVERLOAD_SECONDS = 6

function Config.mysteryCost(rebirths: number): number
	return nice(Config.fullRun(rebirths) * dial(Config.MysteryRuns, rebirths))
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
-- `luck` puts it in the Luck menu as well.
export type Upgrade = { id: string, name: string, blurb: string, share: number, max: number, luck: boolean? }
Config.Upgrades = {
	{ id = "Stool", name = "Comfy Stool", blurb = "+10% Heat", share = 0.08, max = 5 },
	{ id = "Lead", name = "Extension Lead", blurb = "+10% Heat", share = 0.12, max = 5 },
	{ id = "Seasoning", name = "Seasoning", blurb = "+10% Flavour", share = 0.1, max = 5 },
	{ id = "TipJar", name = "Bigger Tip Jar", blurb = "+10% Tips", share = 0.1, max = 5 },
	{ id = "Ladle", name = "Lucky Ladle", blurb = "+25% dinner luck", share = 0.15, max = 5, luck = true },
	{ id = "Cookies", name = "Fortune Cookies", blurb = "+50% dinner luck", share = 0.6, max = 3, luck = true },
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
export type Perk = { id: string, name: string, blurb: string, costs: { number }, luck: boolean? }
Config.Perks = {
	{ id = "HeadStart", name = "Head Start", blurb = "Every dinner starts at level 5, 10, then 15", costs = { 1, 2, 3 } },
	{ id = "DeepPockets", name = "Deep Pockets", blurb = "Keep 5% of Tips through an Overload, per level", costs = { 2, 2, 2, 2 } },
	{ id = "HotLeftovers", name = "Hot Leftovers", blurb = "Offline rate from 50% to 75%", costs = { 4 } },
	{ id = "LongLeftovers", name = "Long Leftovers", blurb = "Offline limit from 8 hours to 12, then 16", costs = { 3, 3 } },
	{ id = "QuickService", name = "Quick Service", blurb = "Customers served 20% faster, per level", costs = { 2, 2, 2 } },
	{ id = "FourLeaf", name = "Four-Leaf Fork", blurb = "x1.5 dinner luck, per level", costs = { 1, 2, 3, 4, 5, 6, 7, 8 }, luck = true },
	{ id = "LuckyFork", name = "Lucky Fork", blurb = "+10% luck on spins and dinners, per level", costs = { 1, 1, 1, 1, 1 }, luck = true },
	{ id = "FourthBuddy", name = "Fourth Buddy", blurb = "One more Food Buddy slot", costs = { 8 } },
} :: { Perk }
Config.PerkById = {} :: { [string]: Perk }
for _, perk in Config.Perks do
	Config.PerkById[perk.id] = perk
end

-- Where every dinner starts.
function Config.startLevel(data: Data): number
	return math.max(1, data.Perks.HeadStart * 5)
end

-- Dinners that finish while a player is away are sold as leftovers, each for this share of a full Dinner Rush.
Config.LEFTOVER_VALUE = 0.05
function Config.offlineSeconds(data: Data, away: number): number
	local limit = (8 + 4 * data.Perks.LongLeftovers) * 3600
	return math.clamp(away, 0, limit) * (0.5 + 0.25 * data.Perks.HotLeftovers)
end

-- 0:07 The map ------------------------------------------------------------------------------------------------
-- One small restaurant with the front door in the middle of the +Z wall. The Dinner Rush counter stands in the
-- middle, kitchens line the side walls, and the Overload is against the back wall.
Config.FLOOR_Y = 1
Config.ROOM = Vector3.new(54, 17, 52) -- width, height and depth on the inside
Config.DOOR = CFrame.new(0, Config.FLOOR_Y, Config.ROOM.Z / 2 - 1.5)

-- Everything else is described in its own space: floor centre at the origin, open front towards -Z.
export type Room = { name: string, cframe: CFrame, size: Vector3 }
local ABOUT_FACE = CFrame.Angles(0, math.pi, 0)

-- One kitchen per player, four on each side. The first ones are nearest the door.
-- Set the place's max players to match.
Config.KITCHEN_COUNT = 8
Config.KITCHEN_SIZE = Vector3.new(11.4, 12, 10)
function Config.kitchenCFrame(index: number): CFrame
	local side = if index % 2 == 1 then -1 else 1
	local row = Config.KITCHEN_COUNT / 2 - (index - 1) // 2 - 0.5
	return CFrame.new(side * (Config.ROOM.X - Config.KITCHEN_SIZE.Z) / 2, Config.FLOOR_Y, 0.4 - Config.ROOM.Z / 2 + row * Config.KITCHEN_SIZE.X)
		* CFrame.Angles(0, side * math.pi / 2, 0)
end
Config.STATION = CFrame.new(-1.75, 0, 2.55) -- the microwave, in kitchen space, with room for furniture beside it
Config.STAND = CFrame.new(0, 0, -4.6) * ABOUT_FACE -- in station space, facing the microwave
Config.LEAVE_DISTANCE = 4.5

-- The counter. Cooks stand behind it, customers queue up in front.
Config.Diner = { name = "Dinner Rush", cframe = CFrame.new(0, Config.FLOOR_Y, 0) * ABOUT_FACE, size = Vector3.new(22, 12, 26) } :: Room
Config.SERVE_CENTRE = Vector3.new(0, 0, 8.9)
Config.SERVE_SIZE = Vector3.new(16.8, 0.2, 7)
Config.COUNTER_Z = 4
Config.COUNTER_TOP = 3.5
-- Each cook has their own spot behind the counter, from the middle outwards.
function Config.serveStand(kitchen: number): CFrame
	local side = if kitchen % 2 == 1 then -1 else 1
	return Config.Diner.cframe * CFrame.new(Config.SERVE_CENTRE + Vector3.new(side * ((kitchen - 1) // 2 + 0.5) * 1.9, 0, 0))
end

Config.Chamber = { name = "Overload", cframe = CFrame.new(0, Config.FLOOR_Y, -19.5) * ABOUT_FACE, size = Vector3.new(19, 16, 13) } :: Room
Config.OVERLOAD_MICROWAVE = CFrame.new(0, 2, 2.6) -- chamber space
Config.OVERLOAD_SCALE = 1.5
Config.OVERLOAD_DIAL = CFrame.new(3.4, 0, -2.9)
Config.MEAL_PAD = CFrame.new(-6, 0, -2.9)
Config.OVERLOAD_STAND = Config.Chamber.cframe * CFrame.new(3.4, 0, -5) * ABOUT_FACE

-- The vending machine and the spice rack, either side of the front door.
Config.SpinCorner = {
	Buddy = CFrame.new(-7.7, Config.FLOOR_Y, Config.ROOM.Z / 2 - 1.8),
	Aroma = CFrame.new(7.7, Config.FLOOR_Y, Config.ROOM.Z / 2 - 1.6),
} :: { [string]: CFrame }

return Config
