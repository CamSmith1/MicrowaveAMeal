--!strict
-- The server owns every number. Clients may only press prompts and send the requests below.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local BadgeService = game:GetService("BadgeService")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Analytics = require(script.Analytics)
local Leaderboard = require(script.Leaderboard)
local Saves = require(script.Saves)
local Spins = require(script.Spins)
local World = require(script.World)

local REQUEST_COOLDOWN = 0.12

type Moment = { kind: string, startedAt: number }
type Run = { n: number, tips: number, clock: number, auto: boolean, pause: number }
type Session = {
	player: Player,
	profile: any,
	data: Config.Data,
	kitchen: World.Kitchen?,
	waiting: boolean,
	run: Run?, -- a run at the counter, or an Auto-Serve run while waiting
	runOver: boolean, -- the last counter run ended and the player has not left or pressed Go Again
	moment: Moment?, -- something to tap while waiting
	nextMoment: number,
	overloadEndsAt: number?,
	secret: number, -- which secret dinner is on the plate, 0 for none
	friends: { [Player]: boolean }, -- friends in this server
	lastRequest: number,
	canSpin: boolean,
	dirty: boolean, -- the slower-changing part of the save needs sending
	leaderstats: { Rebirths: IntValue, Level: IntValue },
}

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function remote(name: string): RemoteEvent
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = remotes
	return event
end
local requestRemote = remote("Request")
local profileRemote = remote("Profile") -- upgrades, perks, inventory
local notifyRemote = remote("Notify") -- text for one player
local announceRemote = remote("Announce") -- text for the whole server
local dingRemote = remote("Ding") -- level ups
local servedRemote = remote("Served") -- one customer of your run
local spinRemote = remote("SpinResult")
local overloadRemote = remote("Overloaded")
local momentRemote = remote("Moment") -- something to tap while waiting
local homeRemote = remote("Home") -- you were just placed in front of your kitchen
local makeoverRemote = remote("Makeover") -- a kitchen turned into its next tier

local world = World.build()
local sessions: { [Player]: Session } = {}
remotes.Parent = ReplicatedStorage

-- Power Surge ----------------------------------------------------------------------
-- Kept in workspace attributes so every client can show the same countdown.
workspace:SetAttribute("SurgeEndsAt", 0)
workspace:SetAttribute("SurgeMult", 1)
workspace:SetAttribute("NextSurgeAt", workspace:GetServerTimeNow() + Config.SURGE_EVERY)

local function stepSurge(now: number)
	local endsAt = workspace:GetAttribute("SurgeEndsAt") :: number
	if endsAt > 0 and now >= endsAt then
		workspace:SetAttribute("SurgeEndsAt", 0)
		workspace:SetAttribute("SurgeMult", 1)
		workspace:SetAttribute("NextSurgeAt", now + Config.SURGE_EVERY)
	elseif endsAt > 0 or now >= workspace:GetAttribute("NextSurgeAt") :: number then
		local cooks = 0
		for _, session in sessions do
			cooks += if session.waiting then 1 else 0
		end
		workspace:SetAttribute("SurgeMult", Config.surgeMult(cooks))
		if endsAt == 0 then
			workspace:SetAttribute("SurgeEndsAt", now + Config.SURGE_SECONDS)
		end
	end
end

local function friendCount(session: Session): number
	local count = 0
	for _ in session.friends do
		count += 1
	end
	return count
end

local function heatRate(session: Session): number
	local data = session.data
	return Config.heatPerSecond(data, Config.bestTier(data.Rebirths)) * Config.friendBoost(friendCount(session)) * workspace:GetAttribute("SurgeMult") :: number
end

