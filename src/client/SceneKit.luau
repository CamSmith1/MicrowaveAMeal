--!strict
-- The toolbox every cutscene is built from: an empty stage far above the restaurant, and effects to put on it.
-- The camera looks along +Z, so props face -Z.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Rarity = require(script.Parent.Rarity)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local make = Ui.make
local rgb = Color3.fromRGB

local SceneKit = {}
local STAGE = CFrame.new(0, 3000, 0) -- the prop stands here
local HERO = STAGE * CFrame.new(0, 1.7, -1) -- and what comes out of it floats here
SceneKit.STAGE, SceneKit.HERO = STAGE, HERO
SceneKit.SPARKLE, SceneKit.SMOKE, SceneKit.RING, SceneKit.SQUARE = "sparkles_main.dds", "smoke_main.dds", "explosion01_shockwave_main.dds", "SquareParticle.png"
SceneKit.CONFETTI = { rgb(255, 92, 92), rgb(255, 205, 74), rgb(96, 208, 120), rgb(92, 160, 255), rgb(220, 120, 255) }

export type Actor = { model: Model, at: CFrame }
export type Set = {
	folder: Folder,
	pedestal: Folder, -- the round stand and everything circling it
	prop: Model, -- what the scene starts with
	hero: Model, -- what comes out of it
	actors: { Actor }, -- others who turn up to watch
	comets: { Part },
	energy: ParticleEmitter,
	rings: { ParticleEmitter },
	walls: { Part },
	lens: { blur: BlurEffect, bloom: BloomEffect, color: ColorCorrectionEffect },
	layers: { [number]: Folder },
	moving: { [number]: (number, number) -> () }, -- per layer, every frame: seconds since the start and since the last frame
	colored: { (Color3) -> () }, -- things that follow the colour of the moment
	lift: number, -- how far the prop is off the ground
	shake: number,
	punch: number, -- a sudden zoom that settles again
	tilt: number,
	frozen: number, -- the camera does not move before this time
}

function SceneKit.neon(parent: Instance, size: Vector3, cframe: CFrame, color: Color3, shape: Enum.PartType?): Part
	return make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Shape = shape or Enum.PartType.Block,
		Size = size,
		CFrame = cframe,
		Color = color,
		Parent = parent,
	})
end
local neon = SceneKit.neon

-- The same, but lit like an ordinary thing.
function SceneKit.solid(parent: Instance, size: Vector3, cframe: CFrame, color: Color3, shape: Enum.PartType?, material: Enum.Material?): Part
	local part = neon(parent, size, cframe, color, shape)
	part.Material = material or Enum.Material.SmoothPlastic
	return part
end

function SceneKit.hidden(parent: Instance, size: Vector3, cframe: CFrame): Part
	local part = neon(parent, size, cframe, Color3.new())
	part.Transparency = 1
	return part
end
local hidden = SceneKit.hidden

-- Glowing particles, unless told otherwise.
function SceneKit.particles(parent: Instance, texture: string, props: { [string]: any }): ParticleEmitter
	props.Texture = "rbxasset://textures/particles/" .. texture
	props.LightEmission = props.LightEmission or 1
	props.LightInfluence = 0
	props.Parent = parent
	return make("ParticleEmitter", props)
end
local particles = SceneKit.particles

function SceneKit.follow(set: Set, instance: ParticleEmitter | Beam)
	table.insert(set.colored, function(color)
		instance.Color = ColorSequence.new(color)
	end)
end
local follow = SceneKit.follow

function SceneKit.strike(set: Set, first: number, last: number)
	for tier = first, last do
		if set.layers[tier] then
			set.layers[tier]:Destroy()
			set.layers[tier] = nil
		end
		set.moving[tier] = nil
	end
end

