--!strict
-- The waiting moments that need more than a tap. Each game draws on the card it is given and calls `finish` with
-- its answer. `poke` plays it with a single key or button, for anyone without a pointer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Quiz = require(ReplicatedStorage.Shared.Quiz)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local make, text = Ui.make, Ui.text
local rgb = Color3.fromRGB
local WIDTH, HEIGHT = 440, 190

export type Table = {
	card: Frame, -- WIDTH by HEIGHT
	ask: any, -- what the server wants to know
	food: string, -- picture of the dinner
	left: () -> number, -- seconds to go
	progress: (number) -> (), -- 0 to 1, for the bar on top
	finish: (any) -> (),
}
export type Game = {
	update: ((dt: number, pointer: Vector2?) -> ())?, -- pointer: mouse, finger or right stick, from the card's corner
	poke: (() -> ())?,
	key: ((digit: number) -> ())?,
}

local MiniGames = {}
MiniGames.SIZE = Vector2.new(WIDTH, HEIGHT)
local Games: { [string]: (Table) -> Game } = {}
MiniGames.Games = Games

local function vanish(thing: GuiObject)
	local tween = TweenService:Create(thing, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = UDim2.new() })
	tween.Completed:Once(function()
		thing:Destroy()
	end)
	tween:Play()
end

-- Stop the countdown at 1.00.
Games.Timer = function(on: Table): Game
	local clock = Ui.left({ Position = UDim2.fromOffset(20, 50), Size = UDim2.fromOffset(230, 90), Font = Enum.Font.Code, Text = "", Parent = on.card })
	local function stop()
		on.finish(on.left())
	end
	Ui.button({ Name = "Stop", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(160, 110), BackgroundColor3 = Ui.RED, TextSize = 38, Text = "STOP", Parent = on.card }, stop)
	return {
		poke = stop,
		update = function()
			clock.Text = string.format("%.2f", math.max(0, on.left()))
		end,
	}
end

-- Drag the spoon round and round.
Games.Stir = function(on: Table): Game
	local TURNS = 3.5
	local middle = Vector2.new(WIDTH / 2, HEIGHT / 2)
	local bowl = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(middle.X, middle.Y), Size = UDim2.fromOffset(180, 180), BackgroundColor3 = rgb(196, 88, 52), Parent = on.card }, { Ui.round(90), Ui.border(7, rgb(120, 126, 134)) })
	local food = Ui.icon(on.food, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(124, 124), Parent = bowl })
	local spoon = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(14, 104), BackgroundColor3 = rgb(178, 118, 66), ZIndex = 3, Parent = on.card }, {
		Ui.round(7),
		make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(34, 42), BackgroundColor3 = rgb(200, 138, 80), ZIndex = 3 }, { Ui.round(17) }),
	})
	text({ Position = UDim2.fromOffset(8, 70), Size = UDim2.fromOffset(96, 50), TextColor3 = Ui.SOFT, Text = "Round and\nround", Parent = on.card })
	local last: number? = nil
	local turned, angle = 0, 0
	local function turn(by: number)
		turned += math.abs(by)
		angle += by
		on.progress(turned / (TURNS * 2 * math.pi))
		if turned >= TURNS * 2 * math.pi then
			on.finish(true)
		end
	end
	return {
		poke = function()
			Sounds.play("key", nil, 0.8)
			turn(math.pi * 0.6)
		end,
		update = function(_: number, pointer: Vector2?)
			if pointer then
				local offset = pointer - middle
				if offset.Magnitude > 14 and offset.Magnitude < 170 then
					local now = math.atan2(offset.Y, offset.X)
					if last then
						local by = (now - last + math.pi) % (2 * math.pi) - math.pi
						if math.abs(by) < 2 then
							turn(by)
						end
					end
					last = now
				else
					last = nil
				end
			end
			local at = middle + Vector2.new(math.cos(angle), math.sin(angle)) * 44
			spoon.Position = UDim2.fromOffset(at.X, at.Y)
			spoon.Rotation = math.cos(angle) * 16
			food.Rotation = math.deg(angle) * 0.25
		end,
	}
end

