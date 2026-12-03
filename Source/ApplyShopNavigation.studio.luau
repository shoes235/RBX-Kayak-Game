assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local shop=game.StarterGui.SessionHUD.ShopPopup
local function rect(o,x,y,w,h) o.Position=UDim2.fromOffset(x,y);o.Size=UDim2.fromOffset(w,h) end
local ink=Color3.fromRGB(15,20,30)
shop.Title.Text="상점";shop.Title.TextSize=30;shop.Title.TextScaled=false
shop.Title.TextXAlignment=Enum.TextXAlignment.Center;shop.Title.TextColor3=ink
shop.Title.BackgroundTransparency=1
rect(shop.Title,88,12,724,38)
for _,o in shop.Title:GetChildren() do if o:IsA("UIStroke") then o.Enabled=false end end
rect(shop.Categories,92,58,706,44)
shop.Categories.ScrollingEnabled=false;shop.Categories.ScrollBarThickness=0
shop.Categories:FindFirstChildOfClass("UIListLayout").Padding=UDim.new(0,16)
local inventory=shop.Categories:FindFirstChild("Inventory") or shop.InventoryButton
inventory.Name="Inventory";inventory.Parent=shop.Categories
for i,entry in {{"Daily","상점"},{"Inventory","인벤토리"},{"Cash","캐쉬"}} do
 local button=shop.Categories[entry[1]]
 button.Text=entry[2];button.LayoutOrder=i;button.Size=UDim2.fromOffset(224,34)
 button.TextSize=25;button.TextScaled=false;button.TextColor3=ink
 button.BackgroundColor3=shop.BackgroundColor3;button.Visible=true
 local shadow=button:FindFirstChild("StickerShadow");if shadow then shadow.Visible=false end
 local stroke=button:FindFirstChildOfClass("UIStroke");if stroke then stroke.Thickness=1.5 end
end
rect(shop.Close,816,44,50,50);shop.Close.Text="X";shop.Close.TextSize=25
shop.Close.BackgroundColor3=Color3.fromRGB(210,0,0);shop.Close.TextColor3=Color3.new(0,0,0)
if shop.Close:FindFirstChild("StickerShadow") then shop.Close.StickerShadow.Visible=false end
rect(shop.Products,88,140,760,424)
shop.Products.ScrollBarThickness=14;shop.Products.ScrollBarImageColor3=Color3.new(0,0,0)
local grid=shop.Products.CardGrid
grid.CellSize=UDim2.fromOffset(228,188);grid.CellPadding=UDim2.fromOffset(20,28)
local card=shop.Products.Template;card.Size=grid.CellSize
rect(card.Preview,22,10,184,90);rect(card.Thumbnail,22,10,184,90);rect(card.PreviewText,22,10,184,90)
rect(card.NameLabel,10,104,208,22);rect(card.Rarity,10,127,208,16)
rect(card.Price,10,144,208,26);rect(card.State,10,172,208,14)
card.State.TextSize=12;card.Price.TextSize=23
rect(shop.Notice,88,568,724,22);shop.Notice.TextSize=14
rect(shop.RotationTimer,88,598,724,30);shop.RotationTimer.TextSize=23;shop.RotationTimer.TextColor3=ink
rect(shop.VictoryRandom,88,596,210,32)
rect(shop.Empty,88,250,724,100)
return "Shop / inventory / cash navigation authored"
