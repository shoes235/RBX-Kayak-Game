local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local player = Players.LocalPlayer
local config = require(game.ReplicatedStorage:WaitForChild("PaddlePanic"):WaitForChild("EnvironmentConfig"))
local tag = "PaddleOptionalScenery"
local scenery = {}
local authoredShadows = Lighting.GlobalShadows
local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
local authoredBloom = bloom and bloom.Enabled
local currentButton
local profile
local lastPosition

local function updatePart(part, state, cameraPosition)
	local distance = cameraPosition - part.Position
	local hidden = distance:Dot(distance) > profile.DecorationDistance ^ 2
	if state.hidden ~= hidden then
		state.hidden = hidden
		part.LocalTransparencyModifier = hidden and 1 or state.transparency
	end
end

local function track(part)
	scenery[part] = {transparency = part.LocalTransparencyModifier}
	local camera = workspace.CurrentCamera
	if profile and camera then updatePart(part, scenery[part], camera.CFrame.Position) end
end
CollectionService:GetInstanceAddedSignal(tag):Connect(track)
CollectionService:GetInstanceRemovedSignal(tag):Connect(function(part)
	local state = scenery[part]
	if state then part.LocalTransparencyModifier = state.transparency end
	scenery[part] = nil
end)
for _, part in CollectionService:GetTagged(tag) do track(part) end

local function refresh()
	profile = config.GraphicsProfiles[player:GetAttribute("GraphicsQuality") or "Medium"] or config.GraphicsProfiles.Medium
	Lighting.GlobalShadows = authoredShadows and profile.Shadows
	if bloom then bloom.Enabled = authoredBloom and profile.Bloom end
	lastPosition = nil
	if currentButton and currentButton.Parent then currentButton.Text = "그래픽 품질   ·   " .. profile.Label end
end
player:GetAttributeChangedSignal("GraphicsQuality"):Connect(refresh)
refresh()

task.spawn(function()
	while true do
		local camera = workspace.CurrentCamera
		if camera then
			local pos = camera.CFrame.Position
			if not lastPosition or (lastPosition-pos).Magnitude >= config.DecorationMoveThreshold then
				lastPosition = pos
				for part, state in scenery do updatePart(part, state, pos) end
			end
		end
		task.wait(config.DecorationUpdateInterval)
	end
end)

local gui = player:WaitForChild("PlayerGui")
local function bind(hud)
	if hud.Name ~= "SessionHUD" then return end
	local button = hud:WaitForChild("SettingsOverlay"):WaitForChild("Panel"):WaitForChild("GraphicsQuality")
	currentButton = button
	button.Text = "그래픽 품질   ·   " .. profile.Label
	button.Activated:Connect(function()
		player:SetAttribute("GraphicsQuality", profile.Next)
	end)
end
gui.ChildAdded:Connect(bind)
local hud = gui:FindFirstChild("SessionHUD")
if hud then bind(hud) end
