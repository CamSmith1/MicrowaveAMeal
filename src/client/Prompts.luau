--!strict
-- Our own interact buttons, in place of Roblox's grey ones. Works with keys, touch and gamepads.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local make, text = Ui.make, Ui.text
local WIDTH, HEIGHT = 290, 78
local POP = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local QUICK = TweenInfo.new(0.12)

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local Prompts = {}

local function keyName(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType): string
	if input == Enum.ProximityPromptInputType.Touch then
		return "TAP"
	elseif input == Enum.ProximityPromptInputType.Gamepad then
		return (prompt.GamepadKeyCode.Name:gsub("^Button", ""))
	end
	local name = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
	return if name ~= "" then name else prompt.KeyboardKeyCode.Name
end

local function show(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType)
	local camera = workspace.CurrentCamera
	local size = math.clamp(camera.ViewportSize.Y / 720, 0.75, 1.3)
	local gui = make("BillboardGui", {
		Name = "InteractButton",
		Adornee = prompt.Parent,
		AlwaysOnTop = true,
		Active = true,
		ResetOnSpawn = false,
		LightInfluence = 0,
		Size = UDim2.fromOffset(WIDTH * size * 1.15, HEIGHT * size * 1.3),
		StudsOffsetWorldSpace = Vector3.new(0, 3, 0),
	})
	local button = make("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundColor3 = Ui.CREAM,
		AutoButtonColor = false,
		Text = "",
		Parent = gui,
	}, { Ui.round(24), Ui.border(4) })
	local scale = make("UIScale", { Scale = 0.3 * size, Parent = button })

	-- Hold progress fills the whole button from the left.
	local mask = make("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = button }, { Ui.round(24) })
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.YELLOW, BorderSizePixel = 0, Parent = mask })

	local key = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 11, 0.5, 0),
		Size = UDim2.fromOffset(56, 56),
		BackgroundColor3 = Ui.ORANGE,
		ZIndex = 2,
		Parent = button,
	}, { Ui.round(18), Ui.border(3) })
	text({ Position = UDim2.fromScale(0.12, 0.16), Size = UDim2.fromScale(0.76, 0.68), TextColor3 = Ui.WHITE, Text = keyName(prompt, input), ZIndex = 3, Parent = key })
	local title = Ui.left({ Position = UDim2.fromOffset(80, 12), Size = UDim2.new(1, -96, 0, 29), ZIndex = 2, Text = "", Parent = button })
	local subtitle = Ui.left({ Position = UDim2.fromOffset(80, 43), Size = UDim2.new(1, -96, 0, 21), ZIndex = 2, TextColor3 = Ui.SOFT, Text = "", Parent = button })
	local function refresh()
		title.Text = prompt.ActionText
		subtitle.Text = (if prompt.HoldDuration > 0 then "Hold  |  " else "") .. prompt.ObjectText
	end
	refresh()
	gui.Parent = playerGui
	TweenService:Create(scale, POP, { Scale = size }):Play()

	local filling: Tween? = nil
	local function release()
		TweenService:Create(scale, QUICK, { Scale = size }):Play()
		TweenService:Create(key, QUICK, { BackgroundColor3 = Ui.ORANGE }):Play()
		if filling then
			filling:Cancel()
			filling = nil
		end
		TweenService:Create(fill, QUICK, { Size = UDim2.fromScale(0, 1) }):Play()
	end
	local connections: { RBXScriptConnection } = {
		prompt.Changed:Connect(refresh),
		prompt.PromptButtonHoldBegan:Connect(function()
			TweenService:Create(scale, QUICK, { Scale = size * 0.94 }):Play()
			TweenService:Create(key, QUICK, { BackgroundColor3 = Ui.RED }):Play()
			local tween = TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) })
			filling = tween
			tween:Play()
		end),
		prompt.PromptButtonHoldEnded:Connect(release),
		prompt.Triggered:Connect(function()
			Sounds.play("beep")
			scale.Scale = size * 0.9
			TweenService:Create(scale, POP, { Scale = size }):Play()
		end),
		button.InputBegan:Connect(function(event: InputObject)
			if event.UserInputType == Enum.UserInputType.Touch or event.UserInputType == Enum.UserInputType.MouseButton1 then
				prompt:InputHoldBegin()
			end
		end),
		button.InputEnded:Connect(function(event: InputObject)
			if event.UserInputType == Enum.UserInputType.Touch or event.UserInputType == Enum.UserInputType.MouseButton1 then
				prompt:InputHoldEnd()
			end
		end),
	}

	prompt.PromptHidden:Once(function()
		for _, connection in connections do
			connection:Disconnect()
		end
		local shrink = TweenService:Create(scale, QUICK, { Scale = 0 })
		shrink.Completed:Once(function()
			gui:Destroy()
		end)
		shrink:Play()
	end)
end

function Prompts.start()
	ProximityPromptService.PromptShown:Connect(function(prompt, input)
		if prompt.Style == Enum.ProximityPromptStyle.Custom then
			show(prompt, input)
		end
	end)
end

return Prompts
