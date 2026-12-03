-- Edit-mode pass for the authored lobby surfaces. Shared by the shop and inventory.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local hud = game.StarterGui.SessionHUD
local ink = Color3.fromHex("243047")
local ocean = Color3.fromHex("106180")
local white = Color3.new(1, 1, 1)

for _, popup in {hud.ShopPopup, hud.ServerPopup, hud.PartyPopup} do
	popup.Title.TextColor3 = ink
	popup.Close.BackgroundColor3 = Color3.fromHex("AB3546")
	popup.Close.TextColor3 = white
end
local timer = hud.ShopPopup.RotationTimer
timer.BackgroundColor3 = ocean
timer.BackgroundTransparency = 0
timer.TextColor3 = white
hud.PartyPopup.Party.BackgroundColor3 = ocean
hud.PartyPopup.Party.TextColor3 = white
hud.PartyPopup.Target.PlaceholderColor3 = Color3.fromHex("48556B")
return "Three popup headings, close controls, timer, party badge and search hint styled"
