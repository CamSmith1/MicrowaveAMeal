-- Plays the game in Studio through the same prompts and requests a player uses. Two parts, run side by
-- side by run-playtest.ps1: "loop" is one whole rebirth, "extras" is everything around it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Config = require(ReplicatedStorage.Shared.Config)
local firstLevels = Config.heatForLevel(0, 5) / Config.BASE_HEAT
local realRunTips, realRunCustomers = Config.fullRun(0)
require(ReplicatedStorage.FastForward)(Config)

local part = workspace:GetAttribute("PlaytestPart")
local failures = 0
local function check(name, ok, detail)
	if not ok then
		failures += 1
	end
	print(string.format("[PLAYTEST] %s %s %s", if ok then "PASS" else "FAIL", name, tostring(detail == nil and "" or detail)))
end
local function waitFor(seconds, condition)
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		if condition() then
			return true
		end
		task.wait(0.05)
	end
	return false
end
local function near(a, b)
	return math.abs(a - b) <= math.max(0.02, math.abs(b) * 0.001)
end
local function shot(name, settle)
	task.wait(settle or 0.5)
	print("[PLAYTEST] SHOT " .. name)
	task.wait(2.5)
end

-- Rules that need many spins, tested directly ---------------------------------------------------
if part == "loop" then
	local Spins = require(ServerScriptService.Server.Spins)
	local function blank()
		return { Buddies = {}, Aromas = {}, Equipped = {}, Aroma = "", Pity = {}, Found = {}, Secrets = {}, Perks = { LuckyFork = 0, FourthBuddy = 0 } }
	end
	local save, dry, worst, counts, total = blank(), 0, 0, table.create(6, 0), 60000
	for _ = 1, total do
		local _, rarity = Spins.roll(save, "Buddy", 1)
		counts[rarity] += 1
		dry = if rarity >= 4 then 0 else dry + 1
		worst = math.max(worst, dry)
	end
	check("first five levels under 10 s each", firstLevels < 10, firstLevels)
	check("offline: half rate, 8 hour limit", Config.offlineSeconds({ Perks = { LongLeftovers = 0, HotLeftovers = 0 } }, 1e6) == 8 * 3600 * 0.5)
	check("pity: never 50 dry spins", worst <= 49, worst)
	check("odds: about 60% Common", math.abs(counts[1] / total - 0.6) < 0.02, counts[1] / total)
	local sum = 0
	for _, chance in Config.odds(1.5) do
		sum += chance
	end
	check("luck keeps odds at 100%", near(sum, 100))
	save = blank()
	save.Buddies = { ["1-2-1"] = 3, ["1-3-1"] = 1, ["1-4-1"] = 1 }
	for _, key in { "1-2-1", "1-3-1", "1-4-1" } do
		Spins.equipBuddy(save, key)
	end
	check("worked example: buddies x2.7", near(Config.buddyBoost(save), 2.7), Config.buddyBoost(save))
	save.Aroma = "1-3-1"
	check("worked example: x3.24 together", near(Config.buddyBoost(save) * Config.aromaBoost(save), 3.24))
	check("fourth buddy refused", Spins.equipBuddy(save, "1-2-1") ~= nil)
	Spins.merge(save, "1-2-1")
	check("three merge into a Golden, still equipped", save.Buddies["1-2-2"] == 1 and save.Buddies["1-2-1"] == nil and table.find(save.Equipped, "1-2-2") ~= nil)
	save = blank()
	save.Buddies = { ["1-1-1"] = 12, ["1-4-1"] = 5 }
	Spins.equipBest(save, "Buddy")
	local bestBefore = Config.buddyBoost(save)
	check("Equip Best wears the three Epics", near(bestBefore, 4), bestBefore)
	check("Merge All merges only spares", Spins.mergeAll(save) == 5 and save.Buddies["1-4-1"] == 5 and save.Buddies["1-1-3"] == 1, save.Buddies["1-1-3"])
	check("Merge All never lowers Heat", Config.buddyBoost(save) >= bestBefore)
	local day = { Daily = { Day = 0, Streak = 0 } }
	local ready, which = Config.dailyState(day, 100)
	check("daily: first claim is day 1", ready and which == 1)
	day.Daily = { Day = 99, Streak = 7 }
	ready, which = Config.dailyState(day, 100)
	check("daily: day 7 wraps to day 1", ready and which == 1)
	day.Daily = { Day = 99, Streak = 3 }
	ready, which = Config.dailyState(day, 100)
	check("daily: next day continues", ready and which == 4)
	day.Daily = { Day = 97, Streak = 3 }
	ready, which = Config.dailyState(day, 100)
	check("daily: a missed day starts over", ready and which == 1)
	check("daily: once a day", not (Config.dailyState({ Daily = { Day = 100, Streak = 3 } }, 100)))
	local quick = { Perks = { QuickService = 0 } }
	check("rush speeds up, then holds at the maximum", Config.serveSeconds(quick, 20) < Config.serveSeconds(quick, 1) and near(Config.serveSeconds(quick, 500) * Config.RUSH_MAX_SPEED, Config.SERVE_SECONDS))
	check("book: merging finds plain, Golden and Burnt", Config.bookCount(save) == 3 and near(Config.bookBoost(save), 1.06), Config.bookCount(save))
	check("surge grows with waiting cooks", near(Config.surgeMult(0), 2) and near(Config.surgeMult(1), 2) and near(Config.surgeMult(8), 2.7))
	check("two friends are +20%", near(Config.friendBoost(2), 1.2))
	check("Golden is worth double", near(Config.itemValue("Buddy", "1-2-2"), 0.4))