-- An empty stage: a room of plain colour, a pedestal with a lit rim, energy flowing in and comets circling.
function SceneKit.new(sky: Color3, prop: Model, hero: Model): Set
	local folder = make("Folder", { Name = "Cutscene", Parent = workspace })
	local walls = {}
	for _, axis in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
		for _, side in { -1, 1 } do
			table.insert(walls, neon(folder, Vector3.one * 400 - axis * 398, STAGE * CFrame.new(axis * side * 200), sky))
		end
	end
	prop.Parent, hero.Parent = folder, folder
	local pedestal = make("Folder", { Name = "Pedestal", Parent = folder })
	local camera = workspace.CurrentCamera
	local set: Set = {
		folder = folder,
		pedestal = pedestal,
		prop = prop,
		hero = hero,
		actors = {},
		comets = {},
		rings = {},
		walls = walls,
		energy = particles(hidden(pedestal, Vector3.one * 19, STAGE * CFrame.new(0, 2, 0)), SceneKit.SPARKLE, {
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = NumberSequence.new(1.6),
			Rate = 90,
			Lifetime = NumberRange.new(0.4, 0.6),
			Speed = NumberRange.new(13, 17),
			Size = NumberSequence.new(0.7, 0.1),
			Transparency = NumberSequence.new(0.7, 0.1),
		}),
		lens = {
			blur = make("BlurEffect", { Size = 0, Parent = camera }),
			bloom = make("BloomEffect", { Intensity = 0.3, Size = 24, Threshold = 1.5, Parent = camera }),
			color = make("ColorCorrectionEffect", { Contrast = 0.08, Saturation = 0.12, Parent = camera }),
		},
		layers = {},
		moving = {},
		colored = {},
		lift = 0,
		shake = 0,
		punch = 0,
		tilt = 1,
		frozen = 0,
	}
	follow(set, set.energy)

	-- A little white light from the front, and the colour of the moment from inside, behind and below. Lamps take a
	-- moment to come on this far from the restaurant, so most of the light is the ambient set by Cutscene.
	local front = make("PointLight", { Range = 34, Color = rgb(255, 244, 228), Parent = hidden(pedestal, Vector3.one, STAGE * CFrame.new(5, 8, -11)) })
	table.insert(set.colored, function(color)
		front.Brightness = 0.5 * Rarity.dim(color)
	end)
	for _, spot in { STAGE * CFrame.new(-6, 5, 5), STAGE * CFrame.new(6, -2, -3), STAGE * CFrame.new(0.6, 1.8, -0.4) } do
		local light = make("PointLight", { Range = 16, Brightness = 0.35, Parent = hidden(pedestal, Vector3.one, spot) })
		table.insert(set.colored, function(color)
			light.Color, light.Brightness = color, 0.35 * Rarity.dim(color)
		end)
	end
	-- One ring of light faces the camera, another races across the floor.
	for i, facing in { Enum.ParticleOrientation.FacingCamera, Enum.ParticleOrientation.VelocityPerpendicular } do
		set.rings[i] = particles(hidden(folder, Vector3.one, STAGE * CFrame.new(0, if i == 1 then 2 else -0.2, if i == 1 then 3 else 0)), SceneKit.RING, {
			Enabled = false,
			Lifetime = NumberRange.new(0.6),
			Speed = NumberRange.new(0.01),
			Orientation = facing,
			Size = NumberSequence.new(4, 36),
			Transparency = NumberSequence.new(0.1, 1),
		})
		follow(set, set.rings[i])
	end
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	neon(pedestal, Vector3.new(0.5, 11, 11), STAGE * CFrame.new(0, -0.3, 0) * flat, rgb(12, 9, 12), Enum.PartType.Cylinder)
	local rim = neon(pedestal, Vector3.new(0.16, 11.5, 11.5), STAGE * CFrame.new(0, -0.2, 0) * flat, Color3.new(), Enum.PartType.Cylinder)
	table.insert(set.colored, function(color)
		rim.Color = color:Lerp(Color3.new(), 0.35)
	end)
	for i = 1, 4 do
		set.comets[i] = SceneKit.comet(set, pedestal, 0.22)
	end
	return set
end

-- A ball of light with a tail
function SceneKit.comet(set: Set, parent: Instance, size: number): Part
	local ball = neon(parent, Vector3.one * size, STAGE, Color3.new(1, 1, 1), Enum.PartType.Ball)
	local head, tail = make("Attachment", { Position = Vector3.new(0, size * 0.9, 0), Parent = ball }), make("Attachment", { Position = Vector3.new(0, -size * 0.9, 0), Parent = ball })
	local trail = make("Trail", { Attachment0 = head, Attachment1 = tail, Lifetime = 0.45, MinLength = 0.05, FaceCamera = true, LightEmission = 1, LightInfluence = 0, WidthScale = NumberSequence.new(1, 0), Transparency = NumberSequence.new(0.1, 1), Parent = ball })
	table.insert(set.colored, function(color)
		trail.Color = ColorSequence.new(color)
		ball.Color = color:Lerp(Color3.new(), 0.3)
	end)
	return ball