-- Smash every ice cube.
Games.Ice = function(on: Table): Game
	Ui.icon(on.food, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(190, 180), Parent = on.card })
	local cubes: { TextButton } = {}
	local COUNT = 7
	local function smash(cube: TextButton)
		local index = table.find(cubes, cube)
		if not index then
			return
		end
		table.remove(cubes, index)
		Sounds.play("ice", nil, 0.9 + math.random() * 0.5)
		vanish(cube)
		on.progress(1 - #cubes / COUNT)
		if #cubes == 0 then
			on.finish(true)
		end
	end
	for i = 1, COUNT do
		local cube
		cube = make("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(44 + (i - 1) * 58 + math.random(-8, 8), math.random(46, 144)),
			Size = UDim2.fromOffset(64, 64),
			Rotation = math.random(-24, 24),
			BackgroundColor3 = rgb(196, 236, 255),
			BackgroundTransparency = 0.12,
			AutoButtonColor = false,
			Text = "",
			ZIndex = 3,
			Parent = on.card,
		}, {
			Ui.round(12),
			Ui.border(3, rgb(104, 176, 224)),
			make("Frame", { Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(20, 9), BackgroundColor3 = Ui.WHITE, ZIndex = 4 }, { Ui.round(5) }),
		})
		cube.Activated:Connect(function()
			smash(cube)
		end)
		cubes[i] = cube
	end
	return {
		poke = function()
			if cubes[1] then
				smash(cubes[1])
			end
		end,
	}
end

