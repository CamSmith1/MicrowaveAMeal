--!strict
-- For whoever is making the game: a panel that plays any cutscene and calls up any waiting moment. It only exists in
-- Studio, never in the published game, and pays nothing.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Cutscene = require(script.Parent.Cutscene)
local Hud = require(script.Parent.Hud)
local Ui = require(script.Parent.Ui)

local make = Ui.make
local Preview = {}

function Preview.start(send: (string, any?) -> ())
	if not RunService:IsStudio() then
		return
	end
	local panel = make("Frame", { Name = "PreviewPanel", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 0), Size = UDim2.fromOffset(360, 560), BackgroundColor3 = Ui.CREAM, Visible = false, Active = true, ZIndex = 30, Parent = Hud.gui }, { Ui.round(20), Ui.border(4) })
	Ui.button({ Name = "Preview", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 106), Size = UDim2.fromOffset(236, 40), BackgroundColor3 = Ui.GREY, TextSize = 18, Text = "TEST SCENES (Studio only)", Parent = Hud.gui }, function()
		panel.Visible = not panel.Visible
	end)
	Ui.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = Ui.RED, Text = "X", Parent = panel }, function()
		panel.Visible = false
	end)

	local y = 14
	local function heading(words: string)
		Ui.left({ Position = UDim2.fromOffset(18, y), Size = UDim2.fromOffset(280, 22), Text = words, Parent = panel })
		y += 28
	end
	local column = 0
	local function choice(words: string, color: Color3, onClick: () -> ())
		Ui.button({ Position = UDim2.fromOffset(16 + column * 111, y), Size = UDim2.fromOffset(105, 36), BackgroundColor3 = color:Lerp(Color3.new(), 0.25), TextScaled = true, Text = " " .. words .. " ", Parent = panel }, function()
			panel.Visible = false
			onClick()
		end)
		column += 1
		if column == 3 then
			column = 0
			y += 42
		end
	end
	local function newRow()
		if column > 0 then
			column = 0
			y += 42
		end
		y += 6
	end

	heading("Dinner rolls")
	for tier = Config.SCENE_TIER, #Config.Rolls do
		local roll = Config.Rolls[tier]
		choice(roll.name, roll.color, function()
			local number = math.floor(roll.odds * (1.2 + math.random() * 6))
			Cutscene.play({ auto = true, level = 10000, secret = 0, luck = 1, roll = number, tier = tier, record = false, scene = true }, function() end)
		end)
	end
	newRow()
	heading("Good spins")
	for _, kind in { "Buddy", "Aroma" } do
		for rarity = Config.SPIN_SCENE, #Config.Rarities do
			local info = Config.Rarities[rarity]
			choice(info.name .. " " .. kind, info.color, function()
				Cutscene.spin(kind, Config.itemKey(1, rarity, 1), kind == "Buddy")
			end)
		end
	end
	newRow()
	heading("Moments (while cooking)")
	for _, kind in Config.MomentKinds do
		choice(kind, Ui.ORANGE, function()
			send("TestMoment", kind)
		end)
	end
	newRow()
	panel.Size = UDim2.fromOffset(360, y + 8)
end

return Preview
