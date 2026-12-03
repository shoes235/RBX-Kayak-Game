-- Edit-mode migration. Reuse published voting artwork for the loading card.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local maps = game.ServerStorage.Maps
local voting = require(game.ServerScriptService.PaddleVoting).new(nil, nil, maps)
local loading = game.StarterPlayer.StarterPlayerScripts.PaddleLoadingClient
local function substitute(source, previous, replacement)
	if source:find(replacement, 1, true) then return source end
	local first, last = source:find(previous, 1, true)
	assert(first, "Loading client anchor missing: " .. previous)
	return source:sub(1, first - 1) .. replacement .. source:sub(last + 1)
end
local body = substitute(loading.Source,
	"card.Hero.Thumbnail.Visible=false\n card.Hero.MapView.Visible=not card.Hero.Thumbnail.Visible",
	'card.Hero.Thumbnail.Visible=card.Hero.Thumbnail.Image~=""\n card.Hero.MapView.Visible=not card.Hero.Thumbnail.Visible')
body = substitute(body, "previewCamera=camera;previewWorld=world;world.Parent=viewport",
	"previewCamera=camera;previewWorld=world;world.Parent=viewport\n card.Hero.Thumbnail.Visible=false;viewport.Visible=true")
-- An empty attribute is truthy in Luau and previously hid five valid voting IDs.
for _, map in maps:GetChildren() do
	if map:GetAttribute("Thumbnail") == "" then map:SetAttribute("Thumbnail", nil) end
	if map:GetAttribute("ThumbnailImageId") == "" then map:SetAttribute("ThumbnailImageId", nil) end
end
local count = 0
for _, option in voting:maps("Classic") do
	if option.Thumbnail:match("^rbxassetid://%d+$") then
		maps[option.Id]:SetAttribute("Thumbnail", option.Thumbnail)
		count += 1
	end
end
if loading.Source ~= body then loading.Source = body end
return count
