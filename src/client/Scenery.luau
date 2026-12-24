--!strict
-- Things in the world that clients draw: tiles, pictures, posters, the spin machines and the ceiling fan.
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

-- Once for each, however often it streams out and back in.
function Scenery.onTagged(tag: string, callback: (any) -> ())
	local seen: { [Instance]: boolean } = {}
	local function add(instance: Instance)
		if not seen[instance] then
			seen[instance] = true
			instance.Destroying:Once(function()
				seen[instance] = nil
			end)
			callback(instance)
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	for _, instance in CollectionService:GetTagged(tag) do
		task.spawn(add, instance)
	end
end
local onTagged = Scenery.onTagged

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

local bodies: { BasePart } = {} -- of the spin machines
local fans: { Model } = {}
local meal: ProximityPrompt? = nil -- where the Mystery Meal is sold
local save: Config.Data? = nil

local function refresh()
	if not save then
		return
	end
	-- The machines wear the colour of the best one you have opened.
	for _, body in bodies do
		body.Color = Config.Machines[Config.bestMachine(save.Rebirths)].color
	end
	-- Prompts on your own screen say what the meal costs you.
	if meal then
		meal.ActionText = if save.HasMeal then "Already bought" else "Buy for " .. Format.number(Config.mysteryCost(save.Rebirths)) .. " Tips"
	end
end

function Scenery.start(openSpin: (string) -> ())
	onTagged("FloorTexture", function(floor)
		tile(floor, "tex_floor", Enum.NormalId.Top, 12)
	end)
	onTagged("WallTexture", function(wall)
		tile(wall, "tex_wall", Enum.NormalId.Front, 9)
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
		local kind = block:GetAttribute("Kind") :: string
		local data = if kind == "Buddy" then Props.Vending else Props.SpiceRack
		local model = ModelBuilder.build(data.Name, data.Parts)
		local body = model:FindFirstChild("Body") :: BasePart?
		if body then
			table.insert(bodies, body)
			refresh()
		end
		model:PivotTo(block.CFrame * CFrame.new(0, -block.Size.Y / 2 + 0.1, 0))
		model.Parent = workspace
		local prompt = block:WaitForChild("Spin") :: ProximityPrompt
		prompt.Triggered:Connect(function()
			openSpin(kind)
		end)
	end)

	onTagged("Fan", function(fan)
		table.insert(fans, fan)
	end)

	-- Can turn up after the save does.
	task.spawn(function()
		meal = workspace:WaitForChild("Diner"):WaitForChild("Overload Chamber"):WaitForChild("MealPad"):WaitForChild("BuyMeal") :: ProximityPrompt
		refresh()
	end)
end

function Scenery.update(dt: number)
	for _, fan in fans do
		fan:PivotTo(fan:GetPivot() * CFrame.Angles(0, dt * 1.6, 0))
	end
end

function Scenery.setData(new: Config.Data)
	save = new
	refresh()
end

return Scenery
