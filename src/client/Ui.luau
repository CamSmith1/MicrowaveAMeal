--!strict
-- Shared look for every menu: palette and a few constructors.
local TweenService = game:GetService("TweenService")
local Images = require(script.Parent.Images)

local Ui = {}

Ui.BROWN = Color3.fromRGB(62, 34, 24)
Ui.SOFT = Color3.fromRGB(124, 84, 62)
Ui.CREAM = Color3.fromRGB(255, 243, 219)
Ui.SAND = Color3.fromRGB(250, 226, 184)
Ui.ORANGE = Color3.fromRGB(247, 138, 43)
Ui.RED = Color3.fromRGB(214, 62, 44)
Ui.GREEN = Color3.fromRGB(96, 178, 74)
Ui.PURPLE = Color3.fromRGB(150, 96, 206)
Ui.GREY = Color3.fromRGB(158, 146, 134)
Ui.YELLOW = Color3.fromRGB(255, 205, 74)
Ui.WHITE = Color3.new(1, 1, 1)

type Props = { [string]: any }

function Ui.make(class: string, props: Props, children: { Instance }?): any
	local instance = Instance.new(class)
	local parent = props.Parent
	props.Parent = nil
	for key, value in props do
		(instance :: any)[key] = value
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	instance.Parent = parent
	return instance
end

function Ui.round(radius: number): UICorner
	return Ui.make("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Ui.border(thickness: number, color: Color3?): UIStroke
	return Ui.make("UIStroke", { Thickness = thickness, Color = color or Ui.BROWN, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function Ui.text(props: Props): TextLabel
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.FredokaOne
	props.TextColor3 = props.TextColor3 or Ui.BROWN
	if props.TextScaled == nil then
		props.TextScaled = true
	end
	return Ui.make("TextLabel", props)
end

function Ui.left(props: Props): TextLabel
	props.TextXAlignment = Enum.TextXAlignment.Left
	return Ui.text(props)
end

function Ui.icon(name: string, props: Props): ImageLabel
	props.BackgroundTransparency = 1
	props.ScaleType = Enum.ScaleType.Fit
	local label = Ui.make("ImageLabel", props)
	Images.apply(label, name)
	return label
end

function Ui.button(props: Props, onClick: () -> ()): TextButton
	props.Font = Enum.Font.FredokaOne
	props.TextColor3 = props.TextColor3 or Ui.WHITE
	props.TextSize = props.TextSize or 22
	local button = Ui.make("TextButton", props, { Ui.round(14), Ui.border(3) })
	button.AutoButtonColor = false
	Ui.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(222, 214, 206)), Parent = button })
	local scale = Ui.make("UIScale", { Parent = button })
	local function to(size: number)
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = size }):Play()
	end
	button.MouseEnter:Connect(function()
		to(1.05)
	end)
	button.MouseLeave:Connect(function()
		to(1)
	end)
	button.MouseButton1Down:Connect(function()
		to(0.93)
	end)
	button.MouseButton1Up:Connect(function()
		to(1)
	end)
	button.Activated:Connect(onClick)
	return button
end

return Ui
