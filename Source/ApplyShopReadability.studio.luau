assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local shop=game.StarterGui.SessionHUD.ShopPopup
shop:SetAttribute("PreviewRotationSpeed",30)
local function text(o,size) o.TextScaled=false;o.TextSize=size end
local function rect(o,x,y,w,h) o.Position=UDim2.fromOffset(x,y);o.Size=UDim2.fromOffset(w,h) end
text(shop.Title,34)
for _,n in {"Daily","Inventory","Cash"} do text(shop.Categories[n],28) end
text(shop.InventoryTools.Search,25);text(shop.InventoryTools.Filter,21)
text(shop.RotationTimer,26);text(shop.Notice,18);text(shop.Empty,24)
for index=1,8 do
 local c=shop.DailyProducts["Slot"..index]
 if index==1 then
  text(c.NameLabel,26);text(c.Rarity,18);text(c.Price,28);text(c.State,15)
  rect(c.NameLabel,18,168,438,30);rect(c.Rarity,18,198,438,20)
  rect(c.Price,18,216,438,28);rect(c.State,18,239,438,17)
 elseif index<=3 then
  text(c.NameLabel,20);text(c.Rarity,16);text(c.Price,22);text(c.State,14)
  rect(c.NameLabel,100,12,122,28);rect(c.Rarity,100,40,122,20)
  rect(c.Price,100,62,122,28);rect(c.State,96,92,130,20)
 else
  for _,n in {"Preview","Thumbnail","PreviewText"} do rect(c[n],10,6,112,46) end
  text(c.NameLabel,18);text(c.Rarity,15);text(c.Price,22);text(c.State,12)
  rect(c.NameLabel,6,54,120,24);rect(c.Rarity,6,78,120,20)
  rect(c.Price,6,98,120,26);rect(c.State,4,124,124,16)
 end
end
local c=shop.Products.Template
for _,n in {"Preview","Thumbnail","PreviewText"} do rect(c[n],10,8,130,63) end
text(c.NameLabel,20);text(c.Rarity,16);text(c.State,15)
rect(c.NameLabel,6,75,138,25);rect(c.Rarity,6,102,138,20);rect(c.State,4,128,142,22)
local d=shop.Details
for _,entry in {{"ProductName",28},{"Rarity",21},{"Description",21},{"Price",28},{"Action",25},{"BuyEquip",25},{"Close",22}} do text(d[entry[1]],entry[2]) end
text(shop.Confirmation.Message,24);text(shop.Confirmation.Accept,24);text(shop.Confirmation.Cancel,24)
return "Larger shop text and configurable non-emote preview rotation"
