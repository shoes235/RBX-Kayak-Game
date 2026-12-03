-- Execute on the client of an isolated Studio playtest after the lobby has loaded.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsClient())
local player = game.Players.LocalPlayer
local effects = game.SoundService.RaceEffects
local overlay = player.PlayerGui.SessionHUD.SettingsOverlay
assert(overlay.Panel.Race:IsA("GuiButton"))
local loaded = {}
game:GetService("ContentProvider"):PreloadAsync(effects:GetChildren(), function(id, state)
	loaded[id] = state.Name
end)
for _, sound in effects:GetChildren() do
	assert(sound.SoundGroup == effects and sound.IsLoaded, sound.Name)
end

local originalMute = player:GetAttribute("MuteRaceEffects")
local originalBoat = player:GetAttribute("Boat")
local probe = Instance.new("Model")
probe.Name = "RaceAudioProbe"
local hull = Instance.new("Part")
hull.Name, hull.Transparency, hull.Anchored = "Hull", 1, true
hull.CanCollide, hull.CanTouch, hull.CanQuery = false, false, false
hull.Parent = probe
probe:SetAttribute("RaceStatus", "Racing")
local plays = 0
local signal = effects.ItemPickup.Played:Connect(function() plays += 1 end)
local ok, message = pcall(function()
	player:SetAttribute("MuteRaceEffects", true)
	task.wait(0.1)
	assert(effects.Volume == 0, "Race mute was not applied")
	player:SetAttribute("MuteRaceEffects", false)
	task.wait(0.1)
	assert(effects.Volume == player:GetAttribute("RaceEffectsBaseVolume"), "Race volume was not restored")
	probe.Parent = workspace.PaddlePanic.Kayaks
	player:SetAttribute("Boat", probe.Name)
	task.wait(0.1)
	probe:SetAttribute("Item", "WaterShield")
	task.wait(0.1)
	probe:SetAttribute("Item", nil)
	task.wait(0.1)
	assert(plays == 1, "Expected exactly one pickup playback")
end)
signal:Disconnect()
player:SetAttribute("Boat", originalBoat)
player:SetAttribute("MuteRaceEffects", originalMute)
probe:Destroy()
assert(ok, message)
return loaded