-- Replication --------------------------------------------------------------------
local function publish(session: Session)
	local data, player = session.data, session.player
	local cap = Config.levelCap(data.Rebirths)
	player:SetAttribute("Level", data.Level)
	player:SetAttribute("Heat", data.Heat)
	player:SetAttribute("HeatRate", heatRate(session))
	player:SetAttribute("Friends", friendCount(session))
	player:SetAttribute("Flavour", Config.flavour(data))
	player:SetAttribute("Tips", data.Tips)
	player:SetAttribute("Rebirths", data.Rebirths)
	player:SetAttribute("Forks", data.Forks)
	player:SetAttribute("HasMeal", data.HasMeal)
	player:SetAttribute("RushDone", data.RushDone)
	player:SetAttribute("Waiting", session.waiting)
	player:SetAttribute("Room", Config.bestTier(data.Rebirths))
	player:SetAttribute("Kitchen", if session.kitchen then session.kitchen.index else nil)
	player:SetAttribute("Overloading", session.overloadEndsAt ~= nil)
	player:SetAttribute("Serving", session.run ~= nil and not session.run.auto)
	player:SetAttribute("RunOver", session.runOver)
	player:SetAttribute("Equipped", table.concat(data.Equipped, ","))
	player:SetAttribute("Aroma", data.Aroma)
	session.leaderstats.Rebirths.Value = data.Rebirths
	session.leaderstats.Level.Value = data.Level

	if session.kitchen then
		session.kitchen.station:SetAttribute("Done", data.Level >= cap)
		session.kitchen.station:SetAttribute("Progress", data.Level / cap)
		session.kitchen.station:SetAttribute("Secret", session.secret)
	end
	if session.dirty then
		session.dirty = false
		profileRemote:FireClient(player, data, session.canSpin)
	end
end

local function notify(session: Session, text: string)
	notifyRemote:FireClient(session.player, text)
end

-- Heat and levels -------------------------------------------------------------------
local function addHeat(data: Config.Data, heat: number): number
	local cap, gained = Config.levelCap(data.Rebirths), 0
	if data.Level < cap then
		data.Heat += heat
		while data.Level < cap and data.Heat >= Config.heatForLevel(data.Rebirths, data.Level) do
			data.Heat -= Config.heatForLevel(data.Rebirths, data.Level)
			data.Level += 1
			gained += 1
		end
	end
	if data.Level >= cap then
		data.Heat = 0
	end
	return gained
end

local random = Random.new()

