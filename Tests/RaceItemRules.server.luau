-- Run inside an isolated Studio test server after installing the project modules.
local config=require(game.ReplicatedStorage.PaddlePanic.ItemConfig)
local Gear=require(game.ServerScriptService.PaddleGear)
local counts={}
local drawable=0
local compatibility=0
assert(config.LoadoutLimit==4 and #config.DefaultLoadout==0)
for _,item in config.Items do
 assert(config.ById[item.Id]==item and config.ById[item.ItemId]==item)
 if item.IsGachaAvailable then
  drawable+=1
  assert(item.GachaWeight>0 and item.IsActive and config.ById[item.ModelId]==item)
  counts[item.Rarity]=(counts[item.Rarity] or 0)+1
 else
  compatibility+=1
  assert(item.IsActive)
 end
end
assert(drawable==42 and compatibility==7)
local prices={BOX_NORMAL=250,BOX_PREMIUM=750,BOX_LEGENDARY=2000}
for _,box in config.Draw.Boxes do
 local total=0
 for rarity,weight in box.RarityWeights do
  assert(counts[rarity] and counts[rarity]>0)
  total+=weight
 end
 assert(total==100 and box.Price==prices[box.BoxId])
end

assert(Gear.enabled("ItemRace") and not Gear.enabled("Unknown"))
assert(Gear.pick(1,1,{})==nil and #Gear.pool("Classic",{})==0)
local deck={"R01","ITEM_017","LifeRing","WaterGun","unknown"}
for _,mode in {"Classic","ItemRace","Chaos","Escape"} do
 local pool=Gear.pool(mode,deck)
 assert(#pool==3 and table.find(pool,"ITEM_017") and table.find(pool,"ITEM_015") and table.find(pool,"ITEM_038"))
 for _=1,30 do assert(table.find(pool,Gear.pick(1,2,pool))) end
end
local survival=Gear.pool("NaturalDisaster",deck)
assert(#survival==2 and not table.find(survival,"ITEM_038"))
assert(#Gear.pool("Classic",{"SuperPaddle","ITEM_009"})==1,"existing paid gear remains equipable")
assert(#Gear.pool("Unknown",deck)==0)
assert(Gear.pick(1,1,{"ITEM_016"},"ITEM_016")==nil)
print("RaceItemRules: 42 draw variants, legacy ownership, equipped-only pickups and mode filters passed")