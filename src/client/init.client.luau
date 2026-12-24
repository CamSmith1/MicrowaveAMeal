--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local Images = require(script.Images)
local Foods = require(Shared.Models.Foods)
local Hud = require(script.Hud)
local Panels = require(script.Panels)
local Preview = require(script.Preview)
local Scenery = require(script.Scenery)
local Stations = require(script.Stations)
local Overhead = require(script.Overhead)
local People = require(script.People)
local Rush = require(script.Rush)
local Rolls = require(script.Rolls)
local Cutscene = require(script.Cutscene)
local Buddies = require(script.Buddies)
local Carry = require(script.Carry)
local Moments = require(script.Moments)
local Progress = require(script.Progress)
local Surge = require(script.Surge)
local Chamber = require(script.Chamber)
local Sounds = require(script.Sounds)
local Footsteps = require(script.Footsteps)
local Music = require(script.Music)
local Prompts = require(script.Prompts)

local player = Players.LocalPlayer
local diner = workspace:WaitForChild("Diner")
local BOOM_COLOR, SERVED_COLOR = Color3.fromRGB(255, 120, 60), Color3.fromRGB(140, 240, 110)

local function send(action: string, a: any?, b: any?, c: any?)
	remotes.Request:FireServer(action, a, b, c)
end

Panels.start(send)
Hud.toggleMusic = function()
	Sounds.play("beep")
	send("Music")
end
Prompts.start()
Moments.start(remotes.Moment, send)
Preview.start(send)
Surge.start(diner)
Scenery.start(Panels.openSpin)
Stations.start(diner:WaitForChild("Stations"))
People.start()

remotes.Profile.OnClientEvent:Connect(function(data: Config.Data, canSpin: boolean)
	Panels.setData(data, canSpin)
	Scenery.setData(data)
	Music.set(not data.MusicOff)
	Hud.setMusic(not data.MusicOff)
end)
remotes.SpinResult.OnClientEvent:Connect(Panels.result)
remotes.Notify.OnClientEvent:Connect(function(message: string)
	Hud.toast(message, nil, 3)
end)

remotes.Announce.OnClientEvent:Connect(function(message: string, loud: boolean?)
	if loud then
		Hud.toast(message, nil, 4)
	end
	local channels = TextChatService:FindFirstChild("TextChannels")
	local general = channels and channels:FindFirstChild("RBXGeneral")
	if general and general:IsA("TextChannel") then
		general:DisplaySystemMessage(message)
	end
end)

local lastFood = 1
remotes.Ding.OnClientEvent:Connect(function(who: Player, level: number)
	Stations.ding(who)
	if who == player then
		local cap = Config.levelCap(player:GetAttribute("Rebirths") :: number)
		local food = Progress.foodIndex(level / cap)
		if level >= cap then
			Hud.toast("DONE! As lucky as it gets", nil, 2.5, true)
		elseif food > lastFood then
			Hud.toast(Foods.Foods[food].Name .. "! Luckier too", nil, 1.6, true)
		end
		lastFood = food
	end
end)

local function skipScene()
	send("SkipScene")
end
-- Turn the camera to what matters: your dinner while waiting, your queue while serving.
local function lookPast(facing: CFrame, height: number)
	workspace.CurrentCamera.CFrame = CFrame.lookAt((facing * CFrame.new(0, height, 10)).Position, (facing * CFrame.new(0, 1, 0)).Position)
end
local function faceCustomers()
	local kitchen = player:GetAttribute("Kitchen") :: number?
	if player:GetAttribute("Serving") and kitchen then
		lookPast(Config.serveStand(kitchen) * CFrame.new(0, 3, 0), 7)
	end
end
player:GetAttributeChangedSignal("Serving"):Connect(faceCustomers)

-- One roll as serving starts...
remotes.Rolled.OnClientEvent:Connect(function(result: Config.Rolled)
	if not result.auto then
		Hud.startRun(result)
		Rush.roll(result)
	end
	if result.scene then
		Cutscene.play(result, skipScene)
		faceCustomers()
	end
	if not result.auto then
		Rolls.show(result, result.scene)
		if result.scene then
			Rush.celebrate(result)
		end
	elseif not result.scene then
		local roll = Config.Rolls[result.tier]
		Hud.toast(string.format("Auto-Serve rolled 1 in %s: %s, %s Tips", Format.commas(result.roll), roll.name, Format.times(roll.mult)), roll.color, Config.ROLL_CLIMB + Config.RESULT_HOLD)
	end
end)
-- ...and then the customers.
remotes.Served.OnClientEvent:Connect(function(result: Config.Served)
	if not result.auto then
		Hud.showRun(result)
		Rush.served(result)
	elseif result.over then
		Hud.toast(string.format("Auto-Serve: %d served, +%s Tips", result.n, Format.number(result.total)), SERVED_COLOR, 2)
	end
end)

