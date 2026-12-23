--!strict
-- Shuffled background music. The on/off choice is stored in the player's save.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

-- By APMOfficial, the production library Roblox licenses for use in any experience.
local TRACKS = {
	1837070127, -- Prima Bossa Nova
	1845764031, -- Bossa Nova Party
	1839331078, -- Bossa Nova
	1843640051, -- Nova Bossa Nova
	9043921564, -- A Dream Of Bossa Nova
	1846207861, -- A Touch Of Bossa Nova
}
local VOLUME = 0.22

local Music = {}
local enabled = false
local quiet = false -- turned down behind a cutscene
local queue: { number } = {}
local last = 0

local sound = Instance.new("Sound")
sound.Name = "BackgroundMusic"
sound.Volume = 0
sound.Parent = SoundService

local function nextTrack()
	if #queue == 0 then
		queue = table.clone(TRACKS)
		Random.new():Shuffle(queue)
		if queue[#queue] == last then
			queue[1], queue[#queue] = queue[#queue], queue[1]
		end
	end
	last = table.remove(queue) :: number
	sound.SoundId = "rbxassetid://" .. last
	sound.TimePosition = 0
	sound:Play()
end
sound.Ended:Connect(nextTrack)

local function volume(): number
	return if not enabled then 0 elseif quiet then VOLUME * 0.15 else VOLUME
end

function Music.duck(on: boolean)
	quiet = on
	TweenService:Create(sound, TweenInfo.new(0.4), { Volume = volume() }):Play()
end

function Music.set(on: boolean)
	if on == enabled then
		return
	end
	enabled = on
	if on then
		if sound.SoundId == "" then
			nextTrack()
		else
			sound:Resume()
		end
	end
	local fade = TweenService:Create(sound, TweenInfo.new(0.8), { Volume = volume() })
	fade.Completed:Once(function()
		if not enabled then
			sound:Pause()
		end
	end)
	fade:Play()
end

-- A track that will not load must not leave the room silent.
task.spawn(function()
	while true do
		task.wait(12)
		if enabled and not sound.IsLoaded then
			nextTrack()
		end
	end
end)

return Music
