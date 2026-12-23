--!strict
-- Turns the part lists in Shared/Models into anchored, non-colliding Models.
export type PartData = {
	Name: string,
	Shape: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material,
	Transparency: number?,
}

local ModelBuilder = {}

function ModelBuilder.build(name: string, parts: { PartData }): Model
	local model = Instance.new("Model")
	model.Name = name

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.1
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Parent = model
	model.PrimaryPart = root

	for _, data in parts do
		local part: BasePart
		if data.Shape == "Wedge" then
			part = Instance.new("WedgePart")
		else
			local shaped = Instance.new("Part")
			shaped.Shape = if data.Shape == "Cylinder"
				then Enum.PartType.Cylinder
				elseif data.Shape == "Ball" then Enum.PartType.Ball
				else Enum.PartType.Block
			part = shaped
		end
		part.Name = data.Name
		part.Size = data.Size
		part.CFrame = data.CFrame
		part.Color = data.Color
		part.Material = data.Material
		part.Transparency = data.Transparency or 0
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Parent = model
	end
	return model
end

return ModelBuilder
