-- Plays the game in Studio through the same prompts and requests a player uses. Four parts, run side by
-- side by run-playtest.ps1: "loop" is one whole rebirth, "extras" is everything around it, "rolls" is the
-- odds and every cutscene, and "look" only takes pictures of the restaurant.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Config = require(ReplicatedStorage.Shared.Config)
local firstLevels = Config.heatForLevel(0, 5) / Config.BASE_HEAT
local firstServe = (Config.heatToDone(0, 1) - Config.heatToDone(0, Config.FIRST_SERVE_LEVEL)) / Config.BASE_HEAT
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
	check("first dinner is ready to serve within 30 s", firstServe < 30, firstServe)
	local quick = { Perks = { QuickService = 0 } }
	check("rush speeds up, then holds at the maximum", Config.serveSeconds(quick, 20) < Config.serveSeconds(quick, 1) and near(Config.serveSeconds(quick, 500) * Config.RUSH_MAX_SPEED, Config.SERVE_SECONDS))
	check("book: merging finds plain, Golden and Burnt", Config.bookCount(save) == 3 and near(Config.bookBoost(save), 1.06), Config.bookCount(save))
	check("surge grows with waiting cooks", near(Config.surgeMult(0), 2) and near(Config.surgeMult(1), 2) and near(Config.surgeMult(8), 2.7))
	check("two friends are +20%", near(Config.friendBoost(2), 1.2))
	check("Golden is worth double", near(Config.itemValue("Buddy", "1-2-2"), 0.4))
end

