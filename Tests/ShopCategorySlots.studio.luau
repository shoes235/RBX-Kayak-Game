assert(game:GetService("RunService"):IsStudio())
local folder=Instance.new("Folder")
for _,name in {"ShopRotationConfig","ShopRotationSelector"} do game.ServerScriptService[name]:Clone().Parent=folder end
local config=require(folder.ShopRotationConfig);local selector=require(folder.ShopRotationSelector)
local items={};local byId={}
for _,category in {"Kayak","Paddle","Victory","Emote","Aura","Trail","Title"} do
 for i=1,12 do
  local item={Id=category..i,Category=category,Rarity="Common",Active=true,IsDailyShopEligible=true,Default=false,Currency="Coins",PaymentType="Coins",Price=100,ShopWeight=1}
  table.insert(items,item);byId[item.Id]=item
 end
end
for seed=1,100 do
 local ids=selector.select(items,config,seed,{})
 local count={};assert(#ids==8)
 for _,id in ids do local c=byId[id].Category;count[c]=(count[c] or 0)+1 end
 assert(count.Kayak==1 and count.Paddle==2 and (count.Victory or 0)+(count.Emote or 0)+(count.Aura or 0)+(count.Trail or 0)==5 and not count.Title)
 local repeatIds=selector.select(items,config,seed,{})
 assert(table.concat(ids,",")==table.concat(repeatIds,","))
end
local scarce={byId.Kayak1,byId.Paddle1,byId.Victory1,byId.Title1}
local ids=selector.select(scarce,config,12,{"Kayak1","Paddle1","Victory1"})
assert(#ids==3 and not table.find(ids,"Title1"))
local lowerOnly={};for _,item in items do if item.Category=="Aura" or item.Category=="Trail" or item.Category=="Victory" then table.insert(lowerOnly,item) end end
assert(#selector.select(lowerOnly,config,12,{})==5,"lower pool must not take missing kayak/paddle slots")
folder:Destroy()
return {Seeds=100,StrictSlots=true,Shortage=true,PreviousFallback=true}
