-- Run in Studio Edit mode after installing the lobby settings and map artwork.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local panel = game.StarterGui.SessionHUD.SettingsOverlay.Panel
local button = panel:FindFirstChild("GraphicsQuality")
if not button then
	button = panel.Race:Clone()
	button.Name = "GraphicsQuality"
	button.Parent = panel
end
-- Keep four full-size touch targets inside the phone's landscape safe area.
for i, name in {"Click", "Fall", "Race", "GraphicsQuality"} do
	local row = panel[name]
	row.Position = UDim2.new(0, 16, .19 * i, 0)
	row.Size = UDim2.new(1, -32, 0, 44)
end
panel.Close.Position = UDim2.new(1, -56, 0, 2)
panel.Heading.Position = UDim2.fromOffset(16, 2)
button:SetAttribute("Caption", "그래픽 품질")
button.Text = "그래픽 품질   ·   보통"
panel.Heading.Text = "설정"
panel.Size = UDim2.new(panel.Size.X.Scale, panel.Size.X.Offset, 1, -12)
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
