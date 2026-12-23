--!strict
-- Block people: the customers in your queue and the regulars at the tables. Everyone here is local to one screen.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ModelBuilder = require(Shared.ModelBuilder)

local rgb = Color3.fromRGB
local SKINS = { rgb(255, 213, 170), rgb(224, 172, 125), rgb(160, 108, 72), rgb(105, 70, 50) }
local SHIRTS = { rgb(232, 178, 40), rgb(60, 170, 100), rgb(180, 74, 210), rgb(232, 72, 50), rgb(60, 130, 226), rgb(240, 240, 232) }
local HAIR = { rgb(40, 28, 24), rgb(196, 112, 44), rgb(222, 196, 120), rgb(84, 52, 34), rgb(170, 172, 178) }
local TROUSERS, SUIT, GOLD = rgb(44, 48, 70), rgb(26, 24, 44), rgb(255, 208, 56)

local People = {}

-- Standing people have their feet at the origin; sitting ones have the seat there. Both face -Z.
function People.build(random: Random, boss: boolean, sitting: boolean): Model
	local function pick(list: { Color3 }): Color3
		return list[random:NextInteger(1, #list)]
	end
	local skin, shirt, hair, trousers = pick(SKINS), pick(SHIRTS), pick(HAIR), TROUSERS
	if boss then
		shirt, trousers, hair = SUIT, SUIT, GOLD
	end
	local parts: { ModelBuilder.PartData } = {}
	local function block(name: string, size: Vector3, position: Vector3, color: Color3, pitch: number?)
		table.insert(parts, { Name = name, Shape = "Block", Size = size, CFrame = CFrame.new(position) * CFrame.Angles(pitch or 0, 0, 0), Color = color, Material = Enum.Material.SmoothPlastic })
	end
	local hips = if sitting then 0.95 else 2 -- height of the bottom of the shirt
	for _, side in { -1, 1 } do
		if sitting then
			block("Leg", Vector3.new(0.95, 0.95, 2.1), Vector3.new(side * 0.5, 0.48, -0.6), trousers)
			block("Shin", Vector3.new(0.9, 1.6, 0.9), Vector3.new(side * 0.5, -0.8, -1.2), trousers)
			block("Arm", Vector3.new(0.85, 0.85, 1.9), Vector3.new(side * 1.45, 2.25, -0.75), shirt, 0.25)
		else
			block("Leg", Vector3.new(0.95, 2, 1), Vector3.new(side * 0.5, 1, 0), trousers)
			block("Arm", Vector3.new(0.9, 1.9, 0.9), Vector3.new(side * 1.5, 3, 0), shirt)
		end
	end
	block("Torso", Vector3.new(2, 2, 1), Vector3.new(0, hips + 1, 0), shirt)
	block("Head", Vector3.new(1.25, 1.2, 1.2), Vector3.new(0, hips + 2.6, 0), skin)
	block("Hair", Vector3.new(1.35, 0.4, 1.35), Vector3.new(0, hips + 3.3, 0.05), hair)
	if boss then
		block("Clipboard", Vector3.new(1, 1.3, 0.12), Vector3.new(1.2, 3, -0.7), rgb(250, 246, 232))
	end
	local model = ModelBuilder.build("Person", parts)
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = model:FindFirstChild("Head")
	return model
end

-- The regulars never leave. They sway a little, and now and then look up from their food.
type Regular = { model: Model, seat: CFrame, phase: number }
local regulars: { Regular } = {}

function People.start()
	local function add(marker: Instance)
		local seat, index = marker :: BasePart, marker:GetAttribute("Regular") :: number
		local model = People.build(Random.new(index * 97), false, true)
		model.Parent = workspace
		table.insert(regulars, { model = model, seat = seat.CFrame, phase = index * 1.9 })
	end
	CollectionService:GetInstanceAddedSignal("Regular"):Connect(add)
	for _, marker in CollectionService:GetTagged("Regular") do
		add(marker)
	end
end

function People.update()
	local now = os.clock()
	for _, regular in regulars do
		local chew = math.sin(now * 5 + regular.phase) * 0.012
		local lean = math.sin(now * 0.7 + regular.phase) * 0.07
		regular.model:PivotTo(regular.seat * CFrame.Angles(math.max(0, lean) * -0.6 + chew, math.sin(now * 0.31 + regular.phase) * 0.12, lean * 0.35))
	end
end

return People