-- Dinner is done, and very occasionally it is not dinner.
local function rollSecret(session: Session)
	if random:NextNumber() >= Config.SECRET_CHANCE then
		return
	end
	local data, index = session.data, random:NextInteger(1, #Config.Secrets)
	session.secret = index
	data.Secrets[tostring(index)] = true
	data.Forks += Config.SECRET_FORKS
	session.dirty = true
	Analytics.count(session.player, "SecretDinner", index)
	notify(session, string.format("SECRET DINNER: %s! +%d Golden Fork", Config.Secrets[index], Config.SECRET_FORKS))
	announceRemote:FireAllClients(string.format("%s opened the microwave and found: %s!", session.player.DisplayName, Config.Secrets[index]))
end

-- Heat earned by waiting: from standing there, or from a moment.
local function earnHeat(session: Session, heat: number)
	local data = session.data
	if addHeat(data, heat) > 0 then
		dingRemote:FireAllClients(session.player, data.Level)
		if data.Level >= Config.levelCap(data.Rebirths) then
			rollSecret(session)
		end
	end
	if data.Level >= Config.FIRST_LEVELS then
		Analytics.step(session.player, data, "Level 5")
	end
end

-- Moments ---------------------------------------------------------------------------------
local function endMoment(session: Session)
	if session.moment then
		session.moment = nil
		momentRemote:FireClient(session.player, "Stop")
	end
	session.nextMoment = os.clock() + random:NextNumber(Config.MOMENT_GAP.min, Config.MOMENT_GAP.max)
end

local function stepMoment(session: Session)
	local data, moment = session.data, session.moment
	if data.Level >= Config.levelCap(data.Rebirths) then
		if moment then
			endMoment(session)
		end
	elseif moment then
		-- A second of grace for an answer still on its way.
		if os.clock() - moment.startedAt > Config.Moments[moment.kind].seconds + 1 then
			endMoment(session)
		end
	elseif os.clock() >= session.nextMoment then
		local kind = Config.MomentKinds[random:NextInteger(1, #Config.MomentKinds)]
		session.moment = { kind = kind, startedAt = os.clock() }
		momentRemote:FireClient(session.player, "Start", kind)
	end
end

-- Kitchens ------------------------------------------------------------------------------
local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function stopWaiting(session: Session)
	session.waiting = false
	endMoment(session)
	if session.run and session.run.auto then
		session.run = nil
	end
	local kitchen = session.kitchen
	if kitchen then
		kitchen.station:SetAttribute("OccupantId", 0)
		kitchen.prompt.Enabled = true
	end
end

local function claimKitchen(session: Session)
	for _, kitchen in world.kitchens do
		if not kitchen.owner then
			kitchen.owner = session.player
			session.kitchen = kitchen
			World.setKitchen(kitchen, Config.bestTier(session.data.Rebirths), session.player.DisplayName)
			return
		end
	end
end

local function releaseKitchen(session: Session)
	stopWaiting(session)
	for _, other in sessions do
		other.friends[session.player] = nil
	end
	local kitchen = session.kitchen
	if kitchen then
		session.kitchen = nil
		kitchen.station:SetAttribute("Secret", 0)
		kitchen.owner = nil
		World.setKitchen(kitchen, 1, nil)
	end
end

-- On the walkway in front of their own kitchen, looking in.
local function sendHome(session: Session)
	local character, kitchen = session.player.Character, session.kitchen
	local root = rootOf(session.player)
	if character and kitchen and root then
		character:PivotTo(kitchen.cframe * CFrame.new(0, 3.4, -Config.KITCHEN_SIZE.Z / 2 - 5) * CFrame.Angles(0, math.pi, 0))
		root.AssemblyLinearVelocity = Vector3.zero
		homeRemote:FireClient(session.player, kitchen.index)
	end
end

local function startWaiting(player: Player, kitchen: World.Kitchen)
	local session, root = sessions[player], rootOf(player)
	if not session or not root or session.waiting or session.overloadEndsAt then
		return
	end
	if session.kitchen ~= kitchen then
		notify(session, "That dinner belongs to someone else. Yours is in your own kitchen.")
		return
	end
	session.waiting = true
	endMoment(session)
	Analytics.step(player, session.data, "First wait")
	local height = root.Position.Y - Config.FLOOR_Y
	local character = player.Character :: Model
	character:PivotTo(kitchen.home * Config.STAND * CFrame.new(0, height, 0))
	root.AssemblyLinearVelocity = Vector3.zero
	kitchen.station:SetAttribute("OccupantId", player.UserId)
	kitchen.prompt.Enabled = false
end

for _, kitchen in world.kitchens do
	kitchen.prompt.Triggered:Connect(function(player)
		startWaiting(player, kitchen)
	end)
end

local function stillWaiting(session: Session): boolean
	local kitchen, root = session.kitchen, rootOf(session.player)
	if not kitchen or not root then
		return false
	end
	local offset = root.Position - (kitchen.home * Config.STAND).Position
	return Vector2.new(offset.X, offset.Z).Magnitude <= Config.LEAVE_DISTANCE and math.abs(offset.Y) < 15
end

-- New tier: bring the player home to watch their kitchen change.
local MAKEOVER_DELAY = 3
local function makeover(session: Session, tier: number)
	task.wait(MAKEOVER_DELAY)
	local kitchen = session.kitchen
	if sessions[session.player] ~= session or not kitchen then
		return
	end
	stopWaiting(session)
	sendHome(session)
	task.wait(1)
	if session.kitchen == kitchen and kitchen.owner == session.player then
		World.setKitchen(kitchen, tier, session.player.DisplayName)
		makeoverRemote:FireAllClients(kitchen.index, tier, session.player)
	end
end

-- Dinner Rush -----------------------------------------------------------------------------
local serveFrame = Config.Diner.cframe * CFrame.new(Config.SERVE_CENTRE)
local function atCounter(session: Session): boolean
	local root = rootOf(session.player)
	if not root then
		return false
	end
	local offset = serveFrame:PointToObjectSpace(root.Position)
	return math.abs(offset.X) <= Config.SERVE_SIZE.X / 2 and math.abs(offset.Z) <= Config.SERVE_SIZE.Z / 2 and math.abs(offset.Y) < 12
end

local function newRun(auto: boolean): Run
	return { n = 0, tips = 0, clock = 0, auto = auto, pause = 0 }
end

-- One customer at a time until one is pickier than your Flavour.
local function stepRun(session: Session, run: Run, dt: number)
	local data = session.data
	if run.pause > 0 then
		run.pause -= dt
		return
	end
	run.clock += dt
	local seconds = Config.serveSeconds(data, run.n + 1)
	if run.clock < seconds then
		return
	end
	run.clock -= seconds
	run.n += 1
	local pleased = Config.flavour(data) >= Config.pickiness(run.n)
	local tips = 0
	if pleased then
		tips = Config.tips(run.n, Config.tipBoost(data))
		run.tips += tips
		data.Tips += tips
	end
	servedRemote:FireClient(session.player, run.n, pleased, tips, run.tips, run.auto)
	if not pleased then
		if run.auto then
			session.run = newRun(true)
			session.run.pause = Config.AUTO_SERVE_PAUSE
		else
			data.RushDone = true
			Analytics.step(session.player, data, "First Dinner Rush")
			session.run = nil
			session.runOver = true
		end
	end
end

local function autoServeSpeed(data: Config.Data): number
	if data.Passes.AutoServe then
		return 1
	end
	return if data.Rebirths >= Config.FREE_AUTO_SERVE_REBIRTH then Config.FREE_AUTO_SERVE_SPEED else 0
end

-- Overload ------------------------------------------------------------------------------------
local function buyMeal(session: Session)
	local data = session.data
	if data.HasMeal then
		notify(session, "You already have this rebirth's Mystery Meal.")
		return
	end
	local cost = Config.mysteryCost(data.Rebirths)
	if data.Tips < cost then
		notify(session, "Not enough Tips. Run the Dinner Rush!")
		return
	end
	data.Tips -= cost
	data.HasMeal = true
	Analytics.step(session.player, data, "First Mystery Meal")
	notify(session, "Mystery Meal bought. Do not ask what is in it.")
end

local function startOverload(session: Session)
	local data = session.data
	if session.overloadEndsAt then
		return
	end
	if data.Level < Config.levelCap(data.Rebirths) then
		notify(session, "Reach max level first: " .. data.Level .. "/" .. Config.levelCap(data.Rebirths))
	elseif not data.HasMeal then
		notify(session, "You need this rebirth's Mystery Meal.")
	else
		session.overloadEndsAt = workspace:GetServerTimeNow() + Config.OVERLOAD_SECONDS
		overloadRemote:FireAllClients("Start", session.player, Config.bestTier(data.Rebirths))
	end
end

-- Badges for every kitchen reached so far, so ones added later catch up when a player joins.
local function awardBadges(session: Session)
	for tier = 1, Config.bestTier(session.data.Rebirths) do
		local id = Config.KitchenBadges[tier] or 0
		if id ~= 0 then
			local ok, has = pcall(BadgeService.UserHasBadgeAsync, BadgeService, session.player.UserId, id)
			if ok and not has then
				pcall(BadgeService.AwardBadge, BadgeService, session.player.UserId, id)
			end
		end
	end
end

-- The whole rebirth is one change with no yields, so a save can never catch it half done.
local function finishOverload(session: Session)
	local data = session.data
	session.overloadEndsAt = nil
	local oldTier = Config.bestTier(data.Rebirths)
	data.Rebirths += 1
	data.Forks += 1
	data.Level = Config.startLevel(data)
	session.secret = 0
	data.Heat = 0
	data.Tips = data.Tips * 0.05 * data.Perks.DeepPockets
	data.HasMeal = false
	for id in data.Upgrades do
		data.Upgrades[id] = 0
	end
	session.dirty = true
	session.profile:Save()
	Analytics.step(session.player, data, "First Overload")
	Analytics.count(session.player, "Overload", data.Rebirths)
	task.spawn(Leaderboard.submit, session.player, data.Rebirths)
	task.spawn(awardBadges, session)

	local newTier = Config.bestTier(data.Rebirths)
	overloadRemote:FireAllClients("Boom", session.player, oldTier, newTier)
	if newTier > oldTier then
		announceRemote:FireAllClients(string.format("%s's kitchen turned into: %s!", session.player.DisplayName, Config.Tiers[newTier].name))
		task.spawn(makeover, session, newTier)
	end
end

world.mealPrompt.Triggered:Connect(function(player)
	local session = sessions[player]
	if session then
		buyMeal(session)
	end
end)
world.dialPrompt.Triggered:Connect(function(player)
	local session = sessions[player]
	if session then
		startOverload(session)
	end
end)

-- Requests -------------------------------------------------------------------------------------------
local handlers: { [string]: (Session, unknown, unknown, unknown) -> () } = {}

function handlers.Upgrade(session, id)
	local data = session.data
	local upgrade = if type(id) == "string" then Config.UpgradeById[id] else nil
	if not upgrade then
		return
	end
	local owned = data.Upgrades[upgrade.id]
	local cost = Config.upgradeCost(upgrade.id, owned, data.Rebirths)
	if owned < upgrade.max and data.Tips >= cost then
		data.Tips -= cost
		data.Upgrades[upgrade.id] = owned + 1
	end
end

function handlers.Perk(session, id)
	local data = session.data
	local perk = if type(id) == "string" then Config.PerkById[id] else nil
	if not perk then
		return
	end
	local owned = data.Perks[perk.id]
	local cost = perk.costs[owned + 1]
	if cost and data.Forks >= cost then
		data.Forks -= cost
		data.Perks[perk.id] = owned + 1
	end
end

function handlers.Spin(session, kind, index, amount)
	local data = session.data
	if (kind ~= "Buddy" and kind ~= "Aroma") or type(index) ~= "number" then
		return
	end
	local machine = Config.Machines[index]
	if not machine then
		return
	end
	local count = if amount == Config.BULK_SPINS then Config.BULK_SPINS else 1
	if not session.canSpin then
		notify(session, "Spins are not available in your region.")
	elseif data.Rebirths < machine.rebirths then
		notify(session, string.format("%s opens at %d rebirths.", machine.name, machine.rebirths))
	elseif data.Tips < machine.cost * count then
		notify(session, if count == 1 then "Not enough Tips for a spin." else "Not enough Tips for " .. count .. " spins.")
	else
		data.Tips -= machine.cost * count
		local keys, known = {}, Config.bookCount(data)
		for i = 1, count do
			local key, rarity = Spins.roll(data, kind :: string, index)
			keys[i] = key
			if rarity >= 5 then
				announceRemote:FireAllClients(string.format("%s spun a %s %s!", session.player.DisplayName, Config.Rarities[rarity].name, Config.itemName(kind :: string, key)))
			end
		end
		spinRemote:FireClient(session.player, kind, keys)
		local new = Config.bookCount(data) - known
		if new > 0 then
			notify(session, string.format("%d new in your Buddy book: +%d%% Heat forever", new, math.round(new * Config.BOOK_BONUS * 100)))
		end
		if not data.Seen["First spin"] then
			data.Seen["First spin"] = true
			Analytics.count(session.player, "FirstSpin", data.Rebirths)
		end
	end
end

function handlers.EquipBuddy(session, key)
	if type(key) == "string" and Config.parseItem(key) then
		local problem = Spins.equipBuddy(session.data, key)
		if problem then
			notify(session, problem)
		end
	end
end

function handlers.UnequipBuddy(session, key)
	if type(key) == "string" then
		Spins.unequipBuddy(session.data, key)
	end
end

function handlers.EquipAroma(session, key)
	if type(key) == "string" and Config.parseItem(key) then
		Spins.equipAroma(session.data, key)
	end
end

function handlers.Merge(session, key)
	if type(key) == "string" and Config.parseItem(key) then
		local merged, problem = Spins.merge(session.data, key)
		notify(session, if merged then "Merged into a " .. Config.itemName("Buddy", merged) .. "!" else problem :: string)
	end
end

function handlers.MergeAll(session)
	local merged = Spins.mergeAll(session.data)
	notify(session, if merged > 0 then string.format("Merged %d times. Your best buddies are on.", merged) else "No spare buddies to merge.")
end

function handlers.EquipBest(session, kind)
	if kind == "Buddy" or kind == "Aroma" then
		Spins.equipBest(session.data, kind :: string)
	end
end

function handlers.Daily(session)
	local data = session.data
	local today = Config.dayOf(os.time())
	local ready, day = Config.dailyState(data, today)
	if not ready then
		return
	end
	local tips, forks = Config.dailyReward(day, data.Rebirths)
	data.Daily.Day = today
	data.Daily.Streak = day
	data.Tips += tips
	data.Forks += forks
	Analytics.count(session.player, "DailyClaimed", day)
	notify(session, string.format("Day %d reward claimed!", day))
end

-- The client says where it stopped the countdown; the server only accepts what its own clock allows.
function handlers.Moment(session, left)
	local moment = session.moment
	if not moment or not session.waiting then
		return
	end
	local shown = if type(left) == "number" then left else math.huge
	local elapsed = os.clock() - moment.startedAt
	local seconds, message = Config.momentReward(moment.kind, shown)
	local rules = Config.Moments[moment.kind]
	local possible = if moment.kind == "Timer"
		then math.abs(rules.seconds - shown - elapsed) <= 1
		else elapsed >= (rules.taps - 1) * Config.FASTEST_TAP
	if not possible then
		seconds, message = 0, "The microwave lost count."
	end
	session.moment = nil
	endMoment(session)
	momentRemote:FireClient(session.player, "Result", seconds, message)
	if seconds > 0 then
		earnHeat(session, seconds * heatRate(session))
	end
end

function handlers.Music(session)
	session.data.MusicOff = not session.data.MusicOff
end

function handlers.GoAgain(session)
	session.runOver = false
end

requestRemote.OnServerEvent:Connect(function(player: Player, action: unknown, a: unknown, b: unknown, c: unknown)
	local session = sessions[player]
	local handler = if type(action) == "string" then handlers[action] else nil
	if not session or not handler or os.clock() - session.lastRequest < REQUEST_COOLDOWN then
		return
	end
	session.lastRequest = os.clock()
	handler(session, a, b, c)
	session.dirty = true
	publish(session)
end)

-- Game passes: written to the save first, and the save is what grants the boost ----------------------------
local function recordPass(session: Session, id: string)
	if not session.data.Passes[id] then
		session.data.Passes[id] = true
		session.dirty = true
		session.profile:Save()
	end
end

local function checkPasses(session: Session)
	for _, pass in Config.Passes do
		if pass.assetId ~= 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, session.player.UserId, pass.assetId)
			if ok and owns and sessions[session.player] == session then
				recordPass(session, pass.id)
			end
		end
	end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, assetId, purchased)
	local session = sessions[player]
	if not session or not purchased then
		return
	end
	for _, pass in Config.Passes do
		if pass.assetId == assetId and assetId ~= 0 then
			recordPass(session, pass.id)
		end
	end
end)

