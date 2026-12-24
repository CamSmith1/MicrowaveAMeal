-- Plays the game in Studio through the same prompts and requests a player uses. Six parts, run by
-- run-playtest.ps1: "loop" is one whole rebirth, "extras" is everything around it, "rolls" is the odds and every
-- cutscene, "trouble" is dying, cheating and huge numbers, "duo" is two players at once, and "look" only takes
-- pictures.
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

-- Too rare to count, so look at the dice instead: they must not come in steps bigger than the rarest roll.
do
	local random, fine = Random.new(), 0
	for _ = 1, 1000 do
		if random:NextNumber() * 2 ^ 44 % 1 ~= 0 then
			fine += 1
		end
	end
	check("the dice are fine enough for 1 in 10,000,000,000", fine > 900, fine .. " of 1000")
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
	local fresh = { Rebirths = 0, Care = 0, RushDone = true, Perks = { LuckyFork = 0, FourLeaf = 0 }, Upgrades = { Ladle = 0, Cookies = 0 } }
	check("luck grows from x1 to x50 as dinner cooks", near(Config.dinnerLuck(fresh, 1), 1) and near(Config.dinnerLuck(fresh, 25), 50))
	fresh.RushDone = false
	check("beginner's luck is x4 on top", near(Config.dinnerLuck(fresh, 1), 4))
	fresh.RushDone, fresh.Care = true, 10
	check("ten moments done is +50% luck", near(Config.dinnerLuck(fresh, 1), 1.5))
	fresh.Care = 0
	check("every result stays up for a second", Config.RESULT_HOLD >= 1 and Config.ROLL_SECONDS >= Config.ROLL_CLIMB + 1)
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

-- The save itself, for setting up situations that would take weeks to play up to.
local save
local saves = {}
do
	local Saves = require(ServerScriptService.Server.Saves)
	local load = Saves.load
	Saves.load = function(who, ...)
		local profile = load(who, ...)
		save = profile and profile.Data
		saves[who] = save
		return profile
	end
end
local scriptErrors = {}
game:GetService("ScriptContext").Error:Connect(function(message)
	table.insert(scriptErrors, message)
end)

