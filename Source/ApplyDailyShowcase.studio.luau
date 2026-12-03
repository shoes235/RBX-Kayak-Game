assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local shop=game.StarterGui.SessionHUD.ShopPopup
local function rect(o,x,y,w,h) o.Position=UDim2.fromOffset(x,y);o.Size=UDim2.fromOffset(w,h) end
local panel=shop:FindFirstChild("DailyProducts") or Instance.new("Frame")
panel.Name="DailyProducts";panel.BackgroundTransparency=1;panel.BorderSizePixel=0
rect(panel,88,140,724,424);panel.Visible=false;panel.Parent=shop
for index=1,8 do
 local card=panel:FindFirstChild("Slot"..index) or shop.Products.Template:Clone()
 card.Name="Slot"..index;card.LayoutOrder=index;card.Visible=false
 card:SetAttribute("SlotIndex",index)
 card.NameLabel.Text="상품명";card.Price.Text="가격";card.State.Text="";card.Rarity.Text=""
 if index==1 then
  rect(card,0,0,474,256)
  rect(card.Preview,24,12,426,156);rect(card.Thumbnail,24,12,426,156);rect(card.PreviewText,24,12,426,156)
  rect(card.NameLabel,18,176,438,24);rect(card.Rarity,18,202,438,16)
  rect(card.Price,18,216,438,24);rect(card.State,18,240,438,12)
  card.NameLabel.TextSize=20;card.Price.TextSize=24;card.State.TextSize=11
 elseif index<=3 then
  rect(card,494,(index-2)*138,230,118)
  rect(card.Preview,8,10,88,98);rect(card.Thumbnail,8,10,88,98);rect(card.PreviewText,8,10,88,98)
  rect(card.NameLabel,100,18,122,22);rect(card.Rarity,100,43,122,16)
  rect(card.Price,100,64,122,25);rect(card.State,100,93,122,15)
  card.NameLabel.TextSize=15;card.Price.TextSize=18;card.State.TextSize=10
 else
  rect(card,(index-4)*148,282,132,142)
  rect(card.Preview,10,8,112,60);rect(card.Thumbnail,10,8,112,60);rect(card.PreviewText,10,8,112,60)
  rect(card.NameLabel,6,72,120,20);rect(card.Rarity,6,94,120,14)
  rect(card.Price,6,106,120,21);rect(card.State,6,127,120,11)
  card.NameLabel.TextSize=14;card.Price.TextSize=17;card.State.TextSize=9;card.Rarity.TextSize=11
 end
 card.NameLabel.TextTruncate=Enum.TextTruncate.AtEnd
 card.Parent=panel
end
return "Eight authored daily cards; daily panel has no scrolling"
