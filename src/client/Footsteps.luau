--!strict
-- One footstep per stride for every nearby player, pitched to suit the floor underfoot.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

-- "Foot Stomp 1-7" by ProSoundEffects, from Roblox's licensed effects library.
local IDS = { 9114523161, 9114523351, 9114523345, 9114523358, 9114523636, 9114523612, 9114523629 }
local STRIDE = 5 -- studs per step
local HEARING = 60

type Surface = { volume: number, speed: number }
local TILE: Surface = { volume = 0.32, speed = 1.35 }
local SURFACES: { [Enum.Material]: Surface } = {
	[Enum.Material.WoodPlanks] = { volume = 0.4, speed = 1.05 },
	[Enum.Material.Wood] = { volume = 0.4, speed = 1.05 },
	[Enum.Material.Fabric] = { volume = 0.18, speed = 0.9 },
	[Enum.Material.Metal] = { volume = 0.4, speed = 1.6 },
}

type Walker = { root: BasePart, sounds: { Sound }, travelled: number, last: number, airborne: boolean }

local Footsteps = {}
local walkers: { [Player]: Walker } = {}

local group = Instance.new("SoundGroup")
group.Name = "Footsteps"
group.Parent = SoundService

local function newWalker(root: BasePart): Walker
	local sounds = {}
	for i, id in IDS do
		local sound = Instance.new("Sound")
		sound.Name = "Footstep" .. i
		sound.SoundId = "rbxassetid://" .. id
		sound.RollOffMinDistance = 12
		sound.RollOffMaxDistance = HEARING
		sound.SoundGroup = group
		sound.Parent = root
		sounds[i] = sound
	end
	return { root = root, sounds = sounds, travelled = 0, last = 0, airborne = false }
end

local function step(walker: Walker, humanoid: Humanoid, weight: number)
	local index = math.random(#walker.sounds - 1)
	if index >= walker.last then
		index += 1 -- never the same step twice in a row
	end
	local sound = walker.sounds[index]
	if not sound or not sound.IsLoaded then
		return
	end
	walker.last = index
	-- Ours replaces Roblox's looping run sound, but only once ours has loaded.
	local default = walker.root:FindFirstChild("Running")
	if default and default:IsA("Sound") then
		default.Volume = 0
	end
	local surface = SURFACES[humanoid.FloorMaterial] or TILE
	sound.Volume = surface.volume * weight * (0.85 + math.random() * 0.3)
	sound.PlaybackSpeed = surface.speed * (0.93 + math.random() * 0.14)
	sound:Play()
end

function Footsteps.update(dt: number)
	local ear = workspace.CurrentCamera.CFrame.Position
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or (root.Position - ear).Magnitude > HEARING then
			continue
		end
		local walker = walkers[player]
		if not walker or walker.root ~= root then
			walker = newWalker(root)
			walkers[player] = walker
		end
		local velocity = root.AssemblyLinearVelocity
		local speed = Vector2.new(velocity.X, velocity.Z).Magnitude
		if humanoid.FloorMaterial == Enum.Material.Air then
			walker.airborne = true
		elseif walker.airborne then
			walker.airborne = false
			walker.travelled = 0
			step(walker, humanoid, 1.5) -- landing
		elseif speed > 2 then
			walker.travelled += speed * dt
			if walker.travelled >= STRIDE then
				walker.travelled %= STRIDE
				step(walker, humanoid, 1)
			end
		else
			walker.travelled = STRIDE * 0.7 -- so the first step lands soon after setting off
		end
	end
	for player in walkers do
		if player.Parent == nil then
			walkers[player] = nil
		end
	end
end

return Footsteps
