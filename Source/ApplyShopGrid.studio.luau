assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local shop=game.StarterGui.SessionHUD.ShopPopup
assert(not shop:FindFirstChild("Details"),"Shop grid already applied")
local function rect(o,x,y,w,h)
 o.Position=UDim2.fromOffset(x,y);o.Size=UDim2.fromOffset(w,h)
end
local function corner(o,r)
 local c=o:FindFirstChildOfClass("UICorner") or Instance.new("UICorner",o)
 c.CornerRadius=UDim.new(0,r)
end
shop.Size=UDim2.fromOffset(900,650)
shop.BackgroundColor3=Color3.fromRGB(68,114,196)
corner(shop,48)
rect(shop.Close,846,16,36,36)
rect(shop.Title,32,14,650,32)
shop.Title.TextColor3=Color3.new(1,1,1)
rect(shop.Categories,32,58,836,40)
rect(shop.RarityFilter,32,104,150,30)
rect(shop.ModeFilter,192,104,150,30)
rect(shop.VictoryRandom,668,104,200,30)
rect(shop.Products,32,150,836,446)
local products=shop.Products
products.ScrollingDirection=Enum.ScrollingDirection.Y
products.AutomaticCanvasSize=Enum.AutomaticSize.Y
products.CanvasSize=UDim2.new()
products.ScrollBarThickness=10
products.ScrollBarImageColor3=Color3.fromRGB(28,38,58)
products.ScrollBarImageTransparency=0
products.VerticalScrollBarInset=Enum.ScrollBarInset.Always
products.ClipsDescendants=true
for _,o in products:GetChildren() do if o:IsA("UIListLayout") then o:Destroy() end end
local grid=Instance.new("UIGridLayout")
grid.Name="CardGrid";grid.CellSize=UDim2.fromOffset(258,208)
grid.CellPadding=UDim2.fromOffset(16,20)
grid.FillDirection=Enum.FillDirection.Horizontal;grid.FillDirectionMaxCells=3
grid.SortOrder=Enum.SortOrder.LayoutOrder
grid.Parent=products
local padding=Instance.new("UIPadding")
padding.PaddingTop=UDim.new(0,4);padding.PaddingBottom=UDim.new(0,8)
padding.PaddingLeft=UDim.new(0,4);padding.Parent=products
local card=products.Template
card.Size=grid.CellSize
card.BackgroundColor3=Color3.fromRGB(239,239,239)
corner(card,28)
if card:FindFirstChild("StickerShadow") then card.StickerShadow.Visible=false end
rect(card.Preview,24,16,210,112)
rect(card.Thumbnail,24,16,210,112)
card.Thumbnail.ScaleType=Enum.ScaleType.Fit
rect(card.NameLabel,12,132,234,24)
rect(card.Price,12,158,234,28)
rect(card.State,12,186,234,18)
for _,name in {"NameLabel","Price","State"} do
 local label=card[name]
 label.TextXAlignment=Enum.TextXAlignment.Center
 label.TextColor3=Color3.fromRGB(28,38,58)
 label.TextScaled=false
 label.TextSize=name=="Price" and 23 or name=="State" and 13 or 17
end
rect(shop.Notice,32,608,836,28)
shop.Notice.TextColor3=Color3.new(1,1,1)
local details=Instance.new("Frame")
details.Name="Details";details.Size=UDim2.fromScale(1,1)
details.BackgroundColor3=Color3.fromRGB(239,239,239)
details.ZIndex=7;details.Active=true;details.Visible=false;corner(details,48)
details.Parent=shop
for _,name in {"ProductName","Rarity","Preview","Description","Price","Action","BuyEquip"} do
 shop[name].Parent=details
end
rect(details.ProductName,40,24,740,36)
rect(details.Rarity,40,66,740,24)
rect(details.Preview,80,100,740,300)
rect(details.Description,40,410,820,62)
details.Description.TextWrapped=true
rect(details.Price,40,482,820,32)
rect(details.Action,40,540,390,48)
rect(details.BuyEquip,450,540,410,48)
local back=shop.Close:Clone();back.Name="Close";back.Text="뒤로"
rect(back,784,22,80,36);back.Parent=details
shop.Confirmation.ZIndex=8
rect(shop.Confirmation.Message,40,200,820,90)
rect(shop.Confirmation.Accept,210,335,230,48)
rect(shop.Confirmation.Cancel,460,335,230,48)
return "Three-column shop grid authored"
