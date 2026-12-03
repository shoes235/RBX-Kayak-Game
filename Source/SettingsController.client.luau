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