end

function SceneKit.paint(set: Set, color: Color3, sky: Color3)
	for _, wall in set.walls do
		TweenService:Create(wall, TweenInfo.new(0.35), { Color = sky }):Play()
	end
	for _, paint in set.colored do
		paint(color)
	end
end

-- A ring of light, and a kick for the lens
function SceneKit.pulse(set: Set)
	for _, ring in set.rings do
		ring:Emit(1)
	end
	set.punch = 1
	set.tilt = -set.tilt
	set.shake = math.max(set.shake, 0.3)
	if not GuiService.ReducedMotionEnabled then
		set.lens.blur.Size = 12
		TweenService:Create(set.lens.blur, TweenInfo.new(0.25), { Size = 0 }):Play()
	end
end

-- Triangles of light fanning out behind the prop. Returns what turns them.
function SceneKit.rays(set: Set, parent: Instance, count: number, speed: number, brightness: number): (number) -> ()
	local hub = hidden(parent, Vector3.one, STAGE * CFrame.new(0, 2, 7))
	local middle = make("Attachment", { Parent = hub })
	for i = 1, count do
		local angle = i / count * 2 * math.pi
		local tip = make("Attachment", { Position = Vector3.new(math.cos(angle), math.sin(angle), 0) * 45, Parent = hub })
		follow(set, make("Beam", {
			Attachment0 = middle,
			Attachment1 = tip,
			Width0 = 0.2,
			Width1 = 45 * math.pi / count,
			Segments = 1,
			FaceCamera = true,
			LightEmission = 1,
			LightInfluence = 0,
			Transparency = NumberSequence.new(1 - brightness, 1),
			Parent = hub,
		}))
	end
	return function(now)
		hub.CFrame = STAGE * CFrame.new(0, 2, 7) * CFrame.Angles(0, 0, now * speed)
	end
end