end

local player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
local function get(name)
	return player:GetAttribute(name)
end
local command = Instance.new("RemoteEvent")
command.Name = "PlaytestCommand"
command.Parent = ReplicatedStorage
local report = Instance.new("RemoteEvent")
report.Name = "PlaytestReport"
report.Parent = ReplicatedStorage
report.OnServerEvent:Connect(function(_, what, value)
	player:SetAttribute(({ music = "TestMusic", steps = "TestSteps", sounds = "TestSounds", heard = "TestHeard", prompt = "TestPrompt", moment = "TestMoment", dot = "TestDot", phone = "TestPhone" })[what], value)
end)
local function tell(...)
	command:FireClient(player, ...)
end
local function move(cframe)
	player.Character:PivotTo(cframe * CFrame.new(0, 3.2, 0))
	task.wait(0.6)
end
local World = require(ServerScriptService.Server.World)
local function atMicrowave(index)
	return Config.kitchenCFrame(index) * Config.STATION * CFrame.new(0, 0, -5) * CFrame.Angles(0, math.pi, 0)
end
local function kitchenSign(index)
	return workspace.Diner.Kitchens["Kitchen" .. index].Sign:FindFirstChildWhichIsA("TextLabel", true).Text
end

check("save loads", waitFor(20, function() return get("Level") ~= nil and player.Character ~= nil end))
check("player gets their own kitchen", waitFor(3, function() return get("Kitchen") ~= nil end), get("Kitchen"))
local mine = get("Kitchen")
local function finish()
	print("[PLAYTEST] DONE failures=" .. failures)
	task.wait(1)
	game:GetService("StudioTestService"):EndTest(failures)
end

