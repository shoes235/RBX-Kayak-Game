-- Highlights follow the existing animated bubble shell. The server owns the pickup hitbox.
local model = game.ReplicatedStorage.RainbowBubblePickup
local shell = model.Bubble
local radius = shell.Size.X * 0.5
for _, glint in {
	{"BroadGlint", Vector3.new(-0.45, 0.65, -0.61), Vector3.new(0.40, 0.13, 0.04)},
	{"SmallGlint", Vector3.new(-0.17, 0.80, -0.55), Vector3.new(0.12, 0.08, 0.04)},
} do
	local part = model:FindFirstChild(glint[1]) or Instance.new("Part")
	part.Name = glint[1]
	part.Shape = Enum.PartType.Ball
	part.Size = glint[3] * radius
	local normal = glint[2].Unit
	part.CFrame = shell.CFrame * CFrame.lookAt(normal * radius, normal * (radius + 1)) * CFrame.Angles(0, 0, math.rad(-22))
	part.Color = Color3.fromRGB(236, 253, 255)
	part.Transparency = 0.15
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = model
end
return model.Name
