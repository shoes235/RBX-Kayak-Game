-- Run in Edit mode on the target authoring copy after the map templates are installed.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local photos = {
	EgyptianOasis = "rbxassetid://114938279068112",
	FloodedCity = "rbxassetid://126226219938721",
	FrozenOcean = "rbxassetid://125188732518281",
	HauntedMansion = "rbxassetid://139722288259963",
	LostOcean = "rbxassetid://100813796877374",
	PirateBay = "rbxassetid://106872877482318",
	RapidCanyon = "rbxassetid://101745942192326",
	Sewer = "rbxassetid://80445308593074",
	StormySea = "rbxassetid://118362000148418",
	TropicalIsland = "rbxassetid://70495287457216",
	VolcanicIsland = "rbxassetid://122085452191303",
	WildRiver = "rbxassetid://84632276555389",
}
local maps = game.ServerStorage.Maps
local loading = game.StarterPlayer.StarterPlayerScripts.PaddleLoadingClient
for id in photos do assert(maps:FindFirstChild(id), "Missing map " .. id) end
local function substitute(source, previous, replacement)
	if source:find(replacement, 1, true) then return source end
	local first, last = source:find(previous, 1, true)
	assert(first, "Loading client anchor missing: " .. previous)
	return source:sub(1, first - 1) .. replacement .. source:sub(last + 1)
end
local body = loading.Source:gsub("\r\n", "\n")
body = substitute(body, "card.Hero.Thumbnail.Visible=false\n card.Hero.MapView.Visible=not card.Hero.Thumbnail.Visible",
	'card.Hero.Thumbnail.Visible=card.Hero.Thumbnail.Image~=""\n card.Hero.MapView.Visible=not card.Hero.Thumbnail.Visible')
body = substitute(body, "previewCamera=camera;previewWorld=world;world.Parent=viewport",
	"previewCamera=camera;previewWorld=world;world.Parent=viewport\n card.Hero.Thumbnail.Visible=false;viewport.Visible=true")
if body ~= loading.Source:gsub("\r\n", "\n") then loading.Source = body end
local count = 0
for id, image in photos do
	maps[id]:SetAttribute("ThumbnailImageId", image)
	count += 1
end
return count
