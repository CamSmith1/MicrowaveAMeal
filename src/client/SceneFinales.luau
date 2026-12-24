--!strict
-- The three rarest dinners. Each has a layer for when the number climbs past it, and a finale of its own: an
-- interlude after the climb, and what goes on behind the dinner once it is out.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ModelBuilder = require(Shared.ModelBuilder)
local Buddies = require(Shared.Models.Buddies)
local Microwaves = require(Shared.Models.Microwaves)
local SceneKit = require(script.Parent.SceneKit)
local SceneScreen = require(script.Parent.SceneScreen)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local STAGE = SceneKit.STAGE
local neon, solid, hidden, particles = SceneKit.neon, SceneKit.solid, SceneKit.hidden, SceneKit.particles
local make = Ui.make
local rgb = Color3.fromRGB
local BLACK = Color3.new()
local MISSING = rgb(150, 0, 118) -- the pink of a picture that is not there

type Set = SceneKit.Set
type Screen = typeof(SceneScreen.new(function() end))
export type Finale = {
	interlude: (t: number, length: number) -> CFrame?, -- may take over the camera
	reveal: () -> (),
	update: (now: number, since: number) -> CFrame?, -- after the reveal; may take over the camera
}

local SceneFinales = {}
SceneFinales.GLITCHED, SceneFinales.INFINITE, SceneFinales.HOMEMADE = 9, 10, 11
local Layers: { [number]: (set: Set, folder: Folder) -> ((number, number) -> ())? } = {}
SceneFinales.Layers = Layers
local Finales: { [number]: (set: Set, screen: Screen) -> Finale } = {}

local function playOn(set: Set, name: string, speed: number?)
	local sound = Sounds.create(name)
	sound.PlaybackSpeed *= speed or 1
	sound.Parent = set.folder
	sound:Play()
end

-- Glitched ----------------------------------------------------------------------------------------------------
-- A see-through copy in one flat colour, for a picture whose colours no longer line up
local function ghostOf(model: Model, parent: Instance, color: Color3): Model
	local ghost = model:Clone()
	for _, piece in ghost:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.Material = Enum.Material.Neon
			piece.Color = color
			piece.Transparency = if piece.Name == "Root" then 1 else 0.72
		elseif piece:IsA("Highlight") or piece:IsA("Light") or piece:IsA("ParticleEmitter") then
			piece:Destroy()
		end
	end
	ghost.Parent = parent
	return ghost
end

