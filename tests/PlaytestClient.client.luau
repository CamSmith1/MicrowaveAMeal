local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
require(ReplicatedStorage:WaitForChild("FastForward"))(require(Shared.Config))
local Config = require(Shared.Config)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
local RunService = game:GetService("RunService")
local save
remotes:WaitForChild("Profile").OnClientEvent:Connect(function(data)
	if not save or save.MusicOff ~= data.MusicOff then
		print("[PLAYTEST] music setting from server: off =", data.MusicOff)
	end
	save = data
end)

local function findPrompt(name)
	local diner = workspace.Diner
	local station = diner.Stations:FindFirstChild(name)
	if station then
		return station:FindFirstChildWhichIsA("ProximityPrompt", true)
	end
	for _, thing in diner:GetDescendants() do
		if thing:IsA("ProximityPrompt") and thing.Name == name then
			return thing
		end
	end
	return nil
end
task.spawn(function()
	-- A person using the test window shows up here, so their clicks are not mistaken for bugs.
	local button = gui:WaitForChild("MicrowaveHud"):WaitForChild("Music")
	button.Activated:Connect(function(input)
		print("[PLAYTEST] Music button clicked by", input and input.UserInputType, input and input.Position, "window focused:", game:GetService("UserInputService"):GetLastInputType())
	end)
end)
local errors = {}
game:GetService("ScriptContext").Error:Connect(function(message)
	table.insert(errors, message)
end)
local scenes = 0 -- cutscenes so far
task.spawn(function()
	local Cutscene = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Cutscene"))
	local was = false
	gui.ChildAdded:Connect(function(child)
		scenes += if child.Name == "MicrowaveCutscene" then 1 else 0
	end)
	while task.wait() do
		if Cutscene.isPlaying() ~= was then
			was = not was
			ReplicatedStorage:WaitForChild("PlaytestReport"):FireServer("playing", was)
		end
	end
end)
local panels = { "Upgrades", "Buddies", "Perks" }
local actions = {}
local heard = {}
function actions.listen(index)
	workspace.Diner.Stations[tostring(index)].Speaker.ChildAdded:Connect(function(sound)
		heard[sound.Name] = true
	end)
	for _, sound in workspace.Diner.Stations[tostring(index)].Speaker:GetChildren() do
		sound.Played:Connect(function()
			heard[sound.Name] = true
		end)
	end
end
function actions.prompt(name)
	local prompt = findPrompt(name)
	if prompt then
		prompt:InputHoldBegin()
		task.wait(prompt.HoldDuration + 0.3)
		prompt:InputHoldEnd()
	end
end
function actions.request(...)
	remotes.Request:FireServer(...)
end
function actions.close()
	local client = require(Players.LocalPlayer.PlayerScripts.Client.Panels)
	client.close()
end
function actions.open(name)
	actions.close()
	require(Players.LocalPlayer.PlayerScripts.Client.Panels).toggle(name)
end
function actions.spinscreen()
	require(Players.LocalPlayer.PlayerScripts.Client.Panels).openSpin("Buddy")
end
function actions.equipall()
	for key, count in save.Buddies do
		for _ = 1, count do
			remotes.Request:FireServer("EquipBuddy", key)
			task.wait(0.25)
			if #save.Equipped >= 3 then
				break
			end
		end
		if #save.Equipped >= 3 then
			break
		end
	end
	remotes.Request:FireServer("EquipAroma", (next(save.Aromas)))
end
function actions.book(scroll)
	require(Players.LocalPlayer.PlayerScripts.Client.Panels).openBook()
	for _, list in gui.MicrowaveHud.BuddiesPanel:GetChildren() do
		if list:IsA("ScrollingFrame") then
			task.wait(0.2)
			list.CanvasPosition = Vector2.new(0, scroll or 0)
		end
	end
end
-- The phone layout at a small phone's size: how far down and right the left cluster reaches.
function actions.phone(on, quietly)
	local Hud = require(Players.LocalPlayer.PlayerScripts.Client.Hud)
	Hud.layout(if on then Vector2.new(667, 375) else workspace.CurrentCamera.ViewportSize, on)
	if not on or quietly then
		return
	end
	task.wait(0.3)
	local hud, right, bottom = gui.MicrowaveHud, 0, 0
	for _, name in { "Upgrades", "Luck", "Buddies", "Perks", "Daily", "Music" } do
		local corner = hud[name].AbsolutePosition - hud.AbsolutePosition + hud[name].AbsoluteSize
		right, bottom = math.max(right, corner.X), math.max(bottom, corner.Y)
	end
	ReplicatedStorage.PlaytestReport:FireServer("phone", string.format("%d %d", right, bottom))
