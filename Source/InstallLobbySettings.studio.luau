-- Run in Edit Mode. The settings panel is stored in StarterGui.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local gui = game.StarterGui.SessionHUD
local lobby = gui.Lobby
local function child(parent, class, name)
	local value = parent:FindFirstChild(name)
	if value then
		assert(value:IsA(class), value:GetFullName())
		return value
	end
	value = Instance.new(class)
	value.Name = name
	value.Parent = parent
	return value
end

-- These sound instances are local playback channels, independent of UI clicks and falls.
local soundService = game:GetService("SoundService")
local raceAudio = child(soundService, "SoundGroup", "RaceEffects")
for _, cue in {
	{"ItemPickup", soundService.ButtonClickSound.SoundId, 0.28, 1.36},
	{"PaddleStroke", "rbxasset://sounds/impact_water.mp3", 0.13, 1.32},
	{"HullImpact", "rbxasset://sounds/action_jump_land.mp3", 0.21, 0.8},
} do
	local sound = child(raceAudio, "Sound", cue[1])
	sound.SoundId, sound.Volume, sound.PlaybackSpeed = cue[2], cue[3], cue[4]
	sound.SoundGroup = raceAudio
end

local ink = Color3.fromHex("243047")
local sky = Color3.fromHex("43C6E8")
local white = Color3.new(1, 1, 1)
local function surface(object, color, radius)
	object.BackgroundColor3 = color
	object.BorderSizePixel = 0
	child(object, "UICorner", "Corner").CornerRadius = UDim.new(0, radius)
	local line = child(object, "UIStroke", "Outline")
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.Color = white
	line.Thickness = 2
end
local function label(parent, class, name, caption, size)
	local object = child(parent, class, name)
	object.Text = caption
	object.TextColor3 = ink
	object.Font = Enum.Font.GothamBold
	object.TextSize = size
	object.ZIndex = parent.ZIndex + 1
	return object
end

local gear = child(lobby, "TextButton", "SettingsButton")
local first = lobby.ShopButton
gear.AnchorPoint = first.AnchorPoint
gear.Position = first.Position + UDim2.fromOffset(first.Size.X.Offset + 12, 0)
gear.Size = UDim2.fromOffset(44, 44)
gear.ZIndex = first.ZIndex
surface(gear, sky, 12)
gear.Text = ""
local icon = child(gear, "ImageLabel", "LobbyIcon")
icon.Size = UDim2.fromScale(1, 1)
icon.ZIndex = gear.ZIndex + 1
icon.BackgroundTransparency = 1
icon.Image = "rbxassetid://91564163652290"
icon.ImageRectOffset = Vector2.new(0, 128)
icon.ImageRectSize = Vector2.new(128, 128)

local overlay = child(gui, "TextButton", "SettingsOverlay")
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundColor3 = ink
overlay.BackgroundTransparency = .44
overlay.AutoButtonColor = false
overlay.Text = ""
overlay.ZIndex = 100
overlay.Visible = false
local panel = child(overlay, "Frame", "Panel")
panel.Active = true
panel.AnchorPoint = Vector2.new(.5, .5)
panel.Position = UDim2.fromScale(.5, .5)
panel.Size = UDim2.new(.9, 0, 0, 254)
panel.ZIndex = 101
surface(panel, sky, 18)
child(panel, "UISizeConstraint", "Bounds").MaxSize = Vector2.new(400, 254)
local dots = child(panel, "ImageLabel", "Dots")
dots.Image = "rbxassetid://134203995155583"
dots.BackgroundTransparency = 1
dots.Size = UDim2.fromScale(1, 1)
dots.ZIndex = panel.ZIndex
local heading = label(panel, "TextLabel", "Heading", "사운드 설정", 24)
heading.BackgroundTransparency = 1
heading.TextXAlignment = Enum.TextXAlignment.Left
heading.Position = UDim2.fromOffset(16, 8)
heading.Size = UDim2.new(1, -80, 0, 44)
local close = label(panel, "TextButton", "Close", "×", 28)
close.Position = UDim2.new(1, -56, 0, 8)
close.Size = UDim2.fromOffset(44, 44)
surface(close, Color3.fromHex("FFD447"), 12)
for i, data in {{"Click", "버튼 효과음"}, {"Fall", "낙하 효과음"}, {"Race", "획득 · 패들 · 충돌 효과음"}} do
	local toggle = label(panel, "TextButton", data[1], data[2], 18)
	toggle.Position = UDim2.fromOffset(16, 60 + (i - 1) * 60)
	toggle.Size = UDim2.new(1, -32, 0, 48)
	surface(toggle, white, 12)
	toggle:SetAttribute("Caption", data[2])
end

local controller = child(overlay, "LocalScript", "SettingsController")
controller.Source = [=[
local player = game:GetService("Players").LocalPlayer
local sounds = game:GetService("SoundService")
local overlay = script.Parent
local panel = overlay.Panel
local lobby = overlay.Parent.Lobby
local function close()
	overlay.Visible = false
end
lobby.SettingsButton.Activated:Connect(function() overlay.Visible = not overlay.Visible end)
panel.Close.Activated:Connect(close)
overlay.Activated:Connect(close)
lobby:GetPropertyChangedSignal("Visible"):Connect(function()
	if not lobby.Visible then close() end
end)
for _, pair in {{"Click", "ButtonClickSound"}, {"Fall", "FallSound"}, {"Race", "RaceEffects"}} do
	local button = panel[pair[1]]
	local sound = sounds:WaitForChild(pair[2])
	local key = "Mute" .. pair[2]
	local volumeKey = pair[2] .. "BaseVolume"
	if player:GetAttribute(volumeKey) == nil then player:SetAttribute(volumeKey, sound.Volume) end
	local function refresh()
		local muted = player:GetAttribute(key) == true
		sound.Volume = muted and 0 or player:GetAttribute(volumeKey)
		button.Text = button:GetAttribute("Caption") .. (muted and "   ·   꺼짐" or "   ·   켜짐")
	end
	button.Activated:Connect(function() player:SetAttribute(key, not player:GetAttribute(key)) end)
	player:GetAttributeChangedSignal(key):Connect(refresh)
	refresh()
end
]=]
return "SettingsButton and three session-local audio preferences installed"
