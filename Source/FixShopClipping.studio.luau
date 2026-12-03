assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local shop=game.StarterGui.SessionHUD.ShopPopup
local theme=require(game.ReplicatedStorage.PaddlePanic.UITheme)
-- Keep strokes within the scrolling viewport; preserve the existing list layout.
for _,o in shop:GetDescendants() do
 if o:IsA("UIStroke") and o.Parent:FindFirstAncestorWhichIsA("ScrollingFrame") then
  o.BorderStrokePosition=Enum.BorderStrokePosition.Inner
 end
end
for _,list in {shop.Categories,shop.Products} do
 list.ScrollBarImageColor3=theme.Colors.Ink
 list.ScrollBarImageTransparency=0
 list.ScrollBarThickness=6
end
-- Six tabs plus five 6px gaps must fit in the existing 728px viewport.
shop.Categories.Template.Size=UDim2.fromOffset(114,32)
return "Shop clipping corrected"
