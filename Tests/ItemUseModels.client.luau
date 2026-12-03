-- Run on the client of an isolated Studio playtest.
local RunService = game:GetService("RunService")
assert(RunService:IsStudio() and RunService:IsClient())
local camera = workspace.CurrentCamera
local boat = Instance.new("Model")
boat.Name = "ItemUseModelProbe"
local hull = Instance.new("Part")
hull.Name = "Hull"
hull.Size = Vector3.new(2, 1, 5)
hull.Anchored, hull.CanCollide, hull.CanTouch, hull.CanQuery = true, false, false, false
hull.CFrame = camera.CFrame * CFrame.new(0, 0, -10)
hull.Parent = boat
boat:SetAttribute("RaceStatus", "Racing")
boat.Parent = workspace.PaddlePanic.Kayaks
local ids = {"Rocket", "RepairKit", "WaterBomb", "WaterShield", "SuperPaddle"}
local ok, message = pcall(function()
	task.wait(0.1)
	for index, id in ids do
		boat:SetAttribute("ItemUsed", id)
		boat:SetAttribute("ItemUsedAt", index)
		local model = camera:WaitForChild(id, 0.6)
		assert(model and model:IsA("Model"), "Missing use model: " .. id)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				assert(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery, id)
			end
		end
	end
	task.wait(1.1)
	for _, id in ids do assert(not camera:FindFirstChild(id), "Unreleased use model: " .. id) end
end)
boat:Destroy()
assert(ok, message)
return #ids
