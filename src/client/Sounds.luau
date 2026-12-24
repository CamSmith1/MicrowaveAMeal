--!strict
-- Every one-shot and looping effect. Ids are from ProSoundEffects, the effects library Roblox
-- licenses for any experience; "file" sounds ship inside the Roblox client. The drum roll and the
-- winning stings are from APMOfficial, the music library with the same kind of licence.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

type Spec = { id: number?, file: string?, volume: number, speed: number, looped: boolean?, skip: number? } -- skip: seconds of silence at the front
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
	-- Things to do while waiting
	fly = { id = 9114505206, volume = 0.3, speed = 1, looped = true },
	ice = { id = 9114858583, volume = 0.5, speed = 1.3 },
	squeak = { id = 9118740884, volume = 0.3, speed = 1.2 },
	-- Cutscenes for big rolls
	drumroll = { id = 1842251033, volume = 0.5, speed = 1 },
	boom = { id = 9125484367, volume = 0.8, speed = 1 },
	fireworks = { id = 9114447096, volume = 0.45, speed = 1 },
	tada = { id = 1846251193, volume = 0.5, speed = 1, skip = 0.35 }, -- "Jackpot Mania: Win"
	jackpot = { id = 1846251212, volume = 0.5, speed = 1, skip = 0.35 }, -- "Jackpot Mania: Star Prize"
	winner = { id = 1844584698, volume = 0.5, speed = 1, skip = 0.25 },
	prize = { id = 1845411858, volume = 0.5, speed = 1 }, -- "Top Prize"
	triumph = { id = 1836473422, volume = 0.55, speed = 1 }, -- "Victory Fanfare Sting"
	hallelujah = { id = 1835800453, volume = 0.6, speed = 1 }, -- "Messiah Hallelujah"
	static = { id = 9120426781, volume = 0.4, speed = 1 },
	buzzer = { id = 9113086633, volume = 0.3, speed = 0.7 },
	wormhole = { id = 9119436998, volume = 0.6, speed = 1 },
	musicbox = { id = 103933383899557, volume = 0.6, speed = 1 }, -- "Fairy Music Box"
	vend = { id = 9113704199, volume = 0.6, speed = 1 },
	steam = { id = 9116495722, volume = 0.45, speed = 1 },
	-- Menus and the diner
	register = { id = 9113728049, volume = 0.45, speed = 1.1 }, -- cash register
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
	sound.TimePosition = spec.skip or 0
	sound.RollOffMinDistance = 10
	sound.RollOffMaxDistance = 60
	sound.Parent = parent or SoundService
	return sound
end

function Sounds.play(name: string, parent: Instance?, speedScale: number?, volumeScale: number?)
	local sound = Sounds.create(name, parent)
	sound.PlaybackSpeed *= speedScale or 1
	sound.Volume *= volumeScale or 1
	sound:Play()
	Debris:AddItem(sound, 6)
end

return Sounds
