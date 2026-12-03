assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local shop=game.StarterGui.SessionHUD.ShopPopup
local function rect(o,x,y,w,h) o.Position=UDim2.fromOffset(x,y);o.Size=UDim2.fromOffset(w,h) end
shop.Title.Text="일일 상점"
shop.Title.TextScaled=false;shop.Title.TextSize=26
shop.RarityFilter.Visible=false;shop.ModeFilter.Visible=false
shop.Categories.Template.Visible=false
for _,entry in {{"Daily","일일 상점"},{"Cash","캐쉬 상점"}} do
 local button=shop.Categories:FindFirstChild(entry[1]) or shop.Categories.Template:Clone()
 button.Name=entry[1];button.Text=entry[2];button.Size=UDim2.fromOffset(180,32)
 button.LayoutOrder=entry[1]=="Daily" and 1 or 2;button.Visible=true;button.Parent=shop.Categories
end
local timer=shop:FindFirstChild("RotationTimer") or shop.Notice:Clone()
timer.Name="RotationTimer";timer.Text="상품 갱신 중...";timer.TextSize=19
rect(timer,32,104,590,30);timer.Visible=true;timer.Parent=shop
local inventory=shop:FindFirstChild("InventoryButton") or shop.Categories.Template:Clone()
inventory.Name="InventoryButton";inventory.Text="보유 상품"
rect(inventory,668,104,200,30);inventory.Visible=true;inventory.Parent=shop
rect(shop.VictoryRandom,450,104,200,30);shop.VictoryRandom.Visible=false
local card=shop.Products.Template
local previewText=card:FindFirstChild("PreviewText") or card.NameLabel:Clone()
previewText.Name="PreviewText";previewText.Text="";previewText.TextSize=21;previewText.TextWrapped=true
rect(previewText,24,12,210,96);previewText.Visible=false;previewText.Parent=card
rect(card.Preview,24,12,210,96);rect(card.Thumbnail,24,12,210,96)
rect(card.NameLabel,12,112,234,23)
local rarity=card:FindFirstChild("Rarity") or card.State:Clone()
rarity.Name="Rarity";rarity.Text="Common";rarity.TextSize=13
rect(rarity,12,136,234,18);rarity.Parent=card
rect(card.Price,12,156,234,28);rect(card.State,12,186,234,18)
rect(shop.Empty,60,250,780,110);shop.Empty.TextColor3=Color3.new(1,1,1)
shop.Empty.TextXAlignment=Enum.TextXAlignment.Center;shop.Empty.TextWrapped=true
shop.Empty.Text="오늘의 상품을 불러오는 중입니다.";shop.Empty.Visible=true
return "Daily / cash tabs and timer authored"
