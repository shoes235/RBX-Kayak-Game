local Cash={Products={},ById={},ByProductId={},ReceiptWaitSeconds=30,ReceiptRetrySeconds=1}
local function add(item)
 item.Enabled=item.ProductId~=nil or item.PassId~=nil
 table.insert(Cash.Products,item)
 Cash.ById[item.Id]=item
 if item.ProductId then
  assert(item.Coins and not Cash.ByProductId[item.ProductId],"Invalid coin product mapping")
  Cash.ByProductId[item.ProductId]=item
 end
end
for i,amount in {500,1200,3000,8000} do
 add({Id="cash_coins_"..amount,Name=({"500 Coins","1,200 Coins","3,000 Coins","8,000 Coins"})[i],Coins=amount,
  Badge="Coin Packs",Icon=({"🪙","🪙 🪙","💰","💰 🪙 💰"})[i],Description=amount.." coins will be added to your balance. You can buy this pack again."})
end
for _,item in {
 {"kayak","Exclusive Kayak Skin","🛶","GoldBananaKayak"},
 {"paddle","Exclusive Paddle Skin","🏅","GoldPaddle"},
 {"emote","Victory Emote","👏",nil,"VE_001"},
 {"motion","Paddling Animation","🌊",nil,"PA_001"},
 {"aura","Aura Effect","✨","GoldAura"},
 {"trail","Wake Trail","🌊","BlueTrail"},
 {"starter","Starter Pack","🎁"},
 {"vip","VIP Game Pass","👑"},
} do
 add({Id="cash_"..item[1],Name=item[2],Icon=item[3],Asset=item[4],PreviewId=item[5],Badge="Premium",
  Description=item[2].." details and release date will be announced later."})
end
return Cash
