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
function actions.phone(on)
	local Hud = require(Players.LocalPlayer.PlayerScripts.Client.Hud)
	Hud.layout(if on then Vector2.new(667, 375) else workspace.CurrentCamera.ViewportSize, on)
	if not on then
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
-- Plays one cutscene with its clock held still at the moments worth a picture.
function actions.scene(roll)
	local Cutscene = require(Players.LocalPlayer.PlayerScripts.Client.Cutscene)
	local climb = Config.sceneSeconds(roll)
	local reveal = Config.SCENE_INTRO + climb
	local now, done, camera = 0, false, workspace.CurrentCamera
	local before = camera.CFrame
	Cutscene.clock = function()
		return now
	end
	gui.MicrowaveHud.Enabled = true
	task.spawn(function()
		Cutscene.play({ auto = false, level = 25, secret = 0, luck = 50, roll = roll, tier = Config.rollTier(roll), record = true, scene = true }, function() end)
		done = true
	end)
	for _, stop in { { "climb", Config.SCENE_INTRO + climb * 0.55 }, { "reveal", reveal + 0.25 }, { "result", reveal + Config.Rolls[Config.rollTier(roll)].reveal * 0.6 } } do
		while now < stop[2] do
			now += RunService.RenderStepped:Wait()
		end
		task.wait(0.7)
		print("[PLAYTEST] SHOT scene" .. roll .. stop[1])
		task.wait(1.6)
	end
	while not done do
		now += RunService.RenderStepped:Wait()
	end
	Cutscene.clock = os.clock
	local restored = gui.MicrowaveHud.Enabled and not gui:FindFirstChild("MicrowaveCutscene") and not workspace:FindFirstChild("Cutscene") and Players.LocalPlayer.Character.Humanoid.WalkSpeed > 0 and (camera.CFrame.Position - before.Position).Magnitude < 60
	ReplicatedStorage.PlaytestReport:FireServer("scene", restored)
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
			if a == "Timer" then
				task.wait(Config.Moments.Timer.seconds - Config.TIMER_TARGET - 0.2)
			end
			for _ = 1, math.max(1, Config.Moments[a].taps) do
				Moments.answer()
				task.wait(0.12)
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