-- Random items are off for players whose region bars them; an unknown answer counts as barred.
local function checkPolicy(session: Session)
	for attempt = 1, 3 do
		local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, session.player)
		if ok then
			session.canSpin = not policy.ArePaidRandomItemsRestricted
			session.dirty = true
			return
		end
		task.wait(attempt * 2)
	end
	session.canSpin = RunService:IsStudio()
	session.dirty = true
end

-- Friendship goes both ways, so one question covers a pair.
local function findFriends(session: Session)
	local player = session.player
	for other, theirs in table.clone(sessions) do
		if other ~= player then
			local ok, friends = pcall(player.IsFriendsWithAsync, player, other.UserId)
			if ok and friends and sessions[player] == session and sessions[other] == theirs then
				session.friends[other] = true
				theirs.friends[player] = true
				notify(theirs, string.format("%s is here! +%d%% Heat together", player.DisplayName, Config.FRIEND_BONUS * 100))
			end
		end
	end
end

-- Join and leave ------------------------------------------------------------------------------------------------
local function makeLeaderstats(player: Player)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = folder
	local level = Instance.new("IntValue")
	level.Name = "Level"
	level.Parent = folder
	folder.Parent = player
	return { Rebirths = rebirths, Level = level }
end

local function leftovers(session: Session)
	local data = session.data
	local away = if data.LastSeen > 0 then os.time() - data.LastSeen else 0
	data.LastSeen = os.time()
	if away < 60 then
		return
	end
	local rate = Config.heatPerSecond(data, Config.bestTier(data.Rebirths))
	local levels = addHeat(data, rate * Config.offlineSeconds(data, away))
	if levels > 0 then
		notify(session, string.format("Leftovers! Your dinner kept cooking while you were away: +%d levels.", levels))
	end
