-- Edit-mode authoring pass. The race client already clones these three templates.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local effects = game.ReplicatedStorage.PaddlePanic.VisualAssets.Effects
local splash, wake, confetti = effects.Splash, effects.Wake, effects.Confetti
for _, effect in {splash, wake, confetti} do
	assert(effect:IsA("ParticleEmitter"), effect:GetFullName())
end

local key = NumberSequenceKeypoint.new
local rgb = Color3.fromRGB
-- Water drops stretch along their launch direction and fall back onto the water.
splash.Orientation = Enum.ParticleOrientation.VelocityParallel
splash.Squash = NumberSequence.new(-0.35)
splash.Speed = NumberRange.new(6, 12)
splash.SpreadAngle = Vector2.new(45, 45)
splash.Acceleration = Vector3.new(0, -29, 0)
splash.Drag = 1.4
splash.Lifetime = NumberRange.new(0.28, 0.53)
splash.Size = NumberSequence.new({key(0, 0.21), key(0.22, 0.56), key(1, 0.08)})
splash.Color = ColorSequence.new(rgb(245, 254, 255), rgb(120, 218, 244))
splash.Transparency = NumberSequence.new({key(0, 0.08), key(0.52, 0.15), key(1, 1)})

-- Leave two low, widening bands of foam in the hull's track.
wake.Speed = NumberRange.new(0.04, 0.25)
wake.Acceleration = Vector3.zero
wake.Lifetime = NumberRange.new(0.48, 0.78)
wake.Squash = NumberSequence.new(0.38)
wake.Size = NumberSequence.new({key(0, 0.48), key(0.32, 1.18), key(1, 1.8)})
wake.Color = ColorSequence.new(rgb(249, 255, 255), rgb(155, 222, 240))
wake.Transparency = NumberSequence.new({key(0, 0.39), key(0.32, 0.5), key(1, 1)})

-- Finish bursts fan upward, pause at the apex and tumble down.
confetti.Speed = NumberRange.new(12, 18)
confetti.SpreadAngle = Vector2.new(48, 48)
confetti.Acceleration = Vector3.new(0, -23, 0)
confetti.Drag = 0.9
confetti.Rotation = NumberRange.new(-180, 180)
confetti.RotSpeed = NumberRange.new(-180, 180)
confetti.Lifetime = NumberRange.new(0.82, 1.32)
confetti.Size = NumberSequence.new({key(0, 0.32), key(0.22, 0.56), key(1, 0.25)})
confetti.Transparency = NumberSequence.new({key(0, 0), key(0.68, 0), key(1, 1)})

-- The existing countdown text pop also scales this rail and its lenses.
local countdown = game.StarterGui.RacePresentation.Countdown
if not countdown:FindFirstChild("StartLights") then
	local rail = Instance.new("Frame")
	rail.Name = "StartLights"
	rail.AnchorPoint = Vector2.new(0.5, 0)
	rail.Position = UDim2.fromScale(0.5, 1)
	rail.Size = UDim2.fromOffset(78, 24)
	rail.BackgroundColor3 = rgb(30, 48, 73)
	rail.BorderSizePixel = 0
	rail.ZIndex = countdown.ZIndex + 1
	local shell = Instance.new("UICorner")
	shell.CornerRadius = UDim.new(0.5, 0)
	shell.Parent = rail
	for i, color in {rgb(255, 94, 96), rgb(255, 165, 63), rgb(255, 217, 72)} do
		local lens = Instance.new("Frame")
		lens.Name = "Lamp" .. i
		lens.Size = UDim2.fromOffset(16, 16)
		lens.Position = UDim2.fromOffset(7 + (i - 1) * 24, 4)
		lens.BackgroundColor3 = color
		lens.BackgroundTransparency = 0.78
		lens.BorderSizePixel = 0
		lens.ZIndex = rail.ZIndex + 1
		local rim = Instance.new("UICorner")
		rim.CornerRadius = UDim.new(0.5, 0)
		rim.Parent = lens
		lens.Parent = rail
	end
	rail.Visible = false
	rail.Parent = countdown
end
return "Styled race particles and countdown lights"
