-- Use the same authored glyph for the held item and its pickup/use callout.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local pickupSound = game:GetService("SoundService"):WaitForChild("RaceEffects"):WaitForChild("ItemPickup")
local player = Players.LocalPlayer
local icons = player:WaitForChild("PlayerGui"):WaitForChild("PaddleHUD"):WaitForChild("ItemSlot"):WaitForChild("Icons")
local boats = workspace:WaitForChild("PaddlePanic"):WaitForChild("Kayaks")
local models = game.ReplicatedStorage:WaitForChild("PaddlePanic"):WaitForChild("VisualAssets"):WaitForChild("ItemModels")
local boundBoat
local connections = {}
local useSignals = {}

local function flashModel(boat, item)
	local template = item and models:FindFirstChild(item)
	local hull = boat:FindFirstChild("Hull")
	local camera = workspace.CurrentCamera
	if not template or not hull or not camera or (camera.CFrame.Position - hull.Position).Magnitude > 100 then return end
	local model = template:Clone()
	local offset = CFrame.new(0, 3.2, -1.3)
	if item == "Rocket" then
		offset = CFrame.new(0, 1.4, hull.Size.Z * 0.44)
	elseif item == "WaterShield" then
		offset = CFrame.new(0, 0.8, 0)
	elseif item == "SuperPaddle" then
		offset *= CFrame.Angles(0, 0, math.rad(28))
	end
	model:PivotTo(hull.CFrame * offset)
	model.Parent = camera
	local duration = 0.85
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			TweenService:Create(part, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, duration - 0.3),
				{Transparency = 1}):Play()
		end
	end
	local follow
	follow = RunService.RenderStepped:Connect(function()
		if not hull:IsDescendantOf(workspace) then model:Destroy(); return end
		model:PivotTo(hull.CFrame * offset)
	end)
	model.Destroying:Once(function() follow:Disconnect() end)
	Debris:AddItem(model, duration)
end

local function watchUse(boat)
	if useSignals[boat] or not boat:IsA("Model") then return end
	useSignals[boat] = boat:GetAttributeChangedSignal("ItemUsedAt"):Connect(function()
		if boat:GetAttribute("RaceStatus") == "Racing" then
			flashModel(boat, boat:GetAttribute("ItemUsed"))
		end
	end)
end
boats.ChildAdded:Connect(watchUse)
boats.ChildRemoved:Connect(function(boat)
	local signal = useSignals[boat]
	if signal then signal:Disconnect(); useSignals[boat] = nil end
end)
for _, boat in boats:GetChildren() do watchUse(boat) end

local function show(boat, id, used)
	local glyph = id and icons:FindFirstChild(id)
	local hull = boat:FindFirstChild("Hull")
	if not glyph or not hull or boat:GetAttribute("RaceStatus") ~= "Racing" then return end
	local marker = Instance.new("BillboardGui")
	marker.Name = used and "ItemUseCue" or "ItemPickupCue"
	marker.Adornee = hull
	marker.Size = UDim2.fromOffset(48, 52)
	marker.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	marker.MaxDistance = 90
	marker.LightInfluence = 0
	local card = Instance.new("CanvasGroup")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = used and Color3.fromRGB(255, 211, 91) or Color3.fromRGB(210, 245, 255)
	card.BorderSizePixel = 0
	card.Parent = marker
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = card
	local frame = glyph:Clone()
	frame.AnchorPoint, frame.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	frame.Visible, frame.Parent = true, card
	marker.Parent = hull
	TweenService:Create(marker, TweenInfo.new(0.68, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{StudsOffsetWorldSpace = Vector3.new(0, used and 7 or 6, 0)}):Play()
	TweenService:Create(card, TweenInfo.new(0.27, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.4),
		{GroupTransparency = 1}):Play()
	Debris:AddItem(marker, 0.75)
end

local function bind()
	local boat = boats:FindFirstChild(player:GetAttribute("Boat") or "")
	if boat == boundBoat then return end
	for _, connection in connections do connection:Disconnect() end
	table.clear(connections)
	boundBoat = boat
	if not boat then return end
	table.insert(connections, boat:GetAttributeChangedSignal("Item"):Connect(function()
		local item = boat:GetAttribute("Item")
		if item and boat:GetAttribute("RaceStatus") == "Racing" then pickupSound:Play() end
		show(boat, item, false)
	end))
	table.insert(connections, boat:GetAttributeChangedSignal("ItemUsedAt"):Connect(function()
		show(boat, boat:GetAttribute("ItemUsed"), true)
	end))
end
player:GetAttributeChangedSignal("Boat"):Connect(bind)
boats.ChildAdded:Connect(bind)
boats.ChildRemoved:Connect(bind)
bind()
