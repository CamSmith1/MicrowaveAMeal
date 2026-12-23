--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Config = require(Shared.Config)
local Images = require(script.Images)
local Hud = require(script.Hud)
local Panels = require(script.Panels)
local Scenery = require(script.Scenery)
local Stations = require(script.Stations)
local Overhead = require(script.Overhead)
local Rush = require(script.Rush)
local Buddies = require(script.Buddies)
local Moments = require(script.Moments)
local Surge = require(script.Surge)
local Chamber = require(script.Chamber)
local Sounds = require(script.Sounds)
local Footsteps = require(script.Footsteps)
local Music = require(script.Music)
local Prompts = require(script.Prompts)

local player = Players.LocalPlayer
local diner = workspace:WaitForChild("Diner")
local BOOM_COLOR = Color3.fromRGB(255, 120, 60)

local function send(action: string, a: any?, b: any?, c: any?)
	remotes.Request:FireServer(action, a, b, c)
end

Panels.start(send)
Hud.goAgain = function()
	Sounds.play("beep")
	send("GoAgain")
end
Hud.toggleMusic = function()
	Sounds.play("beep")
	send("Music")
end
Prompts.start()
Moments.start(remotes.Moment, send)
Surge.start(diner)
Scenery.start(Panels.openSpin)
Stations.start(diner:WaitForChild("Stations"))

remotes.Profile.OnClientEvent:Connect(function(data: Config.Data, canSpin: boolean)
	Panels.setData(data, canSpin)
	Scenery.refresh(data)
	Music.set(not data.MusicOff)
	Hud.setMusic(not data.MusicOff)
end)
remotes.SpinResult.OnClientEvent:Connect(Panels.result)
remotes.Notify.OnClientEvent:Connect(function(message: string)
	Hud.toast(message, nil, 3)
end)

remotes.Announce.OnClientEvent:Connect(function(message: string)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local general = channels and channels:FindFirstChild("RBXGeneral")
	if general and general:IsA("TextChannel") then
		general:DisplaySystemMessage(message)
	end
end)

remotes.Ding.OnClientEvent:Connect(function(who: Player, level: number)
	Stations.ding(who)
	if who == player then
		if level >= Config.levelCap(player:GetAttribute("Rebirths") :: number) then
			Hud.toast("DONE! Max level reached", nil, 2.5, true)
		elseif level % 5 == 0 then
			Hud.toast("Level " .. level .. "! More Flavour", nil, 1.4, true)
		end
	end
end)

remotes.Served.OnClientEvent:Connect(function(n: number, pleased: boolean, tips: number, total: number, auto: boolean)
	if auto then
		if not pleased then
			Hud.toast(string.format("Auto-Serve: %d customers served", n - 1), Color3.fromRGB(140, 240, 110), 1.6)
		end
		return
	end
	Hud.showRun(n, pleased, total)
	Rush.served(n, pleased, tips)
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
	Buddies.update(dt)
	Chamber.update()
	Overhead.update()
	Footsteps.update(dt)
end)

-- Turn the camera to what matters: your dinner while waiting, your queue while serving.
local function lookPast(facing: CFrame, height: number)
	workspace.CurrentCamera.CFrame = CFrame.lookAt((facing * CFrame.new(0, height, 10)).Position, (facing * CFrame.new(0, 1, 0)).Position)
end
player:GetAttributeChangedSignal("Waiting"):Connect(function()
	local character = player.Character
	if player:GetAttribute("Waiting") and character then
		lookPast(character:GetPivot(), 4.5)
	end
end)
player:GetAttributeChangedSignal("Serving"):Connect(function()
	local character = player.Character
	if player:GetAttribute("Serving") and character then
		lookPast(Config.Diner.cframe.Rotation + character:GetPivot().Position, 7)
	end
end)

player:GetAttributeChangedSignal("Overloading"):Connect(function()
	local character = player.Character
	if player:GetAttribute("Overloading") and character then
		lookPast(CFrame.lookAt(character:GetPivot().Position, (Config.Chamber.cframe * Config.OVERLOAD_MICROWAVE * CFrame.new(0, 0, 0)).Position * Vector3.new(1, 0, 1) + Vector3.yAxis * character:GetPivot().Position.Y), 4)
	end
end)

remotes.Home.OnClientEvent:Connect(function(kitchen: number)
	local frame = Config.kitchenCFrame(kitchen)
	workspace.CurrentCamera.CFrame = CFrame.lookAt((frame * CFrame.new(0, 9, -32)).Position, (frame * CFrame.new(0, 4, 0)).Position)
end)

local dial = diner:WaitForChild("Overload Chamber"):WaitForChild("Dial"):WaitForChild("Overload") :: ProximityPrompt
player:GetAttributeChangedSignal("Overloading"):Connect(function()
	dial.Enabled = not player:GetAttribute("Overloading")
end)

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
	Moments.update()
	task.wait(0.1)
end
