-- Replace the authored dot layers with their published transparent textures.
assert(not game:GetService("RunService"):IsRunning())
local hud = game.StarterGui.SessionHUD
local function texture(layer, asset)
	local image = layer:FindFirstChild("DotTexture") or Instance.new("ImageLabel")
	image.Name = "DotTexture"
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ZIndex = layer.ZIndex
	image.Image = "rbxassetid://" .. asset
	image.Parent = layer
	for _, dot in layer:GetChildren() do
		if dot.Name == "Dot" and dot:IsA("Frame") then dot.Visible = false end
	end
end
for _, layer in {hud.ShopPopup.DitherPattern, hud.PartyPopup.Halftone, hud.ServerPopup.Halftone} do
	texture(layer, "134203995155583")
end
for _, popup in {hud.ServerPopup, hud.PartyPopup} do
	for _, button in popup:GetChildren() do
		local layer = button:FindFirstChild("Dots")
		if button:IsA("GuiButton") and layer then texture(layer, "135592988120455") end
	end
end
