-- Add the two missing inventory glyphs to the existing editable HUD.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local icons = game.StarterGui.PaddleHUD.ItemSlot.Icons
local rgb = Color3.fromRGB
local function icon(name)
	if icons:FindFirstChild(name) then return nil end
	local f = Instance.new("Frame")
	f.Name, f.BackgroundTransparency, f.Visible = name, 1, false
	f.Size, f.Position = icons.Rocket.Size, icons.Rocket.Position
	f.Parent = icons
	return f
end
local function shape(parent, name, x, y, width, height, angle, color)
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
	f.Rotation, f.BackgroundColor3, f.BorderSizePixel = angle, color, 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	f.Parent = parent
	return f
end
local whirl = icon("Whirlpool")
if whirl then
	local ink, foam = rgb(62, 50, 137), rgb(139, 221, 255)
	shape(whirl, "Mouth", 22, 15, 38, 12, -8, ink)
	shape(whirl, "Foam", 22, 14, 27, 4, -8, foam)
	shape(whirl, "Spiral", 21, 24, 26, 7, -14, rgb(139, 120, 247))
	shape(whirl, "Curl", 20, 32, 17, 5, -22, foam)
	shape(whirl, "Tip", 20, 38, 7, 4, -34, ink)
end
local paddle = icon("SuperPaddle")
if paddle then
	local gold, ink = rgb(255, 206, 67), rgb(43, 56, 82)
	shape(paddle, "Shaft", 24, 24, 5, 39, 36, ink)
	shape(paddle, "UpperBlade", 33, 12, 10, 18, 36, gold)
	shape(paddle, "LowerBlade", 15, 36, 10, 18, 36, gold)
	shape(paddle, "SpeedTop", 12, 15, 13, 3, 0, rgb(61, 179, 223))
	shape(paddle, "SpeedLower", 9, 21, 10, 3, 0, rgb(61, 179, 223))
end

-- Restore identifiable surfaces on legacy smooth-plastic course hazards.
local materials = {DriftingLog = Enum.Material.Wood, MovingIceberg = Enum.Material.Glacier,
	CollapsingIce = Enum.Material.Ice, CollapsingBridge = Enum.Material.WoodPlanks}
local modified = 0
for _, map in game.ServerStorage.Maps:GetChildren() do
	local folder = map:FindFirstChild("MovingObstacles")
	if not folder then continue end
	for _, part in folder:GetChildren() do
		local material = materials[part.Name]
		if part:IsA("BasePart") and material and part.Material == Enum.Material.SmoothPlastic then
			-- Retain the former surface's mass, friction and restitution.
			part.CustomPhysicalProperties = part.CurrentPhysicalProperties
			part.Material = material
			modified += 1
		end
	end
end
-- Whirlpool and Banana already create world objects in PaddleGear.
local shared = game.ReplicatedStorage.PaddlePanic
local models = shared.VisualAssets:FindFirstChild("ItemModels")
if not models then
	models = Instance.new("Folder")
	models.Name, models.Parent = "ItemModels", shared.VisualAssets
end
local cream, navy, cyan = rgb(254, 249, 222), rgb(30, 57, 88), rgb(64, 202, 236)
local function newModel(id)
	if models:FindFirstChild(id) then return nil end
	local model = Instance.new("Model")
	model.Name = id
	model.WorldPivot = CFrame.identity
	return model
end
local function piece(model, name, size, cf, color, shapeType)
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame, part.Color = name, size, cf, color
	part.Shape = shapeType or Enum.PartType.Block
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Parent = model
	return part
end
local ball, tube = Enum.PartType.Ball, Enum.PartType.Cylinder
local rocket = newModel("Rocket")
if rocket then
	local axis = CFrame.Angles(0, math.pi / 2, 0)
	piece(rocket, "Fuselage", Vector3.new(2.4, 1, 1), axis, cream, tube)
	piece(rocket, "Nose", Vector3.new(1.02, 1.02, 1.3), CFrame.new(0, 0, -1.1), rgb(255, 104, 70), ball)
	piece(rocket, "Nozzle", Vector3.new(0.36, 0.83, 0.83), CFrame.new(0, 0, 1.21) * axis, navy, tube)
	piece(rocket, "Exhaust", Vector3.new(0.55, 0.55, 1.2), CFrame.new(0, 0, 1.75), rgb(255, 185, 64), ball).Material = Enum.Material.Neon
	for _, side in {-1, 1} do
		piece(rocket, "Fin", Vector3.new(0.8, 0.15, 0.65), CFrame.new(side * 0.55, 0, 0.66) * CFrame.Angles(0, side * 0.5, 0), cyan)
	end
	rocket.Parent = models
end
local kit = newModel("RepairKit")
if kit then
	piece(kit, "Case", Vector3.new(2.35, 1.45, 1.1), CFrame.identity, rgb(39, 170, 161))
	piece(kit, "Handle", Vector3.new(1.05, 0.22, 0.25), CFrame.new(0, 1.02, 0), navy)
	for _, side in {-1, 1} do
		piece(kit, "HandleMount", Vector3.new(0.2, 0.35, 0.25), CFrame.new(side * 0.43, 0.86, 0), navy)
		piece(kit, "HorizontalCross", Vector3.new(1.02, 0.28, 0.07), CFrame.new(0, 0, side * 0.56), cream)
		piece(kit, "VerticalCross", Vector3.new(0.28, 0.95, 0.08), CFrame.new(0, 0, side * 0.57), cream)
	end
	kit.Parent = models
end
local bomb = newModel("WaterBomb")
if bomb then
	piece(bomb, "Reservoir", Vector3.new(1.85, 2, 1.85), CFrame.identity, rgb(67, 128, 233), ball)
	piece(bomb, "Collar", Vector3.new(0.35, 0.63, 0.63), CFrame.new(0, 1.02, 0) * CFrame.Angles(0, 0, math.pi / 2), navy, tube)
	piece(bomb, "Fuse", Vector3.new(0.16, 0.55, 0.16), CFrame.new(0.08, 1.36, 0) * CFrame.Angles(0, 0, -0.35), cream)
	piece(bomb, "FuseTip", Vector3.one * 0.3, CFrame.new(0.16, 1.63, 0), rgb(255, 170, 65), ball).Material = Enum.Material.Neon
	bomb.Parent = models
end
local shield = newModel("WaterShield")
if shield then
	local film = piece(shield, "Film", Vector3.new(6.8, 4.2, 8.3), CFrame.identity, cyan, ball)
	film.Transparency = 0.72
	local sheen = piece(shield, "Glint", Vector3.new(1.2, 0.09, 0.45), CFrame.new(-1.15, 1.91, -0.7) * CFrame.Angles(0, -0.45, 0), cream, ball)
	sheen.Transparency = 0.22
	shield.Parent = models
end
if not models:FindFirstChild("SuperPaddle") then
	local paddleModel = shared.ShopAssets.GoldPaddle:Clone()
	paddleModel.Name = "SuperPaddle"
	for _, object in paddleModel:GetDescendants() do
		if object:IsA("BasePart") then
			object.Anchored, object.CanCollide, object.CanTouch, object.CanQuery, object.CastShadow = true, false, false, false, false
		end
	end
	paddleModel:ScaleTo(paddleModel:GetScale() * 0.47)
	paddleModel.Parent = models
end
return modified