-- Type the time it asks for.
Games.Keypad = function(on: Table): Game
	local code = on.ask :: string
	local typed = 0
	local screen = make("Frame", { Size = UDim2.fromOffset(WIDTH, 62), BackgroundColor3 = rgb(10, 26, 22), Parent = on.card }, { Ui.round(12) })
	local digits: { TextLabel } = {}
	for i = 1, #code do
		digits[i] = text({ Position = UDim2.fromOffset(136 + (i - 1) * 52 + (if i > 1 then 18 else 0), 6), Size = UDim2.fromOffset(48, 50), Font = Enum.Font.Code, TextColor3 = rgb(52, 110, 84), Text = code:sub(i, i), Parent = screen })
	end
	text({ Position = UDim2.fromOffset(184, 4), Size = UDim2.fromOffset(20, 50), Font = Enum.Font.Code, TextColor3 = rgb(52, 110, 84), Text = ":", Parent = screen })
	local function press(digit: number)
		if typed >= #code then
			return
		end
		if tostring(digit) == code:sub(typed + 1, typed + 1) then
			typed += 1
			digits[typed].TextColor3 = rgb(120, 255, 150)
			Sounds.play("key", nil, 0.9 + digit * 0.05)
			on.progress(typed / #code)
			if typed == #code then
				on.finish(code)
			end
		else
			Sounds.play("fail", nil, 1.4)
			typed = 0
			on.progress(0)
			for _, label in digits do
				label.TextColor3 = rgb(52, 110, 84)
			end
		end
	end
	for i = 1, 10 do
		local digit = i % 10
		Ui.button({ Position = UDim2.fromOffset((i - 1) % 5 * 89, 72 + (i - 1) // 5 * 61), Size = UDim2.fromOffset(83, 55), BackgroundColor3 = Ui.GREY, TextSize = 30, Text = tostring(digit), Parent = on.card }, function()
			press(digit)
		end)
	end
	return {
		key = press,
		poke = function()
			press(tonumber(code:sub(typed + 1, typed + 1)) or 0)
		end,
	}
end

-- Rub the steam off the door.
Games.Wipe = function(on: Table): Game
	local COLUMNS, ROWS, ENOUGH = 11, 5, 0.9
	local size = Vector2.new(WIDTH / COLUMNS, HEIGHT / ROWS)
	make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(255, 208, 128), Parent = on.card }, { Ui.round(14), Ui.border(5, rgb(70, 74, 82)) })
	Ui.icon(on.food, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(180, 170), Parent = on.card })
	local steam: { { frame: Frame, at: Vector2 } } = {}
	for row = 0, ROWS - 1 do
		for column = 0, COLUMNS - 1 do
			local shade = 222 + math.random(0, 24)
			local frame = make("Frame", { Position = UDim2.fromOffset(column * size.X, row * size.Y), Size = UDim2.fromOffset(size.X + 1, size.Y + 1), BackgroundColor3 = rgb(shade, shade + 4, shade + 8), BackgroundTransparency = 0.06, BorderSizePixel = 0, ZIndex = 3, Parent = on.card })
			table.insert(steam, { frame = frame, at = Vector2.new((column + 0.5) * size.X, (row + 0.5) * size.Y) })
		end
	end
	local total, nextSqueak = #steam, 0
	local function wipe(at: Vector2, radius: number)
		local before = #steam
		for i = #steam, 1, -1 do
			if (steam[i].at - at).Magnitude <= radius then
				TweenService:Create(steam[i].frame, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
				table.remove(steam, i)
			end
		end
		if #steam < before then
			if os.clock() >= nextSqueak then
				nextSqueak = os.clock() + 0.35
				Sounds.play("squeak", nil, 0.9 + math.random() * 0.4)
			end
			local cleared = (1 - #steam / total) / ENOUGH
			on.progress(cleared)
			if cleared >= 1 then
				on.finish(true)
			end
		end
	end
	return {
		update = function(_: number, pointer: Vector2?)
			if pointer then
				wipe(pointer, 40)
			end
		end,
		poke = function()
			if steam[1] then
				wipe(steam[math.random(#steam)].at, 78)
			end
		end,
	}
end

-- Popcorn falls; the bucket follows the pointer.
Games.Catch = function(on: Table): Game
	local EVERY, FALL = 0.6, 1.5
	local bucket = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(WIDTH / 2, HEIGHT), Size = UDim2.fromOffset(98, 50), BackgroundColor3 = Ui.WHITE, ClipsDescendants = true, ZIndex = 4, Parent = on.card }, { Ui.round(10), Ui.border(3) })
	for i = 0, 2 do
		make("Frame", { Position = UDim2.fromOffset(4 + i * 36, 0), Size = UDim2.new(0, 18, 1, 0), BackgroundColor3 = Ui.RED, BorderSizePixel = 0, ZIndex = 4, Parent = bucket })
	end
	local count = text({ Position = UDim2.new(1, -92, 0, 0), Size = UDim2.fromOffset(90, 30), Text = "0/" .. Config.POPCORN, Parent = on.card })
	type Piece = { frame: Frame, x: number, age: number, spin: number }
	local pieces: { Piece } = {}
	local spawned, caught, clock, x = 0, 0, 0, WIDTH / 2
	local over, keyedUntil = false, 0 -- a key press wins over a pointer that is just lying there
	local function drop()
		spawned += 1
		local frame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, ZIndex = 3, Parent = on.card })
		for _, puff in { { 0, 6 }, { 13, 0 }, { 14, 14 }, { 4, 16 } } do
			make("Frame", { Position = UDim2.fromOffset(puff[1], puff[2]), Size = UDim2.fromOffset(19, 19), BackgroundColor3 = rgb(255, 240, 190), ZIndex = 3, Parent = frame }, { Ui.round(10), Ui.border(1.5, rgb(222, 178, 92)) })
		end
		table.insert(pieces, { frame = frame, x = math.random(40, WIDTH - 40), age = 0, spin = math.random(-300, 300) })
		Sounds.play("tip", nil, 0.7 + math.random() * 0.5)
	end
	local function step(dt: number, pointer: Vector2?)
		clock += dt
		if spawned < Config.POPCORN and clock >= spawned * EVERY then
			drop()
		end
		if pointer and clock > keyedUntil then
			x = pointer.X
		end
		x = math.clamp(x, 49, WIDTH - 49)
		bucket.Position = UDim2.fromOffset(x, HEIGHT)
		for i = #pieces, 1, -1 do
			local piece = pieces[i]
			piece.age += dt / FALL
			piece.frame.Position = UDim2.fromOffset(piece.x, -20 + (HEIGHT + 10) * piece.age ^ 1.4)
			piece.frame.Rotation = piece.age * piece.spin
			local inReach = piece.age > 0.8 and math.abs(piece.x - x) < 62
			if inReach or piece.age >= 1 then
				if inReach then
					caught += 1
					count.Text = caught .. "/" .. Config.POPCORN
					Sounds.play("tip", nil, 1.2 + caught * 0.1)
				end
				piece.frame:Destroy()
				table.remove(pieces, i)
			end
		end
		on.progress(spawned / Config.POPCORN)
		if not over and spawned == Config.POPCORN and #pieces == 0 then
			over = true
			on.finish(caught)
		end
	end
	return {
		update = step,
		poke = function()
			if pieces[1] then
				x = pieces[1].x
				keyedUntil = clock + 0.5
			end
		end,
	}
end

-- One question, three answers, one of them sensible.
Games.Quiz = function(on: Table): Game
	local question = Quiz[on.ask]
	text({ Size = UDim2.fromOffset(WIDTH, 40), TextWrapped = true, Text = question.ask, Parent = on.card })
	local order = { 1, 2, 3 }
	Random.new():Shuffle(order)
	for place, answer in order do
		local button = Ui.button({ Name = "Answer" .. place, Position = UDim2.fromOffset(0, 50 + (place - 1) * 48), Size = UDim2.fromOffset(WIDTH, 42), BackgroundColor3 = Ui.PURPLE, TextSize = 26, Text = place .. ".  " .. question.answers[answer], Parent = on.card }, function()
			on.finish(answer)
		end)
		button:SetAttribute("Answer", answer)
	end
	return {
		key = function(digit: number)
			if order[digit] then
				on.finish(order[digit])
			end
		end,
	}
end

return MiniGames
