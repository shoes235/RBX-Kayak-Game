-- Run in Studio Edit mode after installing the lobby settings and map artwork.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local panel = game.StarterGui.SessionHUD.SettingsOverlay.Panel
local button = panel:FindFirstChild("GraphicsQuality")
if not button then
	button = panel.Race:Clone()
	button.Name = "GraphicsQuality"
	button.Parent = panel
end
button.Position = panel.Race.Position + UDim2.fromOffset(0, 60)
button:SetAttribute("Caption", "그래픽 품질")
button.Text = "그래픽 품질   ·   보통"
panel.Heading.Text = "설정"
panel.Size = UDim2.new(panel.Size.X.Scale, panel.Size.X.Offset, 0, 310)
panel.Bounds.MaxSize = Vector2.new(panel.Bounds.MaxSize.X, 310)

-- Optional scenery only. Course signs, hazards and collision geometry stay visible.
local accents = {FacetedShoreRock=true, PalmFrond=true, RoofGarden=true, SnowCap=true, LavaGlow=true}
local count = 0
for _, map in game.ServerStorage.Maps:GetChildren() do
	local function mark(part)
		if part:IsA("BasePart") and part.Anchored and not part.CanCollide and not part.CanQuery and not part.CanTouch then
			part:AddTag("PaddleOptionalScenery")
			count += 1
		end
	end
	local visuals = map:FindFirstChild("Visuals")
	if visuals then
		for _, part in visuals:GetChildren() do
			if accents[part.Name] then mark(part) end
		end
	end
	local scenery = map:FindFirstChild("Scenery")
	local details = scenery and scenery:FindFirstChild("ThemeDetail")
	if details then
		for _, part in details:GetDescendants() do mark(part) end
	end
	task.wait()
end
return count