-- With streaming, a part of the restaurant can turn up long after the player.
local lateDial
if part == "trouble" then
	lateDial = workspace:WaitForChild("Diner"):WaitForChild("Overload Chamber"):WaitForChild("Dial")
	lateDial.Parent = nil
	workspace:SetAttribute("NextSurgeAt", 0) -- and they walk into a Power Surge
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
report.OnServerEvent:Connect(function(who, what, value)
	who:SetAttribute("Test" .. what:sub(1, 1):upper() .. what:sub(2), value) -- "music" ends up in TestMusic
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
	local plainLuck = get("Luck")
	for _, kind in Config.MomentKinds do
		Config.MomentKinds = { kind } -- ask for each in turn
		player:SetAttribute("TestMoment", nil)
		tell("moment", kind)
		check(kind .. " while waiting pays Heat", waitFor(16, function() return get("TestMoment") ~= nil end) and tonumber(get("TestMoment"):match("%d+$")) > 0, get("TestMoment"))
	end
	check("looking after dinner makes it luckier", get("Luck") > plainLuck * 1.4, get("Luck") / plainLuck)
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
	-- It goes out the moment it is done, so what shows is the level dropping.
	local peak = 0
	check("Auto-Serve starts the next dinner from scratch", waitFor(30, function()
		peak = math.max(peak, get("Level"))
		return peak > 15 and get("Level") < 8
	end), "from " .. peak)
	check("Auto-Serve pays while you wait", waitFor(30, function() return get("Tips") > earned end) and get("Waiting") and not get("Serving"))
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

if part == "duo" then
	local HttpService = game:GetService("HttpService")
	Config.MOMENT_GAP = { min = 1e6, max = 1e6 }
	Config.roll = function() return 7 end
	local one, two
	check("two players are in", waitFor(60, function()
		one, two = table.unpack(Players:GetPlayers())
		return two ~= nil and one:GetAttribute("Kitchen") ~= nil and two:GetAttribute("Kitchen") ~= nil and one.Character ~= nil and two.Character ~= nil
	end))
	local function ask(who, ...)
		command:FireClient(who, ...)
	end
	local function state(who)
		who:SetAttribute("TestState", nil)
		ask(who, "state")
		return if waitFor(5, function() return who:GetAttribute("TestState") ~= nil end) then HttpService:JSONDecode(who:GetAttribute("TestState")) else {}
	end
	local function fine(name, who)
		local now = state(who)
		check(name, now.hud and now.camera == "Custom" and now.subject and now.speed == 16 and not now.scene and now.effects == 0 and now.errors == 0, HttpService:JSONEncode(now))
		return now
	end
	local function go(who, cframe)
		who.Character:PivotTo(cframe * CFrame.new(0, 3.2, 0))
		task.wait(1.5)
	end
	local function has(who, name, value, seconds)
		return waitFor(seconds or 4, function() return who:GetAttribute(name) == value end)
	end
	local function done(who)
		return waitFor(40, function() return who:GetAttribute("Level") == 25 end)
	end
	local first, second = one:GetAttribute("Kitchen"), two:GetAttribute("Kitchen")
	local stations = workspace.Diner.Stations
	-- Two windows, a server and maybe a busy computer: this can take a while.
	check("both screens start", waitFor(120, function() return state(one).overload == "OVERLOAD 1" and state(two).overload == "OVERLOAD 1" end))
	task.wait(5)
	check("each has a kitchen of their own", first ~= second and kitchenSign(first):find(one.DisplayName, 1, true) ~= nil and kitchenSign(second):find(two.DisplayName, 1, true) ~= nil, kitchenSign(first) .. " / " .. kitchenSign(second))
	fine("player 1's screen", one)
	fine("player 2's screen", two)

	go(two, atMicrowave(first))
	ask(two, "steal", first)
	task.wait(1.5)
	check("nobody can use another player's microwave", not two:GetAttribute("Waiting") and stations[tostring(first)]:GetAttribute("OccupantId") == 0)
	go(one, atMicrowave(first))
	ask(one, "prompt", tostring(first))
	go(two, atMicrowave(second))
	ask(two, "prompt", tostring(second))
	check("both cook at once", has(one, "Waiting", true) and has(two, "Waiting", true))
	workspace:SetAttribute("NextSurgeAt", workspace:GetServerTimeNow())
	check("a Power Surge counts both cooks", waitFor(3, function() return near(workspace:GetAttribute("SurgeMult"), 2.1) end), workspace:GetAttribute("SurgeMult"))
	workspace:SetAttribute("SurgeEndsAt", workspace:GetServerTimeNow())
	check("both dinners get done", done(one) and done(two))

	-- One has the roll of a lifetime. The other must not notice more than the message.
	Config.roll = function() return 23456 end
	go(one, Config.serveStand(first))
	ask(one, "prompt", "Serve")
	check("player 1 serves", has(one, "Serving", true))
	Config.roll = function() return 7 end
	check("and has a cutscene", waitFor(4, function() return one:GetAttribute("TestPlaying") end))
	local other = fine("player 2 sees nothing of it", two)
	check("not even the customers", other.customers == 0 and other.tint == "ffffff", other.customers)
	go(two, Config.serveStand(second))
	ask(two, "prompt", "Serve")
	check("both serve at once", has(two, "Serving", true) and one:GetAttribute("Serving"))
	check("each from their own spot", (one.Character:GetPivot().Position - two.Character:GetPivot().Position).Magnitude > 1.5, (one.Character:GetPivot().Position - two.Character:GetPivot().Position).Magnitude)
	check("both rushes end", waitFor(60, function() return one:GetAttribute("RunOver") and two:GetAttribute("RunOver") end))
	check("the rare one paid x20", near(one:GetAttribute("Tips"), two:GetAttribute("Tips") * 20), one:GetAttribute("Tips") .. " and " .. two:GetAttribute("Tips"))

	-- One rebirths next to the other.
	saves[one].Buddies["1-4-1"], saves[one].Tips = 3, 1e6
	ask(one, "request", "EquipBest", "Buddy")
	go(one, atMicrowave(first))
	ask(one, "prompt", tostring(first))
	done(one)
	check("both screens show player 1's buddies", state(one).buddies == 3 and state(two).buddies == 3, state(two).buddies)
	saves[one].HasMeal = true
	task.wait(0.4)
	go(one, Config.OVERLOAD_STAND)
	go(two, Config.OVERLOAD_STAND * CFrame.new(3, 0, 3))
	ask(one, "prompt", "Overload")
	check("player 1 overloads", waitFor(14, function() return one:GetAttribute("Rebirths") == 1 end))
	check("player 2 does not", two:GetAttribute("Rebirths") == 0 and two:GetAttribute("Tips") > 0)
	check("only player 1's kitchen changes", waitFor(9, function() return kitchenSign(first):find("Family Kitchen") ~= nil end) and kitchenSign(second):find("Student Flat") ~= nil, kitchenSign(first) .. " / " .. kitchenSign(second))
	task.wait(4)
	fine("player 1's screen after it", one)
	fine("player 2's screen after it", two)

	-- One leaves in the middle of cooking.
	go(one, atMicrowave(first))
	ask(one, "prompt", tostring(first))
	has(one, "Waiting", true)
	one:Kick("Dinner is over.")
	check("player 1 leaves", waitFor(20, function() return #Players:GetPlayers() == 1 end), #Players:GetPlayers())
	task.wait(1.5)
	local station = stations[tostring(first)]
	check("their kitchen closes", kitchenSign(first) == "Empty Kitchen" and station:GetAttribute("OwnerId") == 0 and station:GetAttribute("OccupantId") == 0, kitchenSign(first))
	other = fine("player 2's screen after that", two)
	check("their buddies left with them", other.buddies == 0, other.buddies)
	go(two, atMicrowave(second))
	ask(two, "prompt", tostring(second))
	check("player 2 cooks on", has(two, "Waiting", true) and waitFor(15, function() return two:GetAttribute("Level") > 3 end), two:GetAttribute("Level"))
	check("no script errors on the server", #scriptErrors == 0, scriptErrors[1])
	finish()
	return
end

if part == "trouble" then
	local HttpService = game:GetService("HttpService")
	local function state()
		player:SetAttribute("TestState", nil)
		tell("state")
		return if waitFor(4, function() return get("TestState") ~= nil end) then HttpService:JSONDecode(get("TestState")) else {}
	end
	-- The screen as it should be with nothing special going on
	local function fine(name)
		local now = state()
		check(name, now.hud and now.camera == "Custom" and now.subject and now.speed == 16 and now.fov == 70 and not now.scene and now.effects == 0, HttpService:JSONEncode(now))
		return now
	end
	local function alive()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return humanoid and humanoid.Health > 0 and character:FindFirstChild("HumanoidRootPart")
	end
	local function die()
		local old = player.Character
		old.Humanoid.Health = 0
		return function()
			local back = waitFor(15, function() return player.Character ~= old and alive() end)
			task.wait(1.5)
			return back
		end
	end
	local function cook(level)
		move(atMicrowave(mine))
		tell("prompt", tostring(mine))
		return waitFor(4, function() return get("Waiting") end) and waitFor(40, function() return get("Level") >= level end)
	end
	local function serve()
		move(Config.serveStand(mine))
		tell("prompt", "Serve")
		return waitFor(4, function() return get("Serving") end)
	end
	Config.MOMENT_GAP = { min = 1e6, max = 1e6 }
	task.wait(6)
	local first = fine("a fresh screen is in order")
	check("the screen does not wait for a part that is late", first.overload == "OVERLOAD 1", first.overload)
	lateDial.Parent = workspace.Diner["Overload Chamber"]
	local lamps, shine = 0, 0
	for _, thing in workspace.Diner.Restaurant:GetDescendants() do
		if thing:IsA("PointLight") then
			lamps, shine = lamps + 1, shine + thing.Brightness
		end
	end
	check("a Power Surge is on", workspace:GetAttribute("SurgeEndsAt") > 0, first.lamps)
	workspace:SetAttribute("SurgeEndsAt", workspace:GetServerTimeNow())
	task.wait(3)
	check("the lamps are as bright as ever after it", state().lamps == string.format("%d lamps %.2f", lamps, shine), string.format("%s, should be %d lamps %.2f", state().lamps, lamps, shine))
	check("the light is the restaurant's own", first.light:sub(-2) == " 0" and not first.haze, first.light)
	check("the Mystery Meal has a price from the start", first.meal == "Buy for 260 Tips", first.meal)

	-- Dying -------------------------------------------------------------------------------------------
	check("cooking", cook(5))
	local level = get("Level")
	local respawn = die()
	check("dying stops the cooking", waitFor(2, function() return not get("Waiting") end))
	check("and you come back", respawn())
	fine("the screen after dying at the microwave")
	check("the dinner is still there", get("Level") >= level, get("Level"))
	check("and you can cook on", cook(25), get("Level"))

	Config.roll = function() return 7 end
	check("serving", serve() and waitFor(10, function() return get("Tips") > 0 end))
	respawn = die()
	check("dying ends the rush", waitFor(2, function() return not get("Serving") end) and not get("RunOver"))
	respawn()
	task.wait(4)
	local after = fine("the screen after dying at the counter")
	check("the customers have gone home", after.customers == 0 and not after.card and after.tint == "ffffff", after.customers)

	Config.roll = function() return 45678901234 end
	check("cooking again", cook(25))
	check("a cutscene starts", serve() and waitFor(4, function() return get("TestPlaying") end))
	task.wait(2)
	respawn = die()
	respawn()
	check("dying ends the cutscene too", not get("TestPlaying"))
	waitFor(40, function() return not get("TestPlaying") end)
	task.wait(4)
	after = fine("the screen after dying in a cutscene")
	check("the light is back as it was", after.light == first.light, after.light)
	check("nothing of that rush is left", after.customers == 0 and not after.card and after.tint == "ffffff", after.customers .. " " .. tostring(after.tint))

	-- What the menus say about luck, right after the dinner it was about has gone
	Config.roll = function() return 7 end
	check("cooking with care", cook(5))
	save.Care = 10
	tell("request", "EquipBest", "Buddy") -- any request sends the save
	task.wait(0.4)
	tell("open", "Luck")
	task.wait(0.3)
	check("ten moments show in the Luck menu", state().luck == "x75", state().luck)
	waitFor(20, function() return get("Level") == 25 end)
	check("serving that dinner", serve())
	task.wait(0.5)
	check("and the next one starts without them", state().luck == "x50", state().luck)
	tell("close")

	check("cooking for the Overload", cook(25))
	save.Tips = 1e5
	move(Config.Chamber.cframe * Config.MEAL_PAD * CFrame.new(0, 0, -3.4) * CFrame.Angles(0, math.pi, 0))
	check("the Mystery Meal has a price", state().meal:find("^Buy for") ~= nil, state().meal)
	tell("prompt", "BuyMeal")
	waitFor(3, function() return get("HasMeal") end)
	task.wait(0.4)
	check("and then it is bought", state().meal == "Already bought", state().meal)
	move(Config.OVERLOAD_STAND)
	tell("prompt", "Overload")
	check("Overload starts", waitFor(4, function() return get("Overloading") end))
	respawn = die()
	check("dying does not cancel the rebirth", waitFor(10, function() return get("Rebirths") == 1 end) and not get("Overloading"))
	respawn()
	task.wait(5)
	fine("the screen after dying in the Overload")

	-- A second copy is not new ----------------------------------------------------------------------
	local odds = Config.odds
	local only = 4
	Config.odds = function()
		local row = table.create(#Config.Rarities, 0)
		row[only] = 100
		return row
	end
	save.Tips = 1e6
	move(Config.SpinCorner.Buddy * CFrame.new(0, 0, -5) * CFrame.Angles(0, math.pi, 0))
	for i, expected in { true, false, false } do
		waitFor(12, function() return not get("TestPlaying") end)
		task.wait(0.4)
		tell("request", "Spin", "Buddy", 1, 1)
		waitFor(3, function() return get("TestPlaying") end)
		task.wait(4.2)
		local words = state().words or ""
		check(string.format("Epic buddy number %d is %s", i, if expected then "new" else "not new"), (words:find("NEW IN YOUR") ~= nil) == expected, words)
	end
	-- Two quick clicks: neither good spin may get lost behind the other's cutscene.
	waitFor(12, function() return not get("TestPlaying") end)
	task.wait(0.4)
	local scenes = state().scenes
	tell("request", "Spin", "Buddy", 1, 1)
	task.wait(0.25)
	tell("request", "Spin", "Aroma", 1, 1)
	task.wait(14)
	check("two good spins in a row are both shown", state().scenes == scenes + 2, state().scenes - scenes)
	-- A dinner that Auto-Serve rolls while a spin is on has to wait its turn, not vanish.
	scenes = state().scenes
	tell("request", "Spin", "Buddy", 1, 1)
	task.wait(0.6)
	tell("play", 1204)
	task.wait(8)
	check("a roll during a spin is shown after it", state().scenes == scenes + 2 and state().words:find("GOLDEN") ~= nil, state().words)
	waitFor(12, function() return not get("TestPlaying") end)
	Config.odds = odds
	fine("the screen after all those spins")

	tell("play", 456789012)
	task.wait(11.5)
	check("the Glitched microwave takes its ghosts with it", state().ghosts == 2, state().ghosts)
	waitFor(12, function() return not get("TestPlaying") end)

	-- Junk ----------------------------------------------------------------------------------------------
	tell("fuzz", 260)
	check("the server survives 260 junk requests", waitFor(60, function() return get("TestFuzz") end))
	check("no request got it to divide by zero", save.Tips == save.Tips and save.Tips >= 0 and save.Tips < 1e7 and save.Forks >= 0 and save.Level == math.floor(save.Level), string.format("%s Tips, %s Forks, level %s", tostring(save.Tips), tostring(save.Forks), tostring(save.Level)))
	check("the server still runs", cook(2), get("Level"))

	-- The far end of the game ---------------------------------------------------------------------------
	save.Rebirths, save.Tips, save.Forks, save.Level, save.Heat = 75, 3.5e17, 1234567, 1, 0
	for _, perk in Config.Perks do
		save.Perks[perk.id] = #perk.costs
	end
	for _, upgrade in Config.Upgrades do
		save.Upgrades[upgrade.id] = upgrade.max
	end
	for machine = 1, #Config.Machines do
		for rarity = 1, #Config.Rarities do
			for grade = 1, #Config.Grades do
				save.Buddies[Config.itemKey(machine, rarity, grade)] = 4
				save.Found[rarity .. "-" .. grade] = true
			end
			save.Aromas[Config.itemKey(machine, rarity, 1)] = 4
		end
	end
	tell("request", "EquipBest", "Buddy")
	task.wait(0.3)
	tell("request", "EquipBest", "Aroma")
	task.wait(1)
	check("end game: Heat, Flavour and luck are real numbers", get("HeatRate") > 0 and get("HeatRate") < math.huge and get("Flavour") < math.huge and get("Luck") < 1e9, string.format("%g Heat, %g Flavour, luck %g", get("HeatRate"), get("Flavour"), get("Luck")))
	for _, panel in { "Upgrades", "Luck", "Buddies", "Perks", "Daily" } do
		tell("open", panel)
		shot("late" .. panel:lower(), 0.6)
	end
	tell("close")
	save.Level = Config.levelCap(75) - 2 -- all of it would take a quarter of an hour
	Config.FREE_AUTO_SERVE_REBIRTH = math.huge -- or it is gone before anyone can serve it
	check("end game: a dinner still cooks", cook(Config.levelCap(75)), get("Level"))
	shot("late", 0.5)
	Config.roll = function() return 98765432109876 end
	local tips = get("Tips")
	check("end game: it still serves", serve())
	waitFor(4, function() return get("TestPlaying") end)
	tell("skip")
	waitFor(45, function() return not get("TestPlaying") end)
	check("end game: it still pays", waitFor(15, function() return get("Tips") > tips end), get("Tips") - tips)
	shot("laterush", 1)
	waitFor(120, function() return get("RunOver") end)
	shot("laterunover", 0.2)
	Config.roll = function() return 7 end

	-- Things left lying around ----------------------------------------------------------------------------
	local function settle()
		waitFor(20, function() return not get("TestPlaying") end)
		move(CFrame.new(0, Config.FLOOR_Y, 14))
		task.wait(9)
		return state()
	end
	local before = settle()
	Config.odds = function()
		local row = table.create(#Config.Rarities, 0)
		row[5] = 100
		return row
	end
	for _ = 1, 4 do
		tell("request", "Spin", "Buddy", 1, 1)
		waitFor(3, function() return get("TestPlaying") end)
		waitFor(15, function() return not get("TestPlaying") end)
	end
	Config.odds = odds
	local now = settle()
	for _, kind in { "parts", "labels", "sounds", "terrain", "effects" } do
		check("cutscenes leave no " .. kind .. " behind", now[kind] <= before[kind] + 8, before[kind] .. " then " .. now[kind])
	end

	-- On a phone --------------------------------------------------------------------------------------------
	Config.DinnerHeat[#Config.DinnerHeat][2] = 1e30
	Config.MOMENT_GAP = { min = 0.5, max = 0.6 }
	tell("phone", true, true)
	for _, kind in { "Quiz", "Keypad" } do
		Config.MomentKinds = { kind }
		move(atMicrowave(mine))
		tell("prompt", tostring(mine))
		waitFor(4, function() return get("Waiting") end)
		waitFor(6, function() return state().moment end)
		shot("phone" .. kind:lower(), 0.6)
		move(CFrame.new(0, Config.FLOOR_Y, 14))
	end
	tell("phone", false)

	-- Saves ------------------------------------------------------------------------------------------------
	local Saves = require(ServerScriptService.Server.Saves)
	local regular = { UserId = 424242, Parent = Players } -- all that Saves needs to know about a player
	local visit = Saves.load(regular, function() end)
	visit.Data.Rebirths, visit.Data.Tips, visit.Data.Buddies["1-4-2"] = 7, 123.5, 2
	visit.Data.Care, visit.Data.Upgrades.Ladle, visit.Data.Perks.FourLeaf, visit.Data.Found = nil, nil, nil, nil -- as if it were older than those
	visit:EndSession()
	task.wait(2)
	visit = Saves.load(regular, function() end)
	check("a save is still there after leaving", visit.Data.Rebirths == 7 and visit.Data.Tips == 123.5 and visit.Data.Buddies["1-4-2"] == 2)
	check("an old save gets whatever is new", visit.Data.Care == 0 and visit.Data.Upgrades.Ladle == 0 and visit.Data.Perks.FourLeaf == 0 and next(visit.Data.Found) == nil)
	check("and can be played with", Config.dinnerLuck(visit.Data, 1) >= 1 and Config.heatPerSecond(visit.Data, 1) > 0 and Config.bookCount(visit.Data) == 0)
	visit:EndSession()
	check("no script errors on the server", #scriptErrors == 0, scriptErrors[1])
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
	for _, roll in { 140, 1204, 23456, 345678, 4567890, 23456789, 456789012, 3456789012, 45678901234 } do
		player:SetAttribute("TestScene", nil)
		tell("scene", roll)
		check(string.format("cutscene for 1 in %d", roll), waitFor(90, function() return get("TestScene") ~= nil end) and get("TestScene") == true)
	end
	for _, kind in { "Buddy", "Aroma" } do
		for rarity = 4, 6 do
			player:SetAttribute("TestScene", nil)
			tell("spinscene", kind, rarity)
			check(string.format("cutscene for a %s %s", Config.Rarities[rarity].name, kind), waitFor(60, function() return get("TestScene") ~= nil end) and get("TestScene") == true)
		end
	end
	finish()
	return
end

Config.MOMENT_GAP = { min = 1e6, max = 1e6 } -- nothing to do while waiting, so the sums stay exact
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
-- Every spin is Common until a better one is asked for, so no cutscene turns up uninvited.
local onlyRarity = 1
Config.odds = function()
	local odds = table.create(#Config.Rarities, 0)
	odds[onlyRarity] = 100
	return odds
end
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
onlyRarity = 5
check("a Legendary on auto-spin gets its cutscene", waitFor(3, function() return get("TestPlaying") end))
onlyRarity = 1
beforeBulk = get("Tips")
task.wait(3)
check("auto-spin waits for the cutscene", get("TestPlaying") and near(get("Tips"), beforeBulk), beforeBulk - get("Tips"))
check("and carries on after it", waitFor(10, function() return get("Tips") < beforeBulk end))
tell("autospin")
task.wait(0.8)
beforeBulk = get("Tips")
task.wait(1.5)
check("auto-spin stops when told", near(get("Tips"), beforeBulk))
onlyRarity = 4
tell("request", "Spin", "Aroma", 1)
check("an Epic spin gets a cutscene", waitFor(3, function() return get("TestPlaying") end))
check("which ends by itself", waitFor(12, function() return not get("TestPlaying") end))
onlyRarity = 1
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
