--!strict
-- Player saves through ProfileStore: session locked, so progress cannot be lost or copied.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local ProfileStore = require(script.Parent.Libs.ProfileStore)

local TEMPLATE: Config.Data = {
	Level = 1,
	Heat = 0,
	Care = 0,
	Tips = 0,
	Rebirths = 0,
	Forks = 0,
	HasMeal = false,
	Upgrades = { Stool = 0, Lead = 0, Seasoning = 0, TipJar = 0, Ladle = 0, Cookies = 0 },
	Perks = { HeadStart = 0, DeepPockets = 0, HotLeftovers = 0, LongLeftovers = 0, QuickService = 0, FourLeaf = 0, LuckyFork = 0, FourthBuddy = 0 },
	Buddies = {},
	Aromas = {},
	Equipped = {},
	Aroma = "",
	Pity = {},
	Passes = {},
	RushDone = false,
	BestRoll = 0,
	MusicOff = false,
	LastSeen = 0,
	Daily = { Day = 0, Streak = 0 },
	Found = {},
	Secrets = {},
	Seen = {},
}

local store: any = ProfileStore.New("MicrowaveAMeal_v2", TEMPLATE)
-- An unpublished place has no DataStores: play from memory.
if game.GameId == 0 then
	store = store.Mock
elseif RunService:IsStudio() then
	-- Studio tests must never touch live saves.
	store = ProfileStore.New("MicrowaveAMeal_v2_studio", TEMPLATE)
end

local Saves = {}

-- Yields. Returns nil if the player left or another server still holds the save.
function Saves.load(player: Player, onLost: () -> ()): any
	local profile = store:StartSessionAsync("player_" .. player.UserId, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not profile then
		return nil
	end
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	profile.OnSessionEnd:Connect(onLost)
	if player.Parent ~= Players then
		profile:EndSession()
		return nil
	end
	return profile
end

return Saves