Layers[SceneFinales.GLITCHED] = function(set: Set, folder: Folder)
	SceneKit.strike(set, 3, 8)
	set.lift = 0.6
	local squares: { Part } = {}
	for x = -5, 5 do
		for y = -3, 3 do
			table.insert(squares, neon(folder, Vector3.new(11, 11, 0.5), STAGE * CFrame.new(x * 11, 2 + y * 11, 44), if (x + y) % 2 == 0 then MISSING else BLACK))
		end
	end
	local ghosts = { ghostOf(set.prop, folder, rgb(0, 130, 140)), ghostOf(set.prop, folder, rgb(150, 0, 60)) }
	local nextAt = 0
	return function(now)
		if now < nextAt then
			return
		end
		nextAt = now + 0.1 + math.random() * 0.1
		for _ = 1, 4 do
			local square = squares[math.random(#squares)]
			square.Color = if square.Color == BLACK then MISSING else BLACK
		end
		for i, ghost in ghosts do
			if set.prop.Parent then
				ghost:PivotTo(set.prop:GetPivot() * CFrame.new((i * 2 - 3) * (0.1 + math.random() * 0.35), (math.random() - 0.5) * 0.2, 0.1))
			else
				ghost.Parent = nil
			end
		end
		for _, actor in set.actors do
			if math.random() < 0.3 then
				actor.at = STAGE * CFrame.new(math.random(-14, 14), math.random(-1, 8), math.random(5, 14)) * CFrame.Angles(math.random(0, 3) * math.pi / 2, math.random(0, 3) * math.pi / 2, 0)
			end
		end
		if math.random() < 0.25 then
			set.frozen = now + 0.14 -- a dropped frame or two
		end
	end
end

-- It hangs, it complains, it crashes, and then dinner comes back wrong.
Finales[SceneFinales.GLITCHED] = function(set: Set, screen: Screen): Finale
	local ghosts: { Model } = {}
	local nextAt, crashed, stage = 0, false, 0
	return {
		interlude = function(t: number, length: number): CFrame?
			if stage == 0 then
				stage = 1
				set.moving[SceneFinales.GLITCHED] = nil :: any
				screen.tearing = false
				playOn(set, "static")
			end
			if t < 1.4 then
				screen.errors(t)
				return workspace.CurrentCamera.CFrame -- hung
			end
			if not crashed then
				crashed = true
				screen.errors(nil)
				playOn(set, "buzzer")
			end
			screen.crash(math.min(1, ((t - 1.5) / (length - 1.9)) ^ 1.6))
			return workspace.CurrentCamera.CFrame
		end,
		reveal = function()
			screen.crash(nil)
			screen.tearing = true
			-- The microwave is about to blow up, and its ghosts go with it.
			for _, thing in set.layers[SceneFinales.GLITCHED]:GetChildren() do
				if thing:IsA("Model") then
					thing:Destroy()
				end
			end
			playOn(set, "static", 1.3)
			ghosts = { ghostOf(set.hero, set.folder, rgb(0, 130, 140)), ghostOf(set.hero, set.folder, rgb(150, 0, 60)) }
		end,
		update = function(now: number, since: number): CFrame?
			local folder = set.layers[SceneFinales.GLITCHED]
			if now >= nextAt then
				nextAt = now + 0.1
				for i, ghost in ghosts do
					ghost:ScaleTo(math.max(0.2, set.hero:GetScale()))
					ghost:PivotTo(set.hero:GetPivot() * CFrame.new((i * 2 - 3) * (0.1 + math.random() * 0.5), (math.random() - 0.5) * 0.3, 0.15))
				end
				if folder then
					local squares = folder:GetChildren()
					for _ = 1, 3 do
						local square = squares[math.random(#squares)]
						if square:IsA("Part") then
							square.Color = if square.Color == BLACK then MISSING else BLACK
						end
					end
				end
				for _, actor in set.actors do
					if math.random() < 0.15 then
						actor.at = STAGE * CFrame.new(math.random(-14, 14), math.random(-1, 8), math.random(5, 14)) * CFrame.Angles(math.random(0, 3) * math.pi / 2, math.random(0, 3) * math.pi / 2, 0)
					end
				end
			end
			return nil
		end,
	}
end

-- Infinite ------------------------------------------------------------------------------------------------------
-- Whatever goes on behind the dinner here stays straight behind it, wherever the camera has got to.
local function behind(distance: number): CFrame
	local view = workspace.CurrentCamera.CFrame
	return CFrame.lookAt(SceneKit.HERO.Position, SceneKit.HERO.Position + view.LookVector) * CFrame.new(0, 0, -distance)
end

-- The sign for it, drawn by balls of light that never stop
Layers[SceneFinales.INFINITE] = function(set: Set, folder: Folder)
	SceneKit.strike(set, 3, 9)
	for _, actor in set.actors do
		actor.model:Destroy()
	end
	table.clear(set.actors)
	set.lift = 0
	local BALLS = 72
	local balls = {}
	for i = 1, BALLS do
		balls[i] = neon(folder, Vector3.one, STAGE, rgb(30, 150, 150):Lerp(rgb(104, 40, 170), math.abs(i / BALLS * 2 - 1)), Enum.PartType.Ball)
	end
	return function(now: number)
		local centre = behind(20)
		for i, ball in balls do
			local angle = i / BALLS * 2 * math.pi + now * 0.7
			local shrink = 1 + math.sin(angle) ^ 2
			ball.CFrame = centre * CFrame.new(23 * math.cos(angle) / shrink, 1.5 + 26 * math.sin(angle) * math.cos(angle) / shrink, 0)
			ball.Size = Vector3.one * (1.25 + 0.5 * math.sin(angle * 3 - now * 4))
		end
	end
end

-- Every microwave has a smaller one inside. The camera goes in, and in, and in.
Finales[SceneFinales.INFINITE] = function(set: Set, screen: Screen): Finale
	local SHOWN, STEPS, SHRINK = 6, 15, 0.56
	-- The point that stays where it is however far in you are, in microwave space
	local FIXED = Vector3.new(0.6, 0.7, 0) / (1 - SHRINK)
	local CENTRE = STAGE * CFrame.new(0, 2, 0)
	local own = Config.bestTier(Players.LocalPlayer:GetAttribute("Rebirths") :: number? or 0)
	local nest: { Model } = {}
	for i = 0, #Microwaves - 1 do
		local data = Microwaves[(own - 1 + i) % #Microwaves + 1]
		local model = ModelBuilder.build(data.Name, data.Parts)
		local glass = model:FindFirstChild("Glass")
		if glass then
			glass:Destroy()
		end
		nest[i + 1] = model
	end
	-- Afterwards, rings of little ones fly past for ever.
	local swarm: { { model: Model, angle: number, z: number } } = {}
	local function small(): Model
		local shade = ({ rgb(210, 214, 220), rgb(200, 60, 50), rgb(240, 170, 60), rgb(70, 170, 200), rgb(130, 80, 190) })[math.random(5)]
		return ModelBuilder.build("Small", {
			{ Name = "Body", Shape = "Block", Size = Vector3.new(3, 1.8, 2), CFrame = CFrame.new(), Color = shade, Material = Enum.Material.SmoothPlastic },
			{ Name = "Window", Shape = "Block", Size = Vector3.new(1.9, 1.2, 0.1), CFrame = CFrame.new(0.35, 0, -1), Color = rgb(190, 130, 50), Material = Enum.Material.Neon },
			{ Name = "Panel", Shape = "Block", Size = Vector3.new(0.6, 1.4, 0.1), CFrame = CFrame.new(-1.1, 0, -1), Color = rgb(26, 28, 36), Material = Enum.Material.SmoothPlastic },
		})
	end
	local started = false
	return {
		interlude = function(t: number, length: number): CFrame?
			if not started then
				started = true
				set.pedestal.Parent = nil
				set.prop.Parent = nil
				set.hero.Parent = nil
				if set.layers[SceneFinales.INFINITE] then
					set.layers[SceneFinales.INFINITE].Parent = nil
				end
				playOn(set, "wormhole", 1.3)
			end
			local depth = STEPS * math.min(1, t / length) ^ 2.2
			local first = math.max(0, math.floor(depth) - 1)
			for i, model in nest do
				-- Which level this microwave is at the moment
				local level = first + (i - 1 - first) % #nest
				local size = SHRINK ^ (level - depth)
				if level < first + SHOWN then
					model.Parent = set.folder
					model:ScaleTo(size)
					model:PivotTo(CENTRE * CFrame.new(-FIXED * size))
				else
					model.Parent = nil
				end
			end
			return CFrame.lookAt((CENTRE * CFrame.new(0, 0, -7.4)).Position, CENTRE.Position) * CFrame.Angles(0, 0, (t / length) ^ 2 * 2.4)
		end,
		reveal = function()
			for _, model in nest do
				model:Destroy()
			end
			table.clear(nest)
			set.pedestal.Parent = set.folder
			set.hero.Parent = set.folder
			if set.layers[SceneFinales.INFINITE] then
				set.layers[SceneFinales.INFINITE].Parent = set.folder
			end
			for ring = 0, 4 do
				for i = 0, 6 do
					local model = small()
					model.Parent = set.folder
					table.insert(swarm, { model = model, angle = (i + ring * 0.5) / 7 * 2 * math.pi, z = 8 + ring * 13 })
				end
			end
		end,
		update = function(now: number, since: number): CFrame?
			local centre = behind(0)
			for i, one in swarm do
				local away = (one.z - since * 15) % 65 - 4
				local angle = one.angle + since * 0.25
				one.model:PivotTo(centre * CFrame.new(math.cos(angle) * 20, math.sin(angle) * 14, -away) * CFrame.Angles(now * 0.8 + i, now + i, 0))
			end
			return nil
		end,
	}
end

-- Homemade --------------------------------------------------------------------------------------------------------
local function note(parent: Instance, cframe: CFrame, size: Vector3, words: string, paper: Color3, ink: Color3, font: Enum.Font)
	local card = solid(parent, size, cframe, paper)
	local gui = make("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 80, LightInfluence = 0.4, Parent = card })
	Ui.text({ Position = UDim2.fromScale(0.06, 0.08), Size = UDim2.fromScale(0.88, 0.84), Font = font, TextColor3 = ink, Text = words, Parent = gui })
end

-- A table set for dinner, by candle light, on a cold night. The microwave has the evening off.
local function buildHome(set: Set): (() -> (), Folder)
	local home = make("Folder", { Name = "Home" })
	local function at(x: number, y: number, z: number): CFrame
		return STAGE * CFrame.new(x, y, z)
	end
	local CANDLE = 0.55
	local WOOD, DARK_WOOD, RED = rgb(150, 96, 58), rgb(92, 56, 36), rgb(196, 48, 44)
	solid(home, Vector3.new(60, 1, 44), at(0, -4.4, 0), rgb(134, 88, 56), nil, Enum.Material.WoodPlanks)
	solid(home, Vector3.new(60, 28, 1), at(0, 9, 11), rgb(152, 84, 60))
	for i = -9, 9 do
		solid(home, Vector3.new(1.3, 20, 0.1), at(i * 3, 11, 10.45), rgb(172, 102, 74))
	end
	solid(home, Vector3.new(60, 5, 0.3), at(0, -1.6, 10.4), DARK_WOOD, nil, Enum.Material.Wood)
	solid(home, Vector3.new(60, 0.4, 0.5), at(0, 1, 10.3), WOOD, nil, Enum.Material.Wood)

	-- The window: snow, and a moon that is not a dinner
	neon(home, Vector3.new(9, 7.6, 0.2), at(9.4, 6.4, 10.3), rgb(10, 18, 42))
	neon(home, Vector3.one * 1.5, at(11.6, 8.4, 10), rgb(150, 150, 136), Enum.PartType.Ball)
	for _, bar in { { 0, 0, 0.3, 7.6 }, { 0, 0, 9, 0.3 }, { 0, 3.9, 9.8, 0.5 }, { 0, -3.9, 10.2, 0.6 }, { 4.6, 0, 0.5, 7.8 }, { -4.6, 0, 0.5, 7.8 } } do
		solid(home, Vector3.new(bar[3], bar[4], 0.6), at(9.4 + bar[1], 6.4 + bar[2], 10), rgb(236, 224, 204))
	end
	for _, side in { -1, 1 } do
		solid(home, Vector3.new(1.9, 8.8, 0.5), at(9.4 + side * 5, 6.4, 9.6), RED, nil, Enum.Material.Fabric)
	end
	particles(hidden(home, Vector3.new(8.6, 0.2, 0.2), at(9.4, 10, 10.05)), SceneKit.SPARKLE, { Rate = 26, Lifetime = NumberRange.new(3, 4), Speed = NumberRange.new(1.4, 2.2), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(8, 0), Size = NumberSequence.new(0.22), LightEmission = 0.5 })

	-- Shelf, jars and a sampler
	solid(home, Vector3.new(8, 0.3, 1.4), at(-9, 4.6, 9.6), WOOD, nil, Enum.Material.Wood)
	for i, color in { rgb(196, 74, 52), rgb(226, 176, 70), rgb(120, 156, 74), rgb(150, 92, 150) } do
		solid(home, Vector3.new(1.4, 1, 1), at(-11.4 + i * 1.5, 5.5, 9.5) * CFrame.Angles(0, 0, math.pi / 2), color, Enum.PartType.Cylinder)
		solid(home, Vector3.new(0.3, 1.1, 1.1), at(-11.4 + i * 1.5, 6.3, 9.5) * CFrame.Angles(0, 0, math.pi / 2), rgb(236, 224, 204), Enum.PartType.Cylinder)
	end
	solid(home, Vector3.new(7.2, 2.9, 0.2), at(-13.4, 8.6, 10.2), DARK_WOOD, nil, Enum.Material.Wood)
	note(home, at(-13.4, 8.6, 10.05), Vector3.new(6.6, 2.3, 0.1), "HOME SWEET HOME", rgb(246, 236, 212), RED, Enum.Font.PatrickHand)

	-- The table: white cloth, and red stripes both ways make it gingham
	solid(home, Vector3.new(14, 0.5, 8), at(0, -0.9, 0), WOOD, nil, Enum.Material.Wood)
	for _, x in { -6, 6 } do
		solid(home, Vector3.new(0.8, 3.4, 6.6), at(x, -2.5, 0), DARK_WOOD, nil, Enum.Material.Wood)
	end
	solid(home, Vector3.new(14.6, 0.14, 8.5), at(0, -0.58, 0), rgb(250, 244, 236))
	solid(home, Vector3.new(14.6, 1.6, 0.12), at(0, -1.3, -4.2), rgb(250, 244, 236))
	for i = -4, 4 do
		solid(home, Vector3.new(0.8, 0.02, 8.5), at(i * 1.6, -0.5, 0), RED).Transparency = 0.45
		solid(home, Vector3.new(0.8, 1.6, 0.02), at(i * 1.6, -1.3, -4.27), RED).Transparency = 0.45
	end
	for i = -2, 2 do
		solid(home, Vector3.new(14.6, 0.02, 0.8), at(0, -0.48, i * 1.6), RED).Transparency = 0.45
	end
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	solid(home, Vector3.new(0.16, 5.6, 5.6), at(0, -0.4, -0.6) * flat, rgb(250, 250, 246), Enum.PartType.Cylinder)
	solid(home, Vector3.new(0.18, 5, 5), at(0, -0.38, -0.6) * flat, rgb(214, 226, 236), Enum.PartType.Cylinder)
	for _, side in { -1, 1 } do
		solid(home, Vector3.new(0.18, 0.06, 2.6), at(side * 3.4, -0.44, -0.8), rgb(206, 212, 220), nil, Enum.Material.Metal)
		solid(home, Vector3.new(0.5, 0.06, 0.9), at(side * 3.4, -0.44, 0.7), rgb(206, 212, 220), nil, Enum.Material.Metal)
	end
	solid(home, Vector3.new(1.7, 1.1, 1.1), at(4.9, 0.4, 1.4) * flat, rgb(250, 250, 250), Enum.PartType.Cylinder)
	note(home, at(4.6, 0.25, -2.5) * CFrame.Angles(0.35, -0.3, 0.05), Vector3.new(2.8, 1.8, 0.06), "Eat up.\nLove, Nan", rgb(255, 250, 226), rgb(50, 60, 110), Enum.Font.IndieFlower)

	local lights = {}
	for _, spot in { Vector3.new(-4.8, -0.4, 0.8), Vector3.new(-5.7, -0.4, -1.4) } do
		local height = if spot.Z > 0 then 2 else 1.2
		solid(home, Vector3.new(height, 0.6, 0.6), at(spot.X, spot.Y + height / 2, spot.Z) * flat, rgb(250, 240, 216), Enum.PartType.Cylinder)
		solid(home, Vector3.new(0.14, 1.3, 1.3), at(spot.X, spot.Y, spot.Z) * flat, rgb(196, 150, 70), Enum.PartType.Cylinder)
		local flame = neon(home, Vector3.new(0.34, 0.8, 0.34), at(spot.X, spot.Y + height + 0.45, spot.Z), rgb(200, 120, 40))
		make("SpecialMesh", { MeshType = Enum.MeshType.Sphere, Parent = flame })
		local light = make("PointLight", { Color = rgb(255, 176, 96), Range = 22, Brightness = CANDLE, Parent = flame })
		table.insert(lights, { flame = flame, light = light, at = flame.CFrame })
	end

	-- The microwave, unplugged
	solid(home, Vector3.new(5.4, 3, 3.6), at(-13, -2.4, 6.4), WOOD, nil, Enum.Material.Wood)
	set.prop.Parent = home
	set.prop:ScaleTo(0.78)
	set.prop:PivotTo(at(-13, -0.9, 6.4) * CFrame.Angles(0, -0.45, 0))
	note(home, set.prop:GetPivot() * CFrame.new(0.4, 1.5, -1.85) * CFrame.Angles(0, 0, 0.1), Vector3.new(1.9, 1.2, 0.06), "Day off", rgb(255, 232, 120), rgb(60, 40, 30), Enum.Font.PatrickHand)

	return function()
		for i, candle in lights do
			local flicker = 0.85 + math.sin(os.clock() * 11 + i * 2) * 0.08 + math.sin(os.clock() * 23 + i) * 0.07
			candle.light.Brightness = CANDLE * flicker
			candle.flame.CFrame = candle.at * CFrame.Angles(0, 0, math.sin(os.clock() * 5 + i) * 0.12)
		end
	end, home
end

Finales[SceneFinales.HOMEMADE] = function(set: Set, screen: Screen): Finale
	local flicker, home = nil :: (() -> ())?, nil :: Folder?
	local guests: { Model } = {}
	local lit = false
	local function build()
		for tier = 3, 10 do
			SceneKit.strike(set, tier, tier)
		end
		for _, actor in set.actors do
			actor.model:Destroy()
		end
		table.clear(set.actors)
		table.clear(set.comets)
		set.pedestal:Destroy()
		set.lens.bloom.Intensity, set.lens.color.Contrast, set.lens.color.Saturation = 0.1, 0.05, 0.05
		Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness = rgb(104, 76, 60), rgb(104, 76, 60), 0
		screen.quiet = true
		flicker, home = buildHome(set)
		-- All six kinds of Food Buddy come to dinner.
		for i, data in Buddies.Buddies do
			local guest = ModelBuilder.build(data.Name, data.Parts)
			guest:ScaleTo(1.25)
			guest.Parent = home
			guests[i] = guest
		end
		(home :: Folder).Parent = set.folder
		set.hero.Parent = set.folder
		set.hero:ScaleTo(1.75)
		particles(hidden(set.folder, Vector3.new(2, 0.2, 2), STAGE * CFrame.new(0, 1.4, -0.6)), SceneKit.SMOKE, { Rate = 9, Lifetime = NumberRange.new(1.6, 2.6), Speed = NumberRange.new(1, 1.8), SpreadAngle = Vector2.new(12, 12), Size = NumberSequence.new(0.8, 2.4), Transparency = NumberSequence.new(0.78, 1), LightEmission = 0.3 })
	end
	local function look(age: number): CFrame
		local x = 1 - math.exp(-age * 0.32)
		local from = STAGE * Vector3.new(-6 + 6.6 * x, 3.2 + 1.2 * x, -14.5 + 3 * x)
		return CFrame.lookAt(from, STAGE * Vector3.new(0, 1.7 + 0.4 * x, 1))
	end
	local function live(now: number, cheer: number)
		if flicker then
			flicker()
		end
		set.hero:PivotTo(STAGE * CFrame.new(0, -0.28, -0.6) * CFrame.Angles(0, 0.35 + now * 0.12, 0))
		for i, guest in guests do
			local x = (i - 3.5) * 2.5
			local hop = math.abs(math.sin(now * (if cheer > 0 then 6 else 1.6) + i)) * (if cheer > 0 then 0.9 else 0.12)
			guest:PivotTo(STAGE * CFrame.new(x, -0.5 + hop, 4.6 + math.abs(x) * -0.12) * CFrame.Angles(0, x * -0.07, 0))
		end
	end
	return {
		-- Dark, quiet, and then somebody lights a candle.
		interlude = function(t: number, length: number): CFrame?
			local DARK = 1.35
			if t < 0.12 then
				screen.cover(BLACK, 1 - t / 0.12)
				return nil
			end
			if not home then
				build()
				playOn(set, "powerdown")
			end
			if t < DARK then
				screen.cover(BLACK, 0)
				screen.whisper(if t < 0.35 then "" elseif t < 0.85 then "Wait." else "What is that smell?")
			else
				if not lit then
					lit = true
					playOn(set, "musicbox")
				end
				screen.whisper("")
				screen.cover(BLACK, math.min(1, (t - DARK) / (length - DARK)))
			end
			live(t, 0)
			return look(math.max(0, t - DARK))
		end,
		reveal = function()
			screen.whisper(nil)
			screen.cover(BLACK, 1)
			screen.hearts = true
		end,
		update = function(now: number, since: number): CFrame?
			live(now, if since > 3 and since < 6 then 1 else 0)
			return look(since + 1.25)
		end,
	}
end

function SceneFinales.new(tier: number, set: Set, screen: Screen): Finale?
	local build = Finales[tier]
	return if build then build(set, screen) else nil
end

return SceneFinales
