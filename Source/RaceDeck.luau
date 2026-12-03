-- Legacy seven-item race deck. Expanded shop ownership and selections remain intact.
local Items = require(script.Parent.ItemConfig).Items
local Deck = {}

function Deck.read(profile)
	local owned, equipped = {}, {}
	local list = profile.LegacyRaceLoadout or profile.RaceLoadout
	for _, row in Items do
		local id = row.Id
		if profile.RaceOwned == nil or profile.RaceOwned[id] then
			owned[id] = true
			if list == nil or table.find(list, id) then equipped[id] = true end
		end
	end
	return equipped, owned
end

function Deck.set(profile, id, equip)
	local equipped, owned = Deck.read(profile)
	if not owned[id] then return false, "NotOwned" end
	if (equipped[id] == true) == equip then return true, "Unchanged" end
	equipped[id] = equip
	local ids = {}
	for _, row in Items do
		if equipped[row.Id] then table.insert(ids, row.Id) end
	end
	profile.LegacyRaceLoadout = ids
	return true, "Changed"
end

return Deck