end
-- The big button on a dinner that is done or gone.
function actions.act()
	require(Players.LocalPlayer.PlayerScripts.Client.Hud).act(if Players.LocalPlayer:GetAttribute("RunOver") then "Cook" else "Serve")
end
function actions.skip()
	remotes.Request:FireServer("SkipScene")
end
-- Everything about this screen that a cutscene, a death or a rush could leave in a mess.
function actions.state()
	local character, view = Players.LocalPlayer.Character, workspace.CurrentCamera
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local hud, scene = gui.MicrowaveHud, gui:FindFirstChild("MicrowaveCutscene")
	local words = {}
	for _, thing in if scene then scene:GetDescendants() else {} do
		if thing:IsA("TextLabel") and thing.Text ~= "" then
			table.insert(words, thing.Text)
		end
	end
	local effects = 0
	for _, thing in view:GetChildren() do
		effects += if thing:IsA("PostEffect") then 1 else 0
	end
	-- See-through copies in the Glitched cutscene: two of the dinner, and none of a microwave that is gone.
	local ghosts, stage = 0, workspace:FindFirstChild("Cutscene")
	for _, thing in if stage then stage:GetDescendants() else {} do
		local piece = thing:IsA("Model") and thing:FindFirstChildWhichIsA("BasePart")
		for _, part in if piece then thing:GetChildren() else {} do
			if part:IsA("BasePart") and math.abs(part.Transparency - 0.72) < 0.01 then
				ghosts += 1
				break
			end
		end
	end
	local overload, luck = "", ""
	for _, thing in hud:GetDescendants() do
		if thing:IsA("TextLabel") then
			overload = if thing.Text:find("^OVERLOAD %d") then thing.Text else overload
			luck = thing.Text:match("rolls with luck (x[%d%.,]+)") or luck
		end
	end
	local pad = workspace.Diner["Overload Chamber"]:FindFirstChild("MealPad")
	local lamps, shine = 0, 0
	for _, thing in workspace.Diner.Restaurant:GetDescendants() do
		if thing:IsA("PointLight") then
			lamps, shine = lamps + 1, shine + thing.Brightness
		end
	end
	local Lighting = game:GetService("Lighting")
	ReplicatedStorage.PlaytestReport:FireServer("state", game:GetService("HttpService"):JSONEncode({
		hud = hud.Enabled,
		camera = view.CameraType.Name,
		fov = math.round(view.FieldOfView),
		subject = humanoid ~= nil and view.CameraSubject == humanoid,
		speed = if humanoid then humanoid.WalkSpeed else -1,
		scene = scene ~= nil or workspace:FindFirstChild("Cutscene") ~= nil,
		words = table.concat(words, " / "),
		customers = #workspace.Customers:GetChildren(),
		card = hud.RollCard.Visible,
		moment = hud.MomentCard.Visible or hud.Spark.Visible or hud.Fly.Visible,
		tint = Lighting.RushMood.TintColor:ToHex(),
		effects = effects,
		parts = #workspace:GetDescendants(),
		labels = #gui:GetDescendants(),
		sounds = #game:GetService("SoundService"):GetDescendants(),
		terrain = #workspace.Terrain:GetChildren(),
		light = string.format("%s %s %.2f %g", Lighting.Ambient:ToHex(), Lighting.OutdoorAmbient:ToHex(), Lighting.Brightness, Lighting.EnvironmentDiffuseScale),
		haze = Lighting:FindFirstChildWhichIsA("Atmosphere") ~= nil,
		lamps = string.format("%d lamps %.2f", lamps, shine),
		scenes = scenes,
		errors = #errors,
		error = errors[1] or "",
		buddies = #workspace.Buddies:GetChildren(),
		ghosts = ghosts,
		overload = overload,
		luck = luck,
		meal = if pad then pad.BuyMeal.ActionText else "",
	}))
