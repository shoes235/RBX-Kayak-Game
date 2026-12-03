assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local shop=game.StarterGui.SessionHUD.ShopPopup
local categories=shop:WaitForChild("Categories")
local drawTab=categories:FindFirstChild("Draw") or categories.Daily:Clone()
drawTab.Name="Draw"
drawTab.Text="DRAW"
local tabs={categories.Daily,drawTab,categories.Inventory,categories.Cash}
categories.CanvasSize=UDim2.new()
categories.AutomaticCanvasSize=Enum.AutomaticSize.None
local gap=categories.UIListLayout.Padding
for index,button in tabs do
 button.LayoutOrder=index
 button.Size=UDim2.new((1-3*gap.Scale)/4,-math.ceil(3*gap.Offset/4),button.Size.Y.Scale,button.Size.Y.Offset)
end
categories.Daily.Text="SHOP"
drawTab.Parent=categories
local drawPanel=shop:FindFirstChild("DrawPanel") or Instance.new("Frame")
drawPanel.Name="DrawPanel"
drawPanel.BackgroundTransparency=1
drawPanel.ZIndex=shop.DailyProducts.ZIndex
drawPanel.Position=shop.DailyProducts.Position
drawPanel.Size=shop.DailyProducts.Size
drawPanel.Visible=false
drawPanel.Parent=shop