if part == "extras" then
	check("friend lookup answers", (pcall(player.IsFriendsWithAsync, player, 1)))
	task.wait(3.5)
	tell("phone", true)
	check("phone buttons stay clear of the thumbstick", waitFor(4, function() return get("TestPhone") ~= nil end) and tonumber(get("TestPhone"):match("^%d+")) < 160 and tonumber(get("TestPhone"):match("%d+$")) < 160, get("TestPhone"))
	shot("phone")
	tell("phone", false)
	-- Levels slow enough that the moments all fit in.
	Config.LEVEL_GROWTH = 3
	Config.SECRET_CHANCE = 1
	move(atMicrowave(mine))
	tell("prompt", tostring(mine))
	check("waiting", waitFor(3, function() return get("Waiting") end))
	local calm = get("HeatRate")
	workspace:SetAttribute("NextSurgeAt", workspace:GetServerTimeNow())
	check("Power Surge doubles Heat", waitFor(2, function() return near(get("HeatRate"), calm * 2) end), get("HeatRate"))
	shot("surge")
	workspace:SetAttribute("SurgeEndsAt", workspace:GetServerTimeNow())
	check("Power Surge ends and the next is booked", waitFor(2, function() return near(get("HeatRate"), calm) end) and workspace:GetAttribute("NextSurgeAt") - workspace:GetServerTimeNow() > Config.SURGE_EVERY - 5)
	for _, kind in Config.MomentKinds do
		Config.MomentKinds = { kind } -- ask for each in turn
		player:SetAttribute("TestMoment", nil)
		tell("moment", kind)
		check(kind .. " while waiting pays Heat", waitFor(16, function() return get("TestMoment") ~= nil end) and tonumber(get("TestMoment"):match("%d+$")) > 0, get("TestMoment"))
	end
	Config.LEVEL_GROWTH = 1
	local station = workspace.Diner.Stations[tostring(mine)]
	check("max level can serve a secret dinner", waitFor(30, function() return (station:GetAttribute("Secret") or 0) > 0 end), Config.Secrets[station:GetAttribute("Secret")])
	check("a secret dinner pays a Fork", get("Forks") == 1, get("Forks"))
	shot("secret", 0.3)
	tell("book")
	shot("book")
	tell("book", 2000)
	shot("booksecrets")
	tell("close")
	check("leaderboard lists this server", workspace.Diner.FoodCourt.Leaderboard:FindFirstChildWhichIsA("SurfaceGui") ~= nil)
	tell("board")
	shot("board", 2.5)
	-- Dress the kitchens as every theme for a look at each one.
	local fakes = {}
	for index = 1, 8 do
		fakes[index] = { index = index, cframe = Config.kitchenCFrame(index), home = CFrame.new(), owner = nil }
		local folder = workspace.Diner.Kitchens["Kitchen" .. index]
		fakes[index].shell = folder
		fakes[index].station = workspace.Diner.Stations[tostring(index)]
		fakes[index].prompt = fakes[index].station:FindFirstChildWhichIsA("ProximityPrompt", true)
		World.setKitchen(fakes[index], index, "Test")
	end
	for index = 1, 10 do
		if index > 8 then
			World.setKitchen(fakes[index - 8], index, "Test")
		end
		tell("theme", (index - 1) % 8 + 1)
		task.wait(1)
		print("[PLAYTEST] SHOT theme" .. index)
		task.wait(1.6)
	end
	tell("hall")
	shot("hall", 1.5)
	tell("view", Vector3.new(0, 13, -34), Vector3.new(0, 6, 14), 80)
	shot("square", 1.5)
	tell("view", Vector3.new(-52, 9, -30), Vector3.new(-78, 6, -6), 80)
	shot("diner", 1)
	tell("view", Vector3.new(6, 9, -4), Vector3.new(-2, 13, -40), 85)
	shot("statue", 1)
	tell("poster", 1)
	shot("poster", 1)
	tell("poster", 18)
	shot("dinerposter", 1)
	tell("view", Vector3.new(-104, 12, 20), Vector3.new(-100, 8, -40), 85)
	shot("westend", 1)
	local posters = {}
	for _, face in game:GetService("CollectionService"):GetTagged("Poster") do
		posters[face:GetAttribute("Poster")] = true
	end
	check("every motivational poster hangs somewhere", #posters == #require(ReplicatedStorage.Shared.Posters), #posters)
	tell("map")
	shot("map", 1.5)
	tell("gallery")
	shot("gallery", 1.5)
	finish()
	return
end

check("it starts as a Student Flat", kitchenSign(mine):find("Student Flat") ~= nil, kitchenSign(mine))
check("spare kitchens are closed", kitchenSign(mine % 8 + 1) == "Empty Kitchen")
task.wait(4)
check("player starts outside their kitchen", (player.Character:GetPivot().Position - Config.kitchenCFrame(mine).Position).Magnitude < 26)
shot("spawn")
tell("report", "sounds")
waitFor(12, function() return player:GetAttribute("TestSounds") ~= nil end)
check("every sound effect loads", player:GetAttribute("TestSounds") == "", player:GetAttribute("TestSounds"))
local function musicState()
	player:SetAttribute("TestMusic", nil)
	tell("report", "music")
	waitFor(2, function() return player:GetAttribute("TestMusic") ~= nil end)
	return player:GetAttribute("TestMusic")
end
local first = musicState()
print("[PLAYTEST] music on at start:", first)
tell("request", "Music")
task.wait(2.5)
local second = musicState()
tell("request", "Music")
task.wait(2.5)
check("music switches both ways", second == not first and musicState() == first)
tell("walk")
task.wait(3)
check("footsteps play while walking", (player:GetAttribute("TestSteps") or 0) >= 4, player:GetAttribute("TestSteps"))
check("starts at level 1 with no Heat", get("Level") == 1 and get("Heat") == 0 and not get("Waiting"))

move(atMicrowave(mine))
tell("listen", mine)
shot("prompt")
tell("report", "prompt")
task.wait(0.4)
check("our interact button shows", player:GetAttribute("TestPrompt") == true)
tell("prompt", tostring(mine))
check("prompt starts waiting", waitFor(3, function() return get("Waiting") end))
check("base Heat is 10/s", near(get("HeatRate"), 10), get("HeatRate"))
check("Flavour is 10 x level", near(get("Flavour"), 10 * get("Level")), get("Flavour"))
shot("waiting", 0.3)
check("Heat becomes levels up to 25", waitFor(30, function() return get("Level") == 25 end), get("Level"))
check("Heat stops at the cap", get("Heat") == 0)
task.wait(1)
tell("report", "heard")
task.wait(0.5)
local heard = player:GetAttribute("TestHeard") or ""
for _, name in { "door", "key", "hum", "sizzle", "popping", "ding", "done" } do
	check("microwave plays " .. name, heard:find(name) ~= nil)
end
shot("done")
move(Config.Chamber.cframe * CFrame.new(3.5, 0, -1.5) * CFrame.Angles(0, math.pi, 0))
check("walking away frees the microwave", waitFor(2, function() return not get("Waiting") end))
tell("prompt", "Overload")
task.wait(2)
check("Overload refused without the meal", not get("Overloading") and get("Rebirths") == 0)

move(Config.Diner.cframe * CFrame.new(Config.SERVE_CENTRE))
check("counter starts a run", waitFor(3, function() return get("Serving") end))
shot("rush", 3)
check("run ends at a picky customer", waitFor(30, function() return get("RunOver") end))
check("a full run pays what Config says", near(get("Tips"), realRunTips), string.format("%.1f Tips, %d customers", get("Tips"), realRunCustomers))
shot("runover", 0.2)
local before = get("Tips")
tell("request", "GoAgain")
check("can go again straight away", waitFor(3, function() return get("Serving") end))
check("second run also pays", waitFor(30, function() return get("RunOver") end) and near(get("Tips"), before * 2))

before = get("Tips")
tell("request", "Upgrade", "Stool")
check("stool: +10% Heat for Tips", waitFor(2, function() return near(get("HeatRate"), 11) end) and get("Tips") < before, get("HeatRate"))
tell("open", "Upgrades")
shot("upgrades")

move(Config.machineBay(1) * CFrame.new(0, 0, -5) * CFrame.Angles(0, math.pi, 0))
tell("spinscreen")
for _ = 1, 8 do
	tell("request", "Spin", "Buddy", 1)
	task.wait(0.3)
end
tell("request", "Spin", "Aroma", 1)
task.wait(0.4)
local beforeBulk = get("Tips")
tell("request", "Spin", "Buddy", 1, 10)
check("ten spins cost ten times as much", waitFor(2, function() return near(get("Tips"), beforeBulk - 10 * Config.Machines[1].cost) end), beforeBulk - get("Tips"))
task.wait(0.4)
beforeBulk = get("Tips")
tell("autospin")
check("auto-spin keeps spinning", waitFor(5, function() return get("Tips") <= beforeBulk - 40 * Config.Machines[1].cost / 2 end), beforeBulk - get("Tips"))
tell("autospin")
task.wait(0.8)
beforeBulk = get("Tips")
task.wait(1.5)
check("auto-spin stops when told", near(get("Tips"), beforeBulk))
tell("request", "Spin", "Buddy", 2)
shot("spin")
tell("equipall")
check("buddies and aroma boost Heat", waitFor(4, function() return get("Equipped") ~= "" and get("Aroma") ~= "" and get("HeatRate") > 11.5 end), get("Equipped") .. " / " .. get("Aroma") .. " = " .. get("HeatRate"))
task.wait(2)
tell("open", "Buddies")
shot("buddies")
tell("close")
move(CFrame.new(0, Config.FLOOR_Y, -28) * CFrame.Angles(0, math.pi, 0))
shot("followers", 1.5)

move(Config.Chamber.cframe * CFrame.new(-10, 0, -8) * CFrame.Angles(0, math.pi, 0))
tell("prompt", "BuyMeal")
check("Mystery Meal bought with Tips", waitFor(3, function() return get("HasMeal") end))
local equipped = get("Equipped")
local boost = get("HeatRate") / 11
move(Config.Chamber.cframe * CFrame.new(3.5, 0, -3) * CFrame.Angles(0, math.pi, 0))
tell("prompt", "Overload")
check("Overload starts", waitFor(4, function() return get("Overloading") end))
shot("overload", 1.5)
check("rebirth counted", waitFor(10, function() return get("Rebirths") == 1 end), get("Rebirths"))
check("level, Tips and meal reset", get("Level") == 1 and get("Tips") == 0 and not get("HasMeal"))
check("+1 Golden Fork", get("Forks") == 1)
check("buddies kept", get("Equipped") == equipped)
check("upgrades reset, x1.1 and Family Kitchen x2", near(get("HeatRate"), 10 * 2 * 1.1 * boost), get("HeatRate"))
print("[PLAYTEST] SHOT boom")
check("kitchen turns into a Family Kitchen by itself", waitFor(8, function() return kitchenSign(mine):find("Family Kitchen") ~= nil end), kitchenSign(mine))
check("player is brought home to see it", (player.Character:GetPivot().Position - Config.kitchenCFrame(mine).Position).Magnitude < 26)
shot("makeover", 0.4)

tell("request", "Perk", "LuckyFork")
check("Fork buys a perk", waitFor(2, function() return get("Forks") == 0 end))
task.wait(0.5)
tell("dot", "Perks")
check("perk dot goes out with the last Fork", waitFor(2, function() return player:GetAttribute("TestDot") ~= nil end) and player:GetAttribute("TestDot") == false)
tell("open", "Daily")
shot("daily")
local tipsBefore = get("Tips")
tell("request", "Daily")
check("daily reward pays day 1", waitFor(2, function() return near(get("Tips") - tipsBefore, (Config.dailyReward(1, get("Rebirths")))) end), get("Tips") - tipsBefore)
tipsBefore = get("Tips")
task.wait(0.3)
tell("request", "Daily")
task.wait(0.7)
check("daily reward pays only once", near(get("Tips"), tipsBefore))
tell("open", "Perks")
shot("perks")
tell("close")
move(atMicrowave(mine))
tell("prompt", tostring(mine))
check("the same kitchen now earns double", waitFor(3, function() return get("Waiting") and get("Room") == 2 end))
shot("family")
finish()