end
-- Requests no real client would send, as fast as the server takes them.
function actions.fuzz(count)
	local random = Random.new(count)
	local names = { "Upgrade", "Perk", "Spin", "EquipBuddy", "UnequipBuddy", "EquipAroma", "Merge", "MergeAll", "EquipBest", "Daily", "Moment", "Cook", "Serve", "SkipScene", "Nonsense", "__index", "", 7, true, {} }
	local values = { true, false, 0, -1, 1, 2, 10, 1.5, 0 / 0, math.huge, -math.huge, "", "Stool", "HeadStart", "Ladle", "Buddy", "Aroma", "1-1-1", "1-9-1", "0-0-0", "-1--1--1", "1-1-1-1", "99999999999999999999-1-1", "01-1-1", "%d%s%n", string.rep("x", 4000), {}, { 1, 2, 3 }, { Level = 9 }, Vector3.one, workspace, Players.LocalPlayer, Enum.KeyCode.E }
	local function any()
		return if random:NextNumber() < 0.12 then nil else values[random:NextInteger(1, #values)]
	end
	for _ = 1, count do
		remotes.Request:FireServer(names[random:NextInteger(1, #names)], any(), any(), any())
		task.wait(0.13)
	end
	remotes.Request:FireServer()
	ReplicatedStorage.PlaytestReport:FireServer("fuzz", true)
end
-- Plays one cutscene with its clock held still at the moments worth a picture, then checks the game came back.
local function film(name, play, stops)
	local Cutscene = require(Players.LocalPlayer.PlayerScripts.Client.Cutscene)
	local now, done, camera = 0, false, workspace.CurrentCamera
	local before, light = camera.CFrame, game:GetService("Lighting").Ambient
	Cutscene.clock = function()
		return now
	end
	gui.MicrowaveHud.Enabled = true
	task.spawn(function()
		play(Cutscene)
		done = true
	end)
	for _, stop in stops do
		while now < stop[2] do
			now += math.min(1 / 20, RunService.RenderStepped:Wait())
		end
		task.wait(0.7)
		print("[PLAYTEST] SHOT " .. name .. stop[1])
		task.wait(1.6)
	end
	while not done do
		now += math.min(1 / 20, RunService.RenderStepped:Wait())
	end
	Cutscene.clock = os.clock
	local restored = gui.MicrowaveHud.Enabled and not gui:FindFirstChild("MicrowaveCutscene") and not workspace:FindFirstChild("Cutscene") and Players.LocalPlayer.Character.Humanoid.WalkSpeed > 0 and (camera.CFrame.Position - before.Position).Magnitude < 60 and game:GetService("Lighting").Ambient == light
	ReplicatedStorage.PlaytestReport:FireServer("scene", restored)
end
function actions.scene(roll)
	local tier = Config.rollTier(roll)
	local climb, total = Config.sceneSeconds(roll)
	local climbed, interlude = Config.SCENE_INTRO + climb, Config.Rolls[tier].interlude or 0
	local reveal = climbed + interlude
	local stops = { { "climb", Config.SCENE_INTRO + climb * 0.55 }, { "reveal", reveal + 0.25 }, { "result", reveal + Config.Rolls[tier].reveal * 0.6 }, { "hold", total - 0.8 } }
	if interlude > 0 then
		table.insert(stops, 2, { "between1", climbed + interlude * 0.32 })
		table.insert(stops, 3, { "between2", climbed + interlude * 0.78 })
	end
	film(string.format("scene%d", tier), function(Cutscene)
		Cutscene.play({ auto = false, level = 25, secret = 0, luck = 50, roll = roll, tier = tier, record = true, scene = true }, function() end)
	end, stops)
end
function actions.spinscene(kind, rarity)
	local seconds = require(Players.LocalPlayer.PlayerScripts.Client.SpinScene).seconds(rarity)
	local opens = 0.35 + 0.6 + 0.38 * (rarity - 1) + 0.45
	film("spin" .. kind .. rarity, function(Cutscene)
		Cutscene.spin(kind, Config.itemKey(1, rarity, 1), kind == "Buddy")
	end, { { "shake", opens - 0.7 }, { "open", opens + 0.3 }, { "hold", seconds - 0.8 } })
end
-- Tries somebody else's microwave, whose button this screen does not even show.
function actions.steal(index)
	local prompt = findPrompt(tostring(index))
	for _ = 1, 20 do
		prompt.Enabled = true
		prompt:InputHoldBegin()
		task.wait()
		prompt:InputHoldEnd()
	end
end
-- One cutscene at normal speed, straight from the client.
function actions.play(roll)
	require(Players.LocalPlayer.PlayerScripts.Client.Cutscene).play({ auto = true, level = 25, secret = 0, luck = 50, roll = roll, tier = Config.rollTier(roll), record = false, scene = true }, function() end)
end
function actions.autospin()
	require(Players.LocalPlayer.PlayerScripts.Client.Panels).toggleAutoSpin()
end
-- Answers the next moment of one kind the way a good player would, and reports what it paid.
function actions.moment(wanted)
	local Moments = require(Players.LocalPlayer.PlayerScripts.Client.Moments)
	local started, finished
	started = remotes.Moment.OnClientEvent:Connect(function(stage, a)
		if stage == "Start" and a == wanted then
			started:Disconnect()
			finished = remotes.Moment.OnClientEvent:Connect(function(later, seconds)
				if later == "Result" then
					finished:Disconnect()
					ReplicatedStorage.PlaytestReport:FireServer("moment", a .. " " .. seconds)
				end
			end)
			task.wait(0.2)
			print("[PLAYTEST] SHOT moment" .. a)
			local open = true
			remotes.Moment.OnClientEvent:Once(function()
				open = false
			end)
			if a == "Timer" then
				task.wait(Config.Moments.Timer.seconds - Config.TIMER_TARGET - 0.2)
				Moments.answer()
			elseif a == "Quiz" then
				task.wait(1.4)
				for _, thing in gui.MicrowaveHud.MomentCard:GetDescendants() do
					if thing:GetAttribute("Answer") == 1 then
						Moments.key(tonumber(thing.Name:match("%d+$")))
						break
					end
				end
			else
				-- Slow enough to get a picture of it half done
				task.wait(if Config.Moments[a].taps then 0 else 1)
				while open do
					Moments.answer()
					task.wait(0.12)
				end
			end
		end
	end)
end
function actions.dot(name)
	local dot
	for _, child in gui.MicrowaveHud[name]:GetChildren() do
		if child:IsA("Frame") then
			dot = child
		end
	end
	ReplicatedStorage.PlaytestReport:FireServer("dot", dot.Visible)
end
local function camera(from, to, fov)
	gui.MicrowaveHud.Enabled = false
	local view = workspace.CurrentCamera
	view.CameraType = Enum.CameraType.Scriptable
	view.FieldOfView = fov
	view.CFrame = CFrame.lookAt(from, to)
end
function actions.report(what)
	-- Client results travel back on the notify channel the server test listens to.
	local value
	print("[PLAYTEST] sound", game:GetService("SoundService").BackgroundMusic.IsPlaying, game:GetService("SoundService").BackgroundMusic.Volume, game:GetService("SoundService").BackgroundMusic.TimeLength)
	if what == "music" then
		local sound = game:GetService("SoundService").BackgroundMusic
		value = sound.IsPlaying and sound.Volume > 0.1 and sound.TimeLength > 0
	elseif what == "heard" then
		local names = {}
		for name in heard do
			table.insert(names, name)
		end
		value = table.concat(names, " ")
	elseif what == "stings" then
		-- How soon and how loudly each cutscene sound starts, a tenth of a second at a time.
		local Sounds = require(Players.LocalPlayer.PlayerScripts.Client.Sounds)
		value = ""
		for _, name in { "drumroll", "boom", "tada", "jackpot", "winner", "prize", "triumph", "hallelujah" } do
			local sound = Sounds.create(name)
			sound.Loaded:Wait()
			sound:Play()
			local levels = {}
			for i = 1, 24 do
				task.wait(0.1)
				levels[i] = string.format("%d", sound.PlaybackLoudness)
			end
			print(string.format("[PLAYTEST] %s %.1fs: %s", name, sound.TimeLength, table.concat(levels, " ")))
			sound:Destroy()
		end
		value = "measured"
	elseif what == "carry" then
		task.wait(1)
		value = Players.LocalPlayer.Character:FindFirstChild("Dinner") ~= nil
	elseif what == "sounds" then
		local Sounds = require(Players.LocalPlayer.PlayerScripts.Client.Sounds)
		local waiting = {}
		for name in Sounds.Specs do
			waiting[name] = Sounds.create(name)
		end
		task.wait(6)
		value = ""
		for name, sound in waiting do
			if not sound.IsLoaded or sound.TimeLength <= 0 then
				value ..= name .. " "
			end
			sound:Destroy()
		end
	else
		value = gui:FindFirstChild("InteractButton") ~= nil
	end
	ReplicatedStorage.PlaytestReport:FireServer(what, value)
end
function actions.walk()
	local character = Players.LocalPlayer.Character
	local steps = 0
	for _, sound in character.HumanoidRootPart:GetChildren() do
		if sound:IsA("Sound") and sound.Name:find("^Footstep") then
			sound.Played:Connect(function()
				steps += 1
			end)
		end
	end
	character.Humanoid:MoveTo(character:GetPivot().Position + Vector3.new(30, 0, 0))
	task.wait(2.2)
	ReplicatedStorage.PlaytestReport:FireServer("steps", steps)
end
function actions.theme(index)
	local frame = Config.kitchenCFrame(index)
	camera((frame * CFrame.new(-0.6, 7.6, -11)).Position, (frame * CFrame.new(0, 5.4, 5)).Position, 72)
end
function actions.view(from, to, fov)
	camera(from, to, fov or 70)
end
function actions.unview()
	gui.MicrowaveHud.Enabled = true
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	workspace.CurrentCamera.FieldOfView = 70
end
function actions.poster(index)
	for _, face in game:GetService("CollectionService"):GetTagged("Poster") do
		if face:GetAttribute("Poster") == index then
			camera((face.CFrame * CFrame.new(0, 0, -11)).Position, face.Position, 60)
		end
	end
end
function actions.board()
	camera(Vector3.new(-13, 9, -14), Vector3.new(-14, 9, -26), 60)
end
ReplicatedStorage:WaitForChild("PlaytestCommand").OnClientEvent:Connect(function(action, ...)
	actions[action](...)
end)
