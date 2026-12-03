local storage = game:GetService("ReplicatedStorage")
local tags = game:GetService("CollectionService")
local template = storage:WaitForChild("RainbowBubblePickup")
local active = {}

local function attach(box)
	if active[box] or not box:IsDescendantOf(workspace) then return end
	local model = template:Clone()
	model:PivotTo(box.CFrame)
	local function updateVisibility()
		model.Parent = if box.Transparency < 1 then box else nil
	end
	box.LocalTransparencyModifier = 1
	active[box] = {model, box:GetPropertyChangedSignal("Transparency"):Connect(updateVisibility)}
	updateVisibility()
end

local function detach(box)
	local entry = active[box]
	if not entry then return end
	active[box] = nil
	entry[2]:Disconnect()
	entry[1]:Destroy()
	box.LocalTransparencyModifier = 0
end

workspace.DescendantAdded:Connect(function(instance)
	if tags:HasTag(instance, "RainbowItemBox") then attach(instance) end
end)
workspace.DescendantRemoving:Connect(function(instance)
	if active[instance] then detach(instance) end
end)
tags:GetInstanceAddedSignal("RainbowItemBox"):Connect(attach)
tags:GetInstanceRemovedSignal("RainbowItemBox"):Connect(detach)
for _, box in tags:GetTagged("RainbowItemBox") do attach(box) end
