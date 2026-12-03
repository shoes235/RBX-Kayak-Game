-- Apply to the authored daily cards and inventory template in Edit Mode.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local shop = game.StarterGui.SessionHUD.ShopPopup
local client = game.StarterPlayer.StarterPlayerScripts.PaddleShopClient
local anchor = "row.Rarity.BackgroundColor3=Color3.fromHex(style.Badge)"
local ranks = "local tierCount = ({Common=1, Uncommon=2, Rare=3, Epic=4, Legendary=5})[item and item.Rarity] or 0"
assert(client.Source:find(anchor, 1, true), "Expected authored card renderer")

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
local cards = {shop.Products.Template}
for _, card in shop.DailyProducts:GetChildren() do
	if card:IsA("GuiButton") and card:FindFirstChild("Thumbnail") then table.insert(cards, card) end
end
for _, card in cards do
	local name, price = card.NameLabel, card.Price
	local footer = child(card, "Frame", "CaptionPlate")
	local top = name.Position.Y.Offset - 1
	footer.Position = UDim2.fromOffset(2, top)
	footer.Size = UDim2.new(1, -4, 1, -top - 2)
	footer.BackgroundColor3 = Color3.fromHex("F4FAFD")
	footer.BorderSizePixel = 0
	footer.ZIndex = name.ZIndex
	child(footer, "UICorner", "Corner").CornerRadius = UDim.new(0, 8)
	for _, label in {name, price} do
		label.ZIndex = math.max(3, card.ZIndex + 1)
		label.TextScaled = true
		label.TextWrapped = false
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.BackgroundTransparency = 1
		label.Font = label == name and Enum.Font.GothamBold or Enum.Font.GothamMedium
		local bounds = label:FindFirstChildOfClass("UITextSizeConstraint") or child(label, "UITextSizeConstraint", "TypeBounds")
		bounds.MinTextSize = 10
		bounds.MaxTextSize = math.max(14, label.Size.Y.Offset - 2)
	end
	footer.ZIndex = name.ZIndex - 1
	card.Thumbnail.ScaleType = Enum.ScaleType.Fit
	card.Thumbnail.Position = UDim2.fromOffset(2, 1)
	card.Thumbnail.Size = UDim2.new(1, -4, 0, top - 2)
	local badge = card.Rarity
	local marks = child(badge, "Frame", "TierMarks")
	marks.Position = UDim2.new(0, 3, 1, 2)
	marks.Size = UDim2.fromOffset(37, 4)
	marks.BackgroundTransparency = 1
	marks.ZIndex = badge.ZIndex + 1
	badge.ClipsDescendants = false
	for i = 1, 5 do
		local mark = child(marks, "Frame", "Mark" .. i)
		mark.BorderSizePixel = 0
		mark.BackgroundColor3 = Color3.fromHex("243047")
		mark.Size = UDim2.fromOffset(5, 3)
		mark.Position = UDim2.fromOffset((i - 1) * 7, 0)
		mark.ZIndex = marks.ZIndex
		mark.Visible = false
	end
end
if not client.Source:find(ranks, 1, true) then
	local after = assert(select(2, client.Source:find(anchor, 1, true)))
	local update = "\n " .. ranks .. "\n for tier = 1, 5 do row.Rarity.TierMarks[\"Mark\" .. tier].Visible = tier <= tierCount end"
	client.Source = client.Source:sub(1, after) .. update .. client.Source:sub(after + 1)
end
return #cards
