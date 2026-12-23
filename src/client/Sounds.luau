--!strict
-- Every one-shot and looping effect. Ids are from ProSoundEffects, the effects library Roblox
-- licenses for any experience; "file" sounds ship inside the Roblox client.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

type Spec = { id: number?, file: string?, volume: number, speed: number, looped: boolean? }
local SPECS: { [string]: Spec } = {
	-- Microwave
	door = { id = 9117179308, volume = 0.5, speed = 1.35 }, -- oven door, open and close
	key = { id = 9118777141, volume = 0.25, speed = 1.2 }, -- keypad beep
	hum = { id = 9125446543, volume = 0.35, speed = 1.3, looped = true },
	sizzle = { id = 9114542880, volume = 0.1, speed = 1, looped = true },
	popping = { id = 9117845894, volume = 0.16, speed = 1, looped = true },
	ding = { id = 9114058992, volume = 0.4, speed = 1.25 }, -- bell
	done = { id = 9113084028, volume = 0.22, speed = 1 }, -- "your food is ready" beeps
	-- Overload
	zap = { id = 9116275998, volume = 0.35, speed = 1 },
	alarm = { id = 9113087385, volume = 0.14, speed = 1, looped = true },
	explosion = { file = "impact_explosion_03.mp3", volume = 1, speed = 0.9 },
	shatter = { id = 9116279918, volume = 0.6, speed = 0.8 },
	powerdown = { id = 9117871125, volume = 0.35, speed = 0.9 },
	-- Kitchen makeover
	whoosh = { id = 9120718279, volume = 0.6, speed = 0.9 },
	-- Menus and the diner
	beep = { id = 9114214826, volume = 0.35, speed = 1.2 }, -- button click
	fail = { id = 9117869243, volume = 0.25, speed = 1 },
	tip = { file = "volume_slider.ogg", volume = 0.6, speed = 2.1 },
}

local Sounds = {}
Sounds.Specs = SPECS

function Sounds.create(name: string, parent: Instance?): Sound
	local spec = SPECS[name]
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = if spec.id then "rbxassetid://" .. spec.id else "rbxasset://sounds/" .. spec.file :: string
	sound.Volume = spec.volume
	sound.PlaybackSpeed = spec.speed
	sound.Looped = spec.looped or false
	sound.RollOffMinDistance = 10
	sound.RollOffMaxDistance = 60
	sound.Parent = parent or SoundService
	return sound
end

function Sounds.play(name: string, parent: Instance?, speedScale: number?)
	local sound = Sounds.create(name, parent)
	sound.PlaybackSpeed *= speedScale or 1
	sound:Play()
	Debris:AddItem(sound, 6)
end

return Sounds
