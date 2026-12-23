--!strict
-- Codex-made art without an upload step: the PNGs are packed into Shared/Images and
-- painted into EditableImages here. An uploaded id in AssetIds always wins.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AssetIds = require(ReplicatedStorage.Shared.AssetIds)
local packed = ReplicatedStorage.Shared:WaitForChild("Images")

local Images = {}

local FALLBACK = {
	logo = "MICROWAVE A MEAL",
	icon_heat = "🔥",
	icon_tips = "💵",
	icon_level = "⭐",
	icon_rush = "🛎️",
	icon_upgrades = "🔧",
	icon_fork = "🍴",
	icon_aroma = "🌸",
	icon_flavour = "👅",
	icon_overload = "💥",
	icon_music = "🎵",
	mystery_meal = "❓",
}

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local lookup = table.create(256, 0)
for i = 1, #ALPHABET do
	lookup[string.byte(ALPHABET, i) + 1] = i - 1
end

local function decodeBase64(text: string): buffer
	local padding = if text:sub(-2) == "==" then 2 elseif text:sub(-1) == "=" then 1 else 0
	local size = #text // 4 * 3 - padding
	local out = buffer.create(size + 2)
	local cursor = 0
	for i = 1, #text, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local bits = lookup[a + 1] * 262144 + lookup[b + 1] * 4096 + lookup[c + 1] * 64 + lookup[d + 1]
		buffer.writeu8(out, cursor, bits // 65536)
		buffer.writeu8(out, cursor + 1, bits // 256 % 256)
		buffer.writeu8(out, cursor + 2, bits % 256)
		cursor += 3
		if cursor >= size then
			break
		end
	end
	return out
end

-- PackBits over palette indices; palette entries are RGBA.
local function unpack_(source: any): buffer
	local palette = decodeBase64(source.Palette)
	local data = decodeBase64(source.Data)
	local total = source.Width * source.Height
	local pixels = buffer.create(total * 4)
	local cursor, pixel = 0, 0
	while pixel < total do
		local header = buffer.readu8(data, cursor)
		cursor += 1
		if header < 128 then
			for _ = 0, header do
				buffer.writeu32(pixels, pixel * 4, buffer.readu32(palette, buffer.readu8(data, cursor) * 4))
				cursor += 1
				pixel += 1
			end
		else
			local color = buffer.readu32(palette, buffer.readu8(data, cursor) * 4)
			cursor += 1
			for _ = 1, header - 126 do
				buffer.writeu32(pixels, pixel * 4, color)
				pixel += 1
			end
		end
	end
	return pixels
end

local cache: { [string]: Content | false } = {}
local loading: { [string]: boolean } = {}

local function load(name: string): Content | false
	while loading[name] do
		task.wait()
	end
	if cache[name] ~= nil then
		return cache[name]
	end
	loading[name] = true
	local result: Content | false = false
	local id = AssetIds.Images[name]
	if id and id ~= 0 then
		result = Content.fromUri("rbxassetid://" .. id)
	else
		local module = packed:FindFirstChild(name)
		if module and module:IsA("ModuleScript") then
			local ok, content = pcall(function(): Content
				local source = (require :: any)(module)
				local size = Vector2.new(source.Width, source.Height)
				local image = AssetService:CreateEditableImage({ Size = size })
				image:WritePixelsBuffer(Vector2.zero, size, unpack_(source))
				return Content.fromObject(image)
			end)
			if ok then
				result = content
			else
				warn("[Images] using fallback for", name, content)
			end
		end
	end
	cache[name] = result
	loading[name] = false
	return result
end

-- Shows `name` on the label; falls back to an emoji or text if the image cannot load.
function Images.apply(label: ImageLabel | ImageButton, name: string)
	label:SetAttribute("Image", name)
	task.spawn(function()
		local content = load(name)
		if label:GetAttribute("Image") ~= name then
			return -- reassigned while loading
		end
		local fallback = label:FindFirstChild("Fallback")
		if content then
			label.ImageContent = content
			if fallback then
				fallback:Destroy()
			end
		elseif FALLBACK[name] or name:sub(1, 5) == "food_" or name:sub(1, 6) == "buddy_" then
			local text = (fallback or Instance.new("TextLabel")) :: TextLabel
			text.Name = "Fallback"
			text.Size = UDim2.fromScale(1, 1)
			text.BackgroundTransparency = 1
			text.TextScaled = true
			text.Font = Enum.Font.FredokaOne
			text.TextColor3 = Color3.new(1, 1, 1)
			text.Text = FALLBACK[name] or "🍽️"
			text.Parent = label
		end
	end)
end

-- Unpack everything early, one per frame, so no icon pops in late.
function Images.preload()
	for _, module in packed:GetChildren() do
		load(module.Name)
		task.wait()
	end
end

return Images
