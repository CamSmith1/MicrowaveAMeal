--!strict
-- Food Buddies trotting behind each player, and the Aroma coming off them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ModelBuilder = require(Shared.ModelBuilder)
local BuddyModels = require(Shared.Models.Buddies)

local HIDE_DISTANCE = 70 -- keeps crowded kitchens light on phones
local OFFSETS = { Vector3.new(-2.6, 0, 3), Vector3.new(0, 0, 4), Vector3.new(2.6, 0, 3), Vector3.new(0, 0, 6.6) }
local GOLD, BURNT = Color3.fromRGB(255, 200, 40), Color3.fromRGB(34, 26, 24)

type Follower = { model: Model, at: CFrame }
type Group = { key: string, followers: { Follower } }

local Buddies = {}
local groups: { [Player]: Group } = {}
local folder = Instance.new("Folder")
folder.Name = "Buddies"
folder.Parent = workspace

function Buddies.build(key: string): Model?
	local _, rarity, grade = Config.parseItem(key)
	if not rarity then
		return nil
	end
	local data = BuddyModels.Buddies[rarity]
	local model = ModelBuilder.build(data.Name, data.Parts)
	if grade and grade > 1 then
		for _, piece in model:GetChildren() do
			-- Eyes and mouths stay dark so the face still reads.
			if piece:IsA("BasePart") and piece.Name ~= "Root" and not piece.Name:lower():find("eye") and not piece.Name:lower():find("mouth") then
				piece.Color = piece.Color:Lerp(if grade == 2 then GOLD else BURNT, 0.75)
				piece.Material = if grade == 2 then Enum.Material.Metal else Enum.Material.Slate
			end
		end
	end
	return model
end

local function clear(player: Player)
	local group = groups[player]
	if group then
		groups[player] = nil
		for _, follower in group.followers do
			follower.model:Destroy()
		end
	end
end

local function updateAroma(player: Player, root: BasePart)
	local key = player:GetAttribute("Aroma") :: string? or ""
	local cloud = root:FindFirstChild("AromaCloud") :: ParticleEmitter?
	local _, rarity = Config.parseItem(key)
	if not rarity then
		if cloud then
			cloud:Destroy()
		end
		return
	end
	if not cloud then
		cloud = Instance.new("ParticleEmitter")
		local new = cloud :: ParticleEmitter
		new.Name = "AromaCloud"
		new.Texture = "rbxasset://textures/particles/smoke_main.dds"
		new.Lifetime = NumberRange.new(1.2, 2)
		new.Speed = NumberRange.new(0.6, 1.6)
		new.SpreadAngle = Vector2.new(40, 40)
		new.Size = NumberSequence.new(0.6, 1.8)
		new.Transparency = NumberSequence.new(0.6, 1)
		new.LightEmission = 0.4
		new.Rate = 5
		new.Parent = root
	end
	(cloud :: ParticleEmitter).Color = ColorSequence.new(Config.Rarities[rarity].color)
end

function Buddies.update(dt: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local near = root and (player == Players.LocalPlayer or (root.Position - eye).Magnitude < HIDE_DISTANCE)
		if not root or not near then
			clear(player)
			continue
		end
		updateAroma(player, root)

		local key = player:GetAttribute("Equipped") :: string? or ""
		local _, yaw = root.CFrame:ToOrientation()
		local frame = CFrame.new(root.Position.X, Config.FLOOR_Y + 0.2, root.Position.Z) * CFrame.Angles(0, yaw, 0)
		local group = groups[player]
		if not group or group.key ~= key then
			clear(player)
			group = { key = key, followers = {} }
			for _, item in key:split(",") do
				local model = Buddies.build(item)
				if model then
					model.Parent = folder
					table.insert(group.followers, { model = model, at = frame })
				end
			end
			groups[player] = group
		end
		for i, follower in group.followers do
			local goal = frame * CFrame.new(OFFSETS[i] or OFFSETS[1])
			local moving = (goal.Position - follower.at.Position).Magnitude > 0.6
			follower.at = follower.at:Lerp(goal, 1 - math.exp(-dt * 6))
			local pace = if moving then 14 else 3
			local hop = math.abs(math.sin(os.clock() * pace + i)) * (if moving then 0.6 else 0.12)
			follower.model:PivotTo(follower.at * CFrame.new(0, hop, 0))
		end
	end
	for player in groups do
		if player.Parent == nil then
			clear(player)
		end
	end
end

return Buddies