-- Fireworks go off behind the hero, one every `gap` seconds.
function SceneKit.fireworks(set: Set, main: Color3, gap: number): (number) -> ()
	local nextAt = 0.1
	return function(since)
		if since < nextAt then
			return
		end
		nextAt = since + gap
		local shell = hidden(set.folder, Vector3.one, STAGE * CFrame.new(math.random(-13, 13), math.random(1, 9), math.random(5, 13)))
		local color = if math.random() < 0.5 then main else SceneKit.CONFETTI[math.random(#SceneKit.CONFETTI)]
		particles(shell, SceneKit.SPARKLE, {
			Enabled = false,
			Lifetime = NumberRange.new(0.6, 1.3),
			Speed = NumberRange.new(9, 19),
			Drag = 2.4,
			Acceleration = Vector3.new(0, -7, 0),
			SpreadAngle = Vector2.new(180, 180),
			Size = NumberSequence.new(1.1, 0),
			Color = ColorSequence.new(Color3.new(1, 1, 1), color),
		}):Emit(46)
		particles(shell, SceneKit.RING, { Enabled = false, Lifetime = NumberRange.new(0.35), Speed = NumberRange.new(0), Size = NumberSequence.new(1, 9), Transparency = NumberSequence.new(0.2, 1), Color = ColorSequence.new(color) }):Emit(1)
		make("PointLight", { Color = color, Range = 20, Brightness = 0.6 * Rarity.dim(color), Parent = shell })
		Debris:AddItem(shell, 1.4)
	end
end

-- Coloured beams sweeping down onto the hero from above
function SceneKit.spotlights(set: Set, count: number): (number) -> ()
	local rig = hidden(set.folder, Vector3.one, STAGE)
	local tips = {}
	for i = 1, count do
		local lamp = make("Attachment", { Position = Vector3.new((i - (count + 1) / 2) * 5, 15, 5), Parent = rig })
		tips[i] = make("Attachment", { Parent = rig })
		follow(set, make("Beam", { Attachment0 = lamp, Attachment1 = tips[i], Width0 = 0.5, Width1 = 5.5, Segments = 1, FaceCamera = true, LightEmission = 1, LightInfluence = 0, Transparency = NumberSequence.new(0.45, 0.92), Parent = rig }))
	end
	return function(now)
		for i, tip in tips do
			tip.Position = Vector3.new(math.sin(now * 1.7 + i * 1.3) * 5, -1.5, math.cos(now * 1.3 + i) * 2 + 1)
		end
	end
end

function SceneKit.confetti(set: Set)
	local sky = hidden(set.folder, Vector3.new(26, 1, 10), STAGE * CFrame.new(0, 11, 0))
	for _, color in SceneKit.CONFETTI do
		particles(sky, SceneKit.SQUARE, {
			Rate = 9,
			Lifetime = NumberRange.new(2.4, 3.4),
			Speed = NumberRange.new(1, 5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -5, 0),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-260, 260),
			Size = NumberSequence.new(0.28),
			LightEmission = 0,
			Color = ColorSequence.new(color),
		}):Emit(16)
	end
end

-- The moment it comes out: for a blink everything is black and white, then the colour floods back in and a bubble
-- of light bursts outwards.
function SceneKit.burst(set: Set, color: Color3, bloom: number)
	SceneKit.pulse(set)
	set.energy.Enabled = false
	local lens = set.lens
	if not GuiService.ReducedMotionEnabled then
		lens.color.Saturation, lens.color.Contrast = -1, 0.7
		lens.bloom.Intensity = 1
		lens.blur.Size = 26
		TweenService:Create(lens.blur, TweenInfo.new(0.4), { Size = 0 }):Play()
	end
	TweenService:Create(lens.color, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Saturation = 0.2, Contrast = 0.1 }):Play()
	TweenService:Create(lens.bloom, TweenInfo.new(0.9), { Intensity = bloom }):Play()
	local bubble = neon(set.folder, Vector3.one, HERO, color, Enum.PartType.Ball)
	bubble.Transparency = 0.35
	TweenService:Create(bubble, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * 30, Transparency = 1 }):Play()
	Debris:AddItem(bubble, 0.5)
end

function SceneKit.blowUp(set: Set)
	set.shake = 1.1
	Sounds.play("boom")
	Sounds.play("shatter")
	for _, piece in set.prop:GetChildren() do
		if piece:IsA("BasePart") then
			piece.Anchored = false
			local away = piece.Position - HERO.Position + Vector3.new(math.random() - 0.5, 0.9, 0.4 + math.random() * 0.6)
			piece.AssemblyLinearVelocity = away.Unit * math.random(26, 58)
			piece.AssemblyAngularVelocity = Vector3.new(math.random(-16, 16), math.random(-16, 16), math.random(-16, 16))
		end
	end
	Debris:AddItem(set.prop, 3)
end

-- Every frame ------------------------------------------------------------------------------------------------------
function SceneKit.circle(set: Set, turn: number, radius: number, visible: boolean)
	for i, comet in set.comets do
		local angle = turn + i * math.pi / 2
		comet.Transparency = if visible then 0 else 1
		comet.CFrame = STAGE * CFrame.new(0, 2 + set.lift, 0) * CFrame.Angles(i * 0.7, 0, i * 0.9) * CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
	end
end

-- Points the camera, with whatever shake and zoom are left over from the last bang.
function SceneKit.film(set: Set, now: number, dt: number, from: Vector3, target: Vector3)
	local calm = GuiService.ReducedMotionEnabled
	set.shake *= math.exp(-dt * 5)
	set.punch *= math.exp(-dt * 7)
	if now < set.frozen then
		return
	end
	local camera = workspace.CurrentCamera
	local jolt = if calm then Vector3.zero else Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * set.shake
	local kick = if calm then 0 else set.punch
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 60 - kick * 14
	camera.CFrame = CFrame.lookAt(from, target) * CFrame.new(jolt) * CFrame.Angles(0, 0, kick * 0.07 * set.tilt)
end

function SceneKit.destroy(set: Set)
	set.folder:Destroy()
	for _, effect in { set.lens.blur, set.lens.bloom, set.lens.color } :: { PostEffect } do
		effect:Destroy()
	end
end

return SceneKit
