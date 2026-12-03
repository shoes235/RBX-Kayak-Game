assert(game:GetService("RunService"):IsStudio())
local folder=Instance.new("Folder")
for _,name in {"ShopRotationConfig","ShopRotationSelector"} do game.ServerScriptService[name]:Clone().Parent=folder end
local config=require(folder.ShopRotationConfig);local selector=require(folder.ShopRotationSelector)
local items={};local byId={}
for _,category in {"Kayak","Paddle","Victory","Title"} do
 for i=1,12 do
  local item={Id=category..i,Category=category,Rarity="Common",Active=true,IsDailyShopEligible=true,Default=false,Currency="Coins",PaymentType="Coins",Price=100,ShopWeight=1}
  table.insert(items,item);byId[item.Id]=item
 end
end
for seed=1,100 do
 local ids=selector.select(items,config,seed,{})
 local count={};assert(#ids==8)
 for _,id in ids do local c=byId[id].Category;count[c]=(count[c] or 0)+1 end
 assert(count.Kayak==1 and count.Paddle==2 and count.Victory==5 and not count.Title)
end
local scarce={byId.Kayak1,byId.Paddle1,byId.Victory1,byId.Title1}
local ids=selector.select(scarce,config,12,{"Kayak1","Paddle1","Victory1"})
assert(#ids==3 and not table.find(ids,"Title1"))
folder:Destroy()
return {Seeds=100,StrictSlots=true,Shortage=true,PreviousFallback=true}
