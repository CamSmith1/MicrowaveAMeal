--!strict
-- Food Buddies and Aromas: rolling, pity, merging and equipping. Pure changes to Data.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Spins = {}
local random = Random.new()

-- Each vending machine and each spice rack keeps its own counter.
function Spins.pityKey(kind: string, machine: number): string
	return kind .. machine
end

-- Writes a buddy into the book. A Golden or Burnt one proves the plainer ones were owned too.
function Spins.discover(data: Config.Data, key: string)
	local _, rarity, grade = Config.parseItem(key)
	if rarity and grade then
		for i = 1, grade do
			data.Found[rarity .. "-" .. i] = true
		end
	end
end

function Spins.roll(data: Config.Data, kind: string, machine: number): (string, number)
	local pityKey = Spins.pityKey(kind, machine)
	local pity = (data.Pity[pityKey] or 0) + 1
	local odds = Config.odds(Config.luck(data))
	-- The fiftieth dry spin only rolls between Epic and better.
	local first = if pity >= Config.PITY_SPINS then Config.PITY_RARITY else 1

	local total = 0
	for i = first, #odds do
		total += odds[i]
	end
	local pick = random:NextNumber() * total
	local rarity = first
	for i = first, #odds do
		rarity = i
		pick -= odds[i]
		if pick <= 0 then
			break
		end
	end

	data.Pity[pityKey] = if rarity >= Config.PITY_RARITY then 0 else pity
	local key = Config.itemKey(machine, rarity, 1)
	local bag = if kind == "Buddy" then data.Buddies else data.Aromas
	bag[key] = (bag[key] or 0) + 1
	if kind == "Buddy" then
		Spins.discover(data, key)
	end
	return key, rarity
end

local function equippedCount(data: Config.Data, key: string): number
	local count = 0
	for _, equipped in data.Equipped do
		if equipped == key then
			count += 1
		end
	end
	return count
end

function Spins.equipBuddy(data: Config.Data, key: string): string?
	if #data.Equipped >= Config.buddySlots(data) then
		return "All buddy slots are full. Unequip one first."
	end
	if (data.Buddies[key] or 0) <= equippedCount(data, key) then
		return "You don't have a spare one of those."
	end
	table.insert(data.Equipped, key)
	return nil
end

function Spins.unequipBuddy(data: Config.Data, key: string)
	local index = table.find(data.Equipped, key)
	if index then
		table.remove(data.Equipped, index)
	end
end

function Spins.equipAroma(data: Config.Data, key: string)
	if data.Aroma == key then
		data.Aroma = ""
	elseif (data.Aromas[key] or 0) > 0 then
		data.Aroma = key
	end
end

-- Three of the same buddy become one of the next grade.
function Spins.merge(data: Config.Data, key: string): (string?, string?)
	local machine, rarity, grade = Config.parseItem(key)
	local owned = data.Buddies[key] or 0
	if not machine or not rarity or not grade or grade >= #Config.Grades or owned < Config.MERGE_COUNT then
		return nil, "You need three of the same buddy."
	end
	local left = owned - Config.MERGE_COUNT
	data.Buddies[key] = if left > 0 then left else nil
	local merged = Config.itemKey(machine, rarity, grade + 1)
	data.Buddies[merged] = (data.Buddies[merged] or 0) + 1
	Spins.discover(data, merged)

	-- If the merge used up equipped ones, the new buddy takes their place.
	local wasEquipped = false
	while equippedCount(data, key) > left do
		Spins.unequipBuddy(data, key)
		wasEquipped = true
	end
	if wasEquipped then
		table.insert(data.Equipped, merged)
	end
	return merged, nil
end

-- Every owned copy, best first, into the free slots.
function Spins.equipBest(data: Config.Data, kind: string)
	local bag = if kind == "Buddy" then data.Buddies else data.Aromas
	local keys = {}
	for key in bag do
		table.insert(keys, key)
	end
	table.sort(keys, function(a, b)
		local x, y = Config.itemValue(kind, a), Config.itemValue(kind, b)
		return if x == y then a < b else x > y
	end)
	if kind == "Aroma" then
		data.Aroma = keys[1] or ""
		return
	end
	table.clear(data.Equipped)
	for _, key in keys do
		for _ = 1, bag[key] do
			if #data.Equipped >= Config.buddySlots(data) then
				return
			end
			table.insert(data.Equipped, key)
		end
	end
end

-- Merges spare buddies only, with the best ones put on before and after, so Heat never drops.
function Spins.mergeAll(data: Config.Data): number
	Spins.equipBest(data, "Buddy")
	local merged = 0
	for grade = 1, #Config.Grades - 1 do
		for key, owned in table.clone(data.Buddies) do
			local machine, rarity, itsGrade = Config.parseItem(key)
			if machine and rarity and itsGrade == grade then
				local times = (owned - equippedCount(data, key)) // Config.MERGE_COUNT
				if times > 0 then
					local left = owned - times * Config.MERGE_COUNT
					data.Buddies[key] = if left > 0 then left else nil
					local result = Config.itemKey(machine, rarity, grade + 1)
					data.Buddies[result] = (data.Buddies[result] or 0) + times
					Spins.discover(data, result)
					merged += times
				end
			end
		end
	end
	Spins.equipBest(data, "Buddy")
	return merged
end

return Spins
