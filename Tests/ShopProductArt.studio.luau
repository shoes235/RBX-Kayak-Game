-- Run against a freshly opened review place or its play client.
local shared = game.ReplicatedStorage.PaddlePanic
local catalog = require(shared.ShopCatalog)
local art = require(shared.ProductArt)
local seen = {}
local mapped = 0
for id, entry in art do
	local item = assert(catalog.ById[id], id)
	assert(item.Thumbnail == entry.Image and item.ThumbnailRectOffset == entry.Offset, id)
	assert(item.ThumbnailRectSize == entry.Size and entry.Size.X > 0, id)
	assert(entry.Offset.X % entry.Size.X == 0 and entry.Offset.Y % entry.Size.Y == 0, id)
	local key = entry.Image .. "/" .. tostring(entry.Offset)
	assert(not seen[key], id .. " reuses a tile already assigned to " .. tostring(seen[key]))
	seen[key] = id
	mapped += 1
end
local active = 0
for _, item in catalog.Items do
	assert(item.Thumbnail:match("^rbxassetid://%d+$"), "Missing published image for " .. item.Id)
	if item.Active then
		active += 1
	end
end
return {total = #catalog.Items, active = active, mapped = mapped}
