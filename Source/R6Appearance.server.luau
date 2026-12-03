local Players = game:GetService("Players")

local function applyAppearance(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then return end
	local ok, description = pcall(function()
		return Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId)
	end)
	if not ok or not description then
		warn("R6Appearance: could not load avatar for " .. player.Name)
		return
	end
	local applied, err = pcall(function()
		humanoid:ApplyDescriptionAsync(description)
	end)
	description:Destroy()
	if not applied then warn("R6Appearance: apply failed for " .. player.Name .. ": " .. tostring(err)) end
end

local function register(player)
	player.CharacterAdded:Connect(function(character)
		task.defer(applyAppearance, player, character)
	end)
	if player.Character then task.defer(applyAppearance, player, player.Character) end
end

Players.PlayerAdded:Connect(register)
for _, player in Players:GetPlayers() do register(player) end