remotes.Overloaded.OnClientEvent:Connect(function(stage: string, who: Player, tier: number, newTier: number?)
	if stage == "Start" then
		Chamber.start(tier)
		return
	end
	Chamber.boom(tier)
	if who == player then
		Panels.close()
		Hud.flash()
		Hud.toast("BOOM! +1 Golden Fork", BOOM_COLOR, 2.6)
		task.delay(2.8, function()
			if newTier == tier then
				Hud.toast("+10% Heat and Flavour, +5 level cap", nil, 3)
			end
		end)
	end
end)

remotes.Makeover.OnClientEvent:Connect(function(kitchen: number, tier: number, who: Player)
	Stations.makeover(kitchen)
	if who == player then
		Hud.toast("New kitchen: " .. Config.Tiers[tier].name .. "!", nil, 4)
	end
end)

RunService.RenderStepped:Connect(function(dt)
	Stations.update(dt)
	Rush.update(dt)
	People.update()
	Scenery.update(dt)
	Rolls.update()
	Buddies.update(dt)
	Carry.update()
	Chamber.update()
	Overhead.update()
	Footsteps.update(dt)
end)

-- Over the shoulder, so you can see what is going round in there.
player:GetAttributeChangedSignal("Waiting"):Connect(function()
	local kitchen = player:GetAttribute("Kitchen") :: number?
	if player:GetAttribute("Waiting") and kitchen then
		local turn = if kitchen % 2 == 1 then 0.5 else -0.5
		lookPast(Config.kitchenCFrame(kitchen) * Config.STATION * Config.STAND * CFrame.new(0, 3, 0) * CFrame.Angles(0, turn, 0), 5)
	end
end)
Hud.act = function(action: string)
	Sounds.play("beep")
	send(action)
	if action == "Serve" and player:GetAttribute("HasMeal") then
		task.wait(0.3)
		lookPast(Config.OVERLOAD_STAND * CFrame.new(0, 3, 0), 4)
	end
end

player:GetAttributeChangedSignal("Overloading"):Connect(function()
	local character = player.Character
	if player:GetAttribute("Overloading") and character then
		lookPast(CFrame.lookAt(character:GetPivot().Position, (Config.Chamber.cframe * Config.OVERLOAD_MICROWAVE * CFrame.new(0, 0, 0)).Position * Vector3.new(1, 0, 1) + Vector3.yAxis * character:GetPivot().Position.Y), 4)
	end
end)

remotes.Home.OnClientEvent:Connect(function(kitchen: number)
	local frame = Config.kitchenCFrame(kitchen)
	workspace.CurrentCamera.CFrame = CFrame.lookAt((frame * CFrame.new(0, 8, -20)).Position, (frame * CFrame.new(0, 5, 0)).Position)
end)

-- With streaming, parts of the restaurant can turn up late. Only what needs them waits for them, not the whole screen.
local serve: ProximityPrompt? = nil
local dial: ProximityPrompt? = nil
local function refreshDial()
	if dial then
		dial.Enabled = not player:GetAttribute("Overloading")
	end
end
player:GetAttributeChangedSignal("Overloading"):Connect(refreshDial)
task.spawn(function()
	serve = diner:WaitForChild("Dinner Rush"):WaitForChild("ServePad"):WaitForChild("Serve") :: ProximityPrompt
end)
task.spawn(function()
	dial = diner:WaitForChild("Overload Chamber"):WaitForChild("Dial"):WaitForChild("Overload") :: ProximityPrompt
	refreshDial()
end)

-- The counter only offers to serve what you could serve.
local function refreshServe()
	if not serve then
		return
	end
	local level, rebirths = player:GetAttribute("Level") :: number?, player:GetAttribute("Rebirths") :: number?
	serve.Enabled = level ~= nil and rebirths ~= nil and not Config.isFrozen(rebirths, level) and not player:GetAttribute("Serving")
	local spokenFor = player:GetAttribute("HasMeal") and rebirths and level and level >= Config.levelCap(rebirths)
	serve.ActionText = if spokenFor then "Serve it anyway?" else "Serve your dinner"
	serve.ObjectText = if spokenFor then "It is for the Overload" else "Luck " .. Format.times(player:GetAttribute("Luck") :: number? or 1)
end

Hud.intro()
task.spawn(Images.preload)
-- Returning players see today's reward once the logo is gone; brand new ones get to play first.
task.delay(3.6, function()
	if Panels.dailyReady() and not Hud.menuOpen and (player:GetAttribute("Rebirths") :: number? or 0) > 0 then
		Panels.toggle("Daily")
	end
end)
while true do
	Hud.update()
	Panels.update()
	refreshServe()
	task.wait(0.1)
end