end

local function onJoin(player: Player)
	local profile = Saves.load(player, function()
		local session = sessions[player]
		if session then
			releaseKitchen(session)
			sessions[player] = nil
		end
		player:Kick("Your dinner was opened on another server. Please rejoin.")
	end)
	if not profile then
		if player.Parent then
			player:Kick("Your dinner is still in another microwave. Please rejoin in a minute.")
		end
		return
	end
	local session: Session = {
		player = player,
		profile = profile,
		data = profile.Data,
		kitchen = nil,
		waiting = false,
		run = nil,
		runOver = false,
		moment = nil,
		nextMoment = 0,
		overloadEndsAt = nil,
		secret = 0,
		friends = {},
		lastRequest = 0,
		canSpin = false,
		dirty = true,
		leaderstats = makeLeaderstats(player),
	}
	sessions[player] = session
	claimKitchen(session)
	for key in session.data.Buddies do
		Spins.discover(session.data, key) -- buddies from before the book existed
	end
	Analytics.join(player, session.data)
	leftovers(session)
	publish(session)
	player.CharacterAdded:Connect(function()
		task.wait() -- after Roblox has placed the character on the spawn
		sendHome(session)
	end)
	sendHome(session)
	task.spawn(checkPolicy, session)
	task.spawn(checkPasses, session)
	task.spawn(awardBadges, session)
	task.spawn(findFriends, session)
	task.spawn(Leaderboard.submit, player, session.data.Rebirths)
