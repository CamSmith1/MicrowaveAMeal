--!strict
-- The "most rebirths" board. Without DataStores, in an unpublished place or in Studio, it ranks this server only.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local ProfileStore = require(script.Parent.Libs.ProfileStore)

local ROWS = 10
local REFRESH = 60
local GOLD, CREAM = Color3.fromRGB(255, 205, 74), Color3.fromRGB(255, 243, 219)

export type Row = { name: string, rebirths: number }

local Leaderboard = {}
local store: OrderedDataStore? = nil
if game.GameId ~= 0 then
	local ok, result = pcall(function()
		-- Studio tests must never touch the live board.
		return DataStoreService:GetOrderedDataStore(if RunService:IsStudio() then "MostRebirths_studio" else "MostRebirths")
	end)
	store = if ok then result else nil
end

-- Yields. Nil in a Studio without API access, which would answer every request with a red error. ProfileStore asks
-- once at the start, so it knows.
local function open(): OrderedDataStore?
	while ProfileStore.DataStoreState == "NotReady" do
		task.wait()
	end
	return if ProfileStore.DataStoreState == "Access" then store else nil
end

-- Yields.
function Leaderboard.submit(player: Player, rebirths: number)
	local board = open()
	if board and rebirths > 0 then
		pcall(function()
			board:SetAsync(tostring(player.UserId), rebirths)
		end)
	end
end

local names: { [number]: string } = {}
local function fetch(board: OrderedDataStore): { Row }
	local entries = board:GetSortedAsync(false, ROWS):GetCurrentPage()
	local unknown = {}
	for _, entry in entries do
		local id = tonumber(entry.key) :: number
		if not names[id] then
			table.insert(unknown, id)
		end
	end
	if #unknown > 0 then
		pcall(function()
			for _, info in UserService:GetUserInfosByUserIdsAsync(unknown) do
				names[info.Id] = info.DisplayName
			end
		end)
	end
	local rows = {}
	for i, entry in entries do
		rows[i] = { name = names[tonumber(entry.key) :: number] or "A mystery cook", rebirths = entry.value }
	end
	return rows
end

local function label(parent: Instance, x: number, y: number, width: number, height: number, color: Color3, align: Enum.TextXAlignment): TextLabel
	local text = Instance.new("TextLabel")
	text.Position = UDim2.fromScale(x, y)
	text.Size = UDim2.fromScale(width, height)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = color
	text.TextXAlignment = align
	text.Text = ""
	text.Parent = parent
	return text
end

function Leaderboard.start(board: BasePart, here: () -> { Row })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.1
	gui.Parent = board
	label(gui, 0.04, 0.02, 0.92, 0.12, GOLD, Enum.TextXAlignment.Center).Text = "MOST REBIRTHS"
	local lines = {}
	for i = 1, ROWS do
		local y, color = 0.15 + (i - 1) * 0.082, if i <= 3 then GOLD else CREAM
		lines[i] = {
			name = label(gui, 0.05, y, 0.7, 0.072, color, Enum.TextXAlignment.Left),
			score = label(gui, 0.77, y, 0.18, 0.072, color, Enum.TextXAlignment.Right),
		}
	end

	task.spawn(function()
		while true do
			local rows: { Row }? = nil
			local online = open()
			if online then
				local ok, result = pcall(fetch, online)
				rows = if ok then result else nil -- keep showing the last good list
			else
				rows = here()
				table.sort(rows :: { Row }, function(a, b)
					return a.rebirths > b.rebirths
				end)
			end
			if rows then
				for i, line in lines do
					local row = rows[i]
					line.name.Text = if row then i .. ".  " .. row.name else ""
					line.score.Text = if row then tostring(row.rebirths) else ""
				end
			end
			task.wait(if online then REFRESH else 2)
		end
	end)
end

return Leaderboard