-- The odds on the menu board have to be the odds players get.
if part == "rolls" then
	local random = Random.new()
	for _, luck in { 1, 7.5 } do
		local counts, total = table.create(#Config.Rolls, 0), 2000000
		for _ = 1, total do
			for tier = 2, Config.rollTier(Config.roll(random:NextNumber(), luck)) do
				counts[tier] += 1
			end
		end
		for tier = 2, 5 do
			local roll = Config.Rolls[tier]
			local expected = math.min(1, luck / roll.odds) * total
			check(string.format("luck x%g: %s is 1 in %d", luck, roll.name, roll.odds), math.abs(counts[tier] - expected) <= 5 * math.sqrt(expected) + 1, string.format("%d of %d, expected %d", counts[tier], total, expected))
		end
	end
	local fresh = { Rebirths = 0, RushDone = true, Perks = { LuckyFork = 0, FourLeaf = 0 }, Upgrades = { Ladle = 0, Cookies = 0 } }
	check("luck grows from x1 to x50 as dinner cooks", near(Config.dinnerLuck(fresh, 1), 1) and near(Config.dinnerLuck(fresh, 25), 50))
	fresh.RushDone = false
	check("beginner's luck is x4 on top", near(Config.dinnerLuck(fresh, 1), 4))
	fresh.RushDone, fresh.Upgrades, fresh.Perks = true, { Ladle = 5, Cookies = 3 }, { LuckyFork = 5, FourLeaf = 5 }
	check("luck upgrades multiply", near(Config.dinnerLuck(fresh, 1), 2.25 * 2.5 * 1.5 * 1.5 ^ 5), Config.dinnerLuck(fresh, 1))
	for _, rebirths in { 0, 7, 45 } do
		local sum = 0
		for level = 1, Config.levelCap(rebirths) - 1 do
			sum += Config.heatForLevel(rebirths, level)
		end
		check("levels add up to one dinner at " .. rebirths, near(sum, Config.heatToDone(rebirths, 1)))
	end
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
	player:SetAttribute(({ music = "TestMusic", steps = "TestSteps", sounds = "TestSounds", heard = "TestHeard", prompt = "TestPrompt", scene = "TestScene", stings = "TestStings", carry = "TestCarry", moment = "TestMoment", dot = "TestDot", phone = "TestPhone" })[what], value)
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
	-- A dinner slow enough that the moments all fit in.
	Config.DinnerHeat[1][2] = 1e5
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
	Config.DinnerHeat[1][2] = 10
	local station = workspace.Diner.Stations[tostring(mine)]
	check("max level can serve a secret dinner", waitFor(30, function() return (station:GetAttribute("Secret") or 0) > 0 end), Config.Secrets[station:GetAttribute("Secret")])
	check("a secret dinner pays a Fork", get("Forks") == 1, get("Forks"))
	shot("secret", 0.3)
	-- A cooked dinner is in your hands until the counter takes it.
	Config.roll = function() return 7 end
	move(CFrame.new(0, Config.FLOOR_Y, 14) * CFrame.Angles(0, math.pi, 0))
	tell("view", Vector3.new(4, 6, 23), Vector3.new(0, 3.5, 14), 60)
	player:SetAttribute("TestCarry", nil)
	tell("report", "carry")
	check("a cooked dinner is carried", waitFor(3, function() return get("TestCarry") ~= nil end) and get("TestCarry") == true)
	shot("carry")
	tell("unview")
	move(Config.serveStand(4))
	tell("prompt", "Serve")
	check("serving a secret dinner", waitFor(3, function() return get("Serving") and get("Secret") > 0 end))
	shot("secretrush", 5)
	move(CFrame.new(0, Config.FLOOR_Y, 14))
	check("walking off ends the run, and the dinner is gone", waitFor(2, function() return not get("Serving") end) and get("Level") == 1 and get("Tips") > 0, get("Tips"))
	shot("walkedoff", 0.2)

	-- Auto-Serve: every finished dinner goes out by itself and the next one starts.
	Config.SECRET_CHANCE = 0
	Config.FREE_AUTO_SERVE_REBIRTH = 0
	Config.DinnerHeat[1][2] = 60
	move(atMicrowave(mine))
	tell("prompt", tostring(mine))
	waitFor(3, function() return get("Waiting") end)
	local earned = get("Tips")
	check("Auto-Serve pays while you wait", waitFor(30, function() return get("Tips") > earned end) and get("Waiting") and not get("Serving"))
	check("Auto-Serve starts the next dinner from scratch", get("Level") < 25, get("Level"))
	Config.roll = function() return 34567 end
	waitFor(20, function() return get("BestRoll") == 34567 end)
	shot("autoscene", 3)
	Config.roll = function() return 7 end
	Config.FREE_AUTO_SERVE_REBIRTH = math.huge
	task.wait(4)

	tell("book")
	shot("book")
	tell("book", 2000)
	shot("booksecrets")
	tell("close")
	check("leaderboard lists this server", workspace.Diner.Restaurant.Leaderboard:FindFirstChildWhichIsA("SurfaceGui") ~= nil)
	tell("board")
	shot("board", 2.5)
	local posters = {}
	for _, face in game:GetService("CollectionService"):GetTagged("Poster") do
		posters[face:GetAttribute("Poster")] = true
	end
	check("every motivational poster hangs somewhere", #posters == #require(ReplicatedStorage.Shared.Posters), #posters)
	finish()
	return
end

if part == "look" then
	task.wait(4)
	local count = 0
	for _, thing in workspace:GetDescendants() do
		count += if thing:IsA("BasePart") then 1 else 0
	end
	check("the restaurant stays light enough for phones", count < 3500, count .. " parts")
	shot("arrive")
	local fakes = {}
	for index = 1, 8 do
		local station = workspace.Diner.Stations[tostring(index)]
		fakes[index] = { index = index, cframe = Config.kitchenCFrame(index), home = CFrame.new(), owner = nil, shell = workspace.Diner.Kitchens["Kitchen" .. index], station = station, prompt = station:FindFirstChildWhichIsA("ProximityPrompt", true) }
	end
	for name, view in {
		entrance = { Vector3.new(0, 9.5, 24.5), Vector3.new(0, 5, -8), 80 },
		westrow = { Vector3.new(6, 9, 1), Vector3.new(-25, 5, -2), 85 },
		eastrow = { Vector3.new(-6, 9, 1), Vector3.new(25, 5, -2), 85 },
		booths = { Vector3.new(2, 8, 9), Vector3.new(-19, 4.5, 27), 75 },
		door = { Vector3.new(0, 8, 4), Vector3.new(0, 6.5, 28), 75 },
		overloadstage = { Vector3.new(0, 10, -7), Vector3.new(0, 6.5, -27), 80 },
		backleft = { Vector3.new(2, 8, -13), Vector3.new(-16, 6, -28), 70 },
		backright = { Vector3.new(-2, 8, -13), Vector3.new(16, 6, -28), 70 },
		corner = { Vector3.new(16, 15.5, 23), Vector3.new(-8, 1, -8), 85 },
		counterview = { Vector3.new(0, 11.2, -18.9), Vector3.new(0, 5, -8.9), 70 },
	} do
		tell("view", view[1], view[2], view[3])
		shot(name, 0.8)
	end
	for index = 1, 8 do
		World.setKitchen(fakes[index], index, "Test")
	end
	tell("view", Vector3.new(0, 9.5, 24.5), Vector3.new(0, 5, -8), 85)
	shot("full", 1.2)
	for index = 1, 10 do
		if index > 8 then
			World.setKitchen(fakes[index - 8], index, "Test")
		end
		tell("theme", (index - 1) % 8 + 1)
		shot("theme" .. index, 0.7)
	end
	finish()
	return
end

if part == "rolls" then
	task.wait(4)
	-- Something nicer than peas for the pictures
	move(atMicrowave(mine))
	tell("prompt", tostring(mine))
	waitFor(30, function() return get("Level") == 25 end)
	tell("view", Vector3.new(0, 9, 12), Vector3.new(0, 14, -5), 70)
	shot("menuboard", 1)
	for _, roll in { 140, 1204, 23456, 345678, 4567890, 23456789 } do
		player:SetAttribute("TestScene", nil)
		tell("scene", roll)
		check("cutscene for 1 in " .. roll, waitFor(60, function() return get("TestScene") ~= nil end) and get("TestScene") == true)
	end
	finish()
	return
end

check("it starts as a Student Flat", kitchenSign(mine):find("Student Flat") ~= nil, kitchenSign(mine))
check("spare kitchens are closed", kitchenSign(mine % 8 + 1) == "Empty Kitchen")
task.wait(4)
check("player starts inside the front door", (player.Character:GetPivot().Position - Config.DOOR.Position).Magnitude < 14)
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
move(Config.OVERLOAD_STAND)
check("walking away frees the microwave", waitFor(2, function() return not get("Waiting") end))
tell("prompt", "Overload")
task.wait(2)
check("Overload refused without the meal", not get("Overloading") and get("Rebirths") == 0)

-- A dull roll, so the run pays exactly what Config says. It must happen once per dinner, as serving starts.
local rolls, luckyNumber = 0, 7
Config.roll = function()
	rolls += 1
	return luckyNumber
end
move(Config.serveStand(mine))
task.wait(1)
check("standing at the counter does not serve or roll by itself", not get("Serving") and rolls == 0 and get("Level") == 25)
tell("prompt", "Serve")
check("the counter's prompt starts a run", waitFor(3, function() return get("Serving") end))
check("the dinner leaves the microwave as serving starts", get("Level") == 1 and get("Heat") == 0 and get("Dish") == 25, get("Level") .. " cooking, " .. get("Dish") .. " served")
check("it rolls once, before the first customer", rolls == 1 and get("Tips") == 0, rolls)
check("beginner's luck shows", near(get("Luck"), 200), get("Luck"))
shot("rolling", 0.7)
shot("rush", 1)
check("run ends at a picky customer", waitFor(30, function() return get("RunOver") end))
check("still only one roll at the end of the rush", rolls == 1, rolls)
check("a full run pays what Config says", near(get("Tips"), realRunTips), string.format("%.1f Tips, %d customers", get("Tips"), realRunCustomers))
check("the dinner is gone", get("Level") == 1 and get("Dish") == 1)
shot("runover", 0.2)

tell("act")
check("Cook Another goes back to the microwave", waitFor(3, function() return get("Waiting") end) and (player.Character:GetPivot().Position - (Config.kitchenCFrame(mine) * Config.STATION).Position).Magnitude < 8)
shot("cookagain", 0.4)
check("the next dinner cooks from scratch", waitFor(30, function() return get("Level") == 25 end))
check("a cooked dinner is x50 lucky", near(get("Luck"), 50), get("Luck"))
tell("request", "Upgrade", "Ladle")
check("Lucky Ladle: +25% luck", waitFor(2, function() return near(get("Luck"), 62.5) end), get("Luck"))
tell("open", "Luck")
shot("luck")
tell("close")
shot("serveit", 0.5)

-- A big roll: a cutscene, then the whole rush is golden.
local before = get("Tips")
rolls, luckyNumber = 0, 1204
tell("act")
check("Serve It goes to the counter and starts", waitFor(3, function() return get("Serving") end))
check("a big roll holds the customers for its cutscene", not waitFor(3, function() return get("Tips") > before end))
print("[PLAYTEST] SHOT livescene")
check("then the customers come", waitFor(6, function() return get("Tips") > before end))
shot("golden", 2)
check("every Tip of the dinner is multiplied", waitFor(30, function() return get("RunOver") end) and near(get("Tips") - before, realRunTips * 5), get("Tips") - before)
check("and it rolled only once", rolls == 1, rolls)
check("best roll is remembered", get("BestRoll") == 1204 and player.leaderstats["Best Roll"].Value == 1204)
shot("bigrunover", 0.2)

-- Skipping the scene lets the run go on at once.
tell("act")
waitFor(30, function() return get("Level") == 25 end)
before = get("Tips")
tell("act")
waitFor(3, function() return get("Serving") end)
task.wait(0.8)
tell("skip")
check("a cutscene can be skipped", waitFor(1.5, function() return get("Tips") > before end))
waitFor(30, function() return get("RunOver") end)
luckyNumber = 7

before = get("Tips")
tell("request", "Upgrade", "Stool")
check("stool: +10% Heat for Tips", waitFor(2, function() return near(get("HeatRate"), 11) end) and get("Tips") < before, get("HeatRate"))
tell("open", "Upgrades")
shot("upgrades")

move(Config.SpinCorner.Buddy * CFrame.new(0, 0, -5) * CFrame.Angles(0, math.pi, 0))
tell("prompt", "Spin")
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
move(CFrame.new(0, Config.FLOOR_Y, 14) * CFrame.Angles(0, math.pi, 0))
shot("followers", 1.5)

move(Config.Chamber.cframe * Config.MEAL_PAD * CFrame.new(0, 0, -3.4) * CFrame.Angles(0, math.pi, 0))
tell("prompt", "BuyMeal")
check("Mystery Meal bought with Tips", waitFor(3, function() return get("HasMeal") end))
local equipped = get("Equipped")
local boost = get("HeatRate") / 11
move(Config.OVERLOAD_STAND)
tell("prompt", "Overload")
task.wait(2)
check("Overload also needs a finished dinner", not get("Overloading") and get("Rebirths") == 0)
move(atMicrowave(mine))
tell("prompt", tostring(mine))
waitFor(30, function() return get("Level") == 25 end)
shot("overloadit", 0.5)
tell("act")
task.wait(1)
check("Overload It goes to the chamber", (player.Character:GetPivot().Position - Config.OVERLOAD_STAND.Position).Magnitude < 5 and get("Level") == 25)
shot("chamber", 0.2)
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

-- Head Start: at once for the dinner that is cooking, and for every one after it
Config.PerkById.HeadStart.costs = { 1, 0, 0 }
tell("request", "Perk", "HeadStart")
check("Head Start 1: this dinner jumps to level 5", waitFor(2, function() return get("Forks") == 0 and get("Level") == 5 end), get("Level"))
task.wait(0.3)
tell("request", "Perk", "HeadStart")
check("Head Start 2: level 10", waitFor(2, function() return get("Level") == 10 end), get("Level"))
task.wait(0.3)
tell("request", "Perk", "HeadStart")
check("Head Start 3: level 15", waitFor(2, function() return get("Level") == 15 end), get("Level"))
move(Config.serveStand(mine))
tell("prompt", "Serve")
check("the next dinner starts at level 15 too", waitFor(3, function() return get("Serving") and get("Dish") == 15 end) and get("Level") == 15, get("Level"))
waitFor(30, function() return get("RunOver") end)
check("and still does after the rush", get("Level") == 15, get("Level"))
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