end

Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(function(player)
	local session = sessions[player]
	if session then
		releaseKitchen(session)
		session.data.LastSeen = os.time()
		sessions[player] = nil
		session.profile:EndSession()
	end
end)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

-- Main loop ---------------------------------------------------------------------------------------------------------
local function step(session: Session, dt: number, now: number)
	local data = session.data
	data.LastSeen = os.time()

	if session.overloadEndsAt and now >= session.overloadEndsAt then
		finishOverload(session)
	end

	if not session.kitchen then
		claimKitchen(session)
	end
	if session.waiting and not stillWaiting(session) then
		stopWaiting(session)
	end
	if session.waiting then
		earnHeat(session, heatRate(session) * dt)
		stepMoment(session)
		local speed = autoServeSpeed(data)
		if speed > 0 then
			local run = session.run or newRun(true)
			session.run = run
			stepRun(session, run, dt * speed)
		end
	elseif atCounter(session) then
		if not session.run and not session.runOver then
			session.run = newRun(false)
		end
		if session.run then
			stepRun(session, session.run, dt)
		end
	else
		session.run = nil
		session.runOver = false
	end
end

Leaderboard.start(world.leaderboard, function()
	local rows = {}
	for player, session in sessions do
		table.insert(rows, { name = player.DisplayName, rebirths = session.data.Rebirths })
	end
	return rows
end)

while true do
	local dt = task.wait(Config.TICK)
	local now = workspace:GetServerTimeNow()
	stepSurge(now)
	for _, session in table.clone(sessions) do
		step(session, dt, now)
		publish(session)
	end
end
