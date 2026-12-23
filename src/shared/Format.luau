--!strict
local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No" }

function Format.number(value: number): string
	if value < 1000 then
		return if value < 10 and value % 1 >= 0.05 then string.format("%.1f", value) else tostring(math.floor(value))
	end
	local group = math.min(math.floor(math.log10(value) / 3), #SUFFIXES - 1)
	local text = string.format("%.2f", math.floor(value / 1000 ^ group * 100) / 100)
	return (text:gsub("%.?0+$", "")) .. SUFFIXES[group + 1]
end

-- 1204 becomes "1,204".
function Format.commas(value: number): string
	local digits = string.format("%d", value)
	return (digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- "x2.5", but "x10" and "x2,500" when there is nothing after the point.
function Format.times(value: number): string
	local tenths = math.floor(value * 10 + 0.5)
	return "x" .. Format.commas(tenths // 10) .. (if tenths % 10 == 0 then "" else "." .. tenths % 10)
end

function Format.clock(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

return Format
