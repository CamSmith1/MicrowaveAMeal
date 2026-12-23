--!strict
-- A dinner between the microwave and the counter: whoever has a cooked one holds it out in front of them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Progress = require(script.Parent.Progress)

local HIDE_DISTANCE = 90
local HOLD = CFrame.new(0, 0.1, -2.1) -- from the middle of the body
local ARMS = CFrame.Angles(math.rad(82), 0, 0)

type Hands = { dish: string, model: Model, shoulders: { any } }

local Carry = {}
local hands: { [Player]: Hands } = {}

local function drop(player: Player)
	local held = hands[player]
	if held then
		held.model:Destroy()
		hands[player] = nil
	end
end

local function isHolding(player: Player): boolean
	local level, rebirths = player:GetAttribute("Level") :: number?, player:GetAttribute("Rebirths") :: number?
	return level ~= nil
		and rebirths ~= nil
		and not Config.isFrozen(rebirths, level)
		and not (player:GetAttribute("Waiting") or player:GetAttribute("Serving") or player:GetAttribute("Overloading"))
end

function Carry.update()
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not character or not root or not isHolding(player) or (root.Position - eye).Magnitude > HIDE_DISTANCE then
			drop(player)
			continue
		end
		local fraction = (player:GetAttribute("Level") :: number) / Config.levelCap(player:GetAttribute("Rebirths") :: number)
		local dish = Progress.foodIndex(fraction) .. "-" .. tostring(player:GetAttribute("Secret"))
		local held = hands[player]
		if not held or held.dish ~= dish or not held.model:IsDescendantOf(character) then
			drop(player)
			local model = Progress.buildDish(player)
			model.Name = "Dinner"
			model:ScaleTo(0.8)
			model.Parent = character
			local shoulders = {}
			for _, name in { "LeftShoulder", "RightShoulder" } do
				local shoulder = character:FindFirstChild(name, true)
				if shoulder and (shoulder:IsA("Motor6D") or shoulder:IsA("AnimationConstraint")) then
					table.insert(shoulders, shoulder)
				end
			end
			held = { dish = dish, model = model, shoulders = shoulders }
			hands[player] = held
		end
		held.model:PivotTo(root.CFrame * HOLD)
	end
	for player in hands do
		if player.Parent == nil then
			drop(player)
		end
	end
end

-- Arms out, on top of whatever animation is playing.
RunService.PreSimulation:Connect(function()
	for _, held in hands do
		for _, shoulder in held.shoulders do
			shoulder.Transform = ARMS
		end
	end
end)

return Carry
