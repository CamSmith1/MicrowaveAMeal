--!strict
-- The microwave timer over each player's head, and the arrow that teaches the loop.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local Progress = require(script.Parent.Progress)

local Overhead = {}
type Timer = { gui: BillboardGui, text: TextLabel, fill: Frame }
local timers: { [Player]: Timer } = {}

local function newTimer(): Timer
	local gui = Instance.new("BillboardGui")
	gui.Name = "MicrowaveTimer"
	gui.Size = UDim2.fromScale(3.6, 1.3)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 80
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(10, 26, 22)
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.2, 0)
	corner.Parent = frame
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(0.9, 0.66)
	text.Position = UDim2.fromScale(0.05, 0.04)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.Code
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(60, 240, 130)
	text.Parent = frame
	local track = Instance.new("Frame")
	track.Size = UDim2.fromScale(0.86, 0.13)
	track.Position = UDim2.fromScale(0.07, 0.76)
	track.BackgroundColor3 = Color3.fromRGB(30, 62, 52)
	track.BorderSizePixel = 0
	track.Parent = frame
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Color3.fromRGB(255, 176, 46)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	return { gui = gui, text = text, fill = fill }
end

local function updateTimers()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local head = character and character:FindFirstChild("Head")
		local level = player:GetAttribute("Level") :: number?
		if head and level then
			local timer = timers[player]
			if not timer or timer.gui.Parent ~= head then
				if timer then
					timer.gui:Destroy()
				end
				timer = newTimer()
				timer.gui.Adornee = head :: BasePart
				timer.gui.Parent = head
				timers[player] = timer
			end
			timer.gui.Enabled = not player:GetAttribute("Serving") and (player:GetAttribute("Waiting") == true or Progress.atCap(player))
			if Progress.atCap(player) then
				timer.text.Text = "DONE"
				timer.fill.Size = UDim2.fromScale(1, 1)
			else
				local need = Config.heatForLevel(player:GetAttribute("Rebirths") :: number, level)
				timer.text.Text = Format.clock(Progress.secondsLeft(player))
				timer.fill.Size = UDim2.fromScale(math.clamp((player:GetAttribute("Heat") :: number) / need, 0, 1), 1)
			end
		end
	end
	for player, timer in timers do
		if player.Parent == nil then
			timer.gui:Destroy()
			timers[player] = nil
		end
	end
end

-- Tutorial arrow: a dotted beam along the floor -------------------------------------------
local target = Instance.new("Attachment")
target.Name = "GuideTarget"
target.Parent = workspace.Terrain
local start = Instance.new("Attachment")
start.Name = "GuideStart"
start.Parent = workspace.Terrain
local beam = Instance.new("Beam")
beam.Attachment0 = start
beam.Attachment1 = target
beam.Width0 = 0.6
beam.Width1 = 1.6
beam.FaceCamera = true
beam.LightEmission = 0.6
beam.LightInfluence = 0
beam.Color = ColorSequence.new(Color3.fromRGB(255, 196, 60), Color3.fromRGB(255, 96, 50))
beam.Transparency = NumberSequence.new(0.25)
beam.Enabled = false
beam.Parent = workspace.Terrain

local dinerPad = Config.Diner.cframe * CFrame.new(Config.SERVE_CENTRE + Vector3.new(0, 0, 3)) -- the open side of the counter
local mealPad = Config.Chamber.cframe * Config.MEAL_PAD
local dialPad = Config.Chamber.cframe * Config.OVERLOAD_DIAL

local function goal(player: Player): Vector3?
	local rebirths = player:GetAttribute("Rebirths") :: number?
	local level = player:GetAttribute("Level") :: number?
	if not rebirths or not level or rebirths > 1 or player:GetAttribute("Serving") or player:GetAttribute("Overloading") then
		return nil
	end
	if Progress.atCap(player) then
		if player:GetAttribute("HasMeal") then
			return dialPad.Position
		end
		local enough = (player:GetAttribute("Tips") :: number) >= Config.mysteryCost(rebirths)
		return if enough then mealPad.Position else dinerPad.Position
	end
	if rebirths == 0 and level >= Config.FIRST_SERVE_LEVEL and not player:GetAttribute("RushDone") then
		return dinerPad.Position
	end
	if not player:GetAttribute("Waiting") then
		local own = player:GetAttribute("Kitchen") :: number?
		return if own then (Config.kitchenCFrame(own) * Config.STATION * Config.STAND).Position else nil
	end
	return nil
end

function Overhead.update()
	updateTimers()
	local player = Players.LocalPlayer
	local character = player.Character
	local place = goal(player)
	if place and character then
		local from = character:GetPivot().Position
		beam.Enabled = (Vector3.new(place.X, from.Y, place.Z) - from).Magnitude > 6
		start.WorldPosition = Vector3.new(from.X, Config.FLOOR_Y + 0.7, from.Z)
		target.WorldPosition = Vector3.new(place.X, Config.FLOOR_Y + 0.7, place.Z)
	else
		beam.Enabled = false
	end
end

return Overhead
