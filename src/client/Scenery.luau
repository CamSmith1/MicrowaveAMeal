--!strict
-- Things in the world that look different to each player: tiles, machines and odds signs.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local ModelBuilder = require(Shared.ModelBuilder)
local Props = require(Shared.Models.Buddies)
local Posters = require(Shared.Posters)
local Images = require(script.Parent.Images)

local Scenery = {}

local function onTagged(tag: string, callback: (BasePart) -> ())
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance)
		callback(instance :: BasePart)
	end)
	for _, instance in CollectionService:GetTagged(tag) do
		callback(instance :: BasePart)
	end
end

local function surface(target: BasePart, face: Enum.NormalId, pixels: number): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixels
	gui.LightInfluence = 1
	gui.Parent = target
	return gui
end

local function tile(target: BasePart, image: string, face: Enum.NormalId, studs: number, pixels: number?)
	local density = pixels or 20
	local label = Instance.new("ImageLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.ScaleType = Enum.ScaleType.Tile
	label.TileSize = UDim2.fromOffset(studs * density, studs * density)
	label.Parent = surface(target, face, density)
	Images.apply(label, image)
end

local function label(parent: Instance, position: UDim2, size: UDim2, content: string, color: Color3): TextLabel
	local text = Instance.new("TextLabel")
	text.Position = position
	text.Size = size
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = color
	text.Text = content
	text.Parent = parent
	return text
end

-- A sunburst, a piece of the game's own art and some advice.
local function drawPoster(face: BasePart)
	local poster = Posters[face:GetAttribute("Poster") :: number]
	local gui = surface(face, Enum.NormalId.Front, 50)
	gui.LightInfluence = 0.5
	gui.ClipsDescendants = true
	local paper = Instance.new("Frame")
	paper.Size = UDim2.fromScale(1, 1)
	paper.BackgroundColor3 = poster.paper
	paper.BorderSizePixel = 0
	paper.Parent = gui
	for i = 0, 7 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.52)
		ray.Size = UDim2.fromScale(0.94, 0.045)
		ray.Rotation = i * 22.5
		ray.BackgroundColor3 = poster.ray
		ray.BorderSizePixel = 0
		ray.Parent = paper
	end
	local disc = Instance.new("Frame")
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromScale(0.5, 0.52)
	disc.Size = UDim2.fromScale(0.72, 0.72)
	disc.SizeConstraint = Enum.SizeConstraint.RelativeXX
	disc.BackgroundColor3 = poster.ray
	disc.Parent = paper
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = disc
	local art = Instance.new("ImageLabel")
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.9, 0.9)
	art.BackgroundTransparency = 1
	art.ScaleType = Enum.ScaleType.Fit
	art.Parent = disc
	Images.apply(art, poster.picture)
	local function words(y: number, height: number, content: string, color: Color3)
		local line = label(paper, UDim2.fromScale(0.07, y), UDim2.fromScale(0.86, height), content, color)
		line.Font = Enum.Font.LuckiestGuy
		local outline = Instance.new("UIStroke")
		outline.Thickness = 5
		outline.Color = Color3.fromRGB(46, 24, 18)
		outline.Parent = line
	end
	words(0.045, 0.2, poster.top, Color3.fromRGB(255, 243, 219))
	words(0.81, 0.14, poster.bottom, Color3.fromRGB(255, 205, 74))
end

type Board = { machine: number, title: TextLabel, odds: { TextLabel } }
local boards: { Board } = {}

function Scenery.start(openSpin: (string, number) -> ())
	onTagged("FloorTexture", function(floor)
		tile(floor, "tex_floor", Enum.NormalId.Top, 12)
	end)
	onTagged("WallTexture", function(wall)
		tile(wall, "tex_wall", Enum.NormalId.Front, 9)
	end)

	onTagged("PathTexture", function(path)
		tile(path, "tex_path", Enum.NormalId.Top, 16, 14)
	end)
	onTagged("Picture", function(frame)
		local gui = surface(frame, Enum.NormalId.Front, 20)
		gui.LightInfluence = if frame:GetAttribute("Glow") then 0 else 0.8
		local picture = Instance.new("ImageLabel")
		picture.Size = UDim2.fromScale(1, 1)
		picture.BackgroundTransparency = 1
		picture.ScaleType = Enum.ScaleType.Crop
		picture.Parent = gui
		Images.apply(picture, frame:GetAttribute("Image") :: string)
	end)

	onTagged("Poster", drawPoster)

	onTagged("SpinMachine", function(block)
		local kind, index = block:GetAttribute("Kind") :: string, block:GetAttribute("Machine") :: number
		local data = if kind == "Buddy" then Props.Vending else Props.SpiceRack
		local model = ModelBuilder.build(data.Name, data.Parts)
		local body = model:FindFirstChild("Body") :: BasePart?
		if body then
			body.Color = Config.Machines[index].color
		end
		model:PivotTo(block.CFrame * CFrame.new(0, -block.Size.Y / 2, 0))
		model.Parent = workspace
		local prompt = block:WaitForChild("Spin") :: ProximityPrompt
		prompt.Triggered:Connect(function()
			openSpin(kind, index)
		end)
	end)

	onTagged("OddsBoard", function(board)
		local index = board:GetAttribute("Machine") :: number
		local machine = Config.Machines[index]
		local gui = surface(board, Enum.NormalId.Front, 40)
		gui.LightInfluence = 0.1
		local title = label(gui, UDim2.fromScale(0.03, 0.03), UDim2.fromScale(0.94, 0.17), "", Color3.fromRGB(255, 205, 74))
		local odds = {}
		for i, rarity in Config.Rarities do
			odds[i] = label(gui, UDim2.fromScale(if i <= 3 then 0.03 else 0.51, 0.25 + ((i - 1) % 3) * 0.24), UDim2.fromScale(0.46, 0.2), "", rarity.color)
			odds[i].TextXAlignment = Enum.TextXAlignment.Left
		end
		title.Text = machine.name
		table.insert(boards, { machine = index, title = title, odds = odds })
	end)
end

function Scenery.refresh(data: Config.Data)
	local odds = Config.odds(Config.luck(data))
	for _, board in boards do
		local machine = Config.Machines[board.machine]
		board.title.Text = if data.Rebirths < machine.rebirths
			then string.format("%s: opens at %d rebirths", machine.name, machine.rebirths)
			else string.format("%s: %s Tips", machine.name, Format.number(machine.cost))
		for i, rarity in Config.Rarities do
			board.odds[i].Text = string.format("%s %.4g%%  +%s", rarity.name, odds[i], tostring(rarity.buddy * machine.mult))
		end
	end
	-- Prompts on your own screen say what the meal costs you.
	local diner = workspace:FindFirstChild("Diner")
	local meal = diner and diner:FindFirstChild("BuyMeal", true)
	if meal and meal:IsA("ProximityPrompt") then
		meal.ActionText = if data.HasMeal then "Already bought" else "Buy for " .. Format.number(Config.mysteryCost(data.Rebirths)) .. " Tips"
	end
end

return Scenery
