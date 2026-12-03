-- Run inside an isolated Studio test server after installing the project modules.
local config=require(game.ReplicatedStorage.PaddlePanic.ItemConfig)
local Gear=require(game.ServerScriptService.PaddleGear)
local counts,starters={},{}
assert(#config.Items==16 and config.LoadoutLimit==4)
for index,item in config.Items do
 assert(item.ItemId==string.format("ITEM_%03d",index))
 assert(config.ById[item.Id]==item and config.ById[item.ItemId]==item)
 if item.IsStarterItem then
  assert(not item.IsGachaAvailable)
  table.insert(starters,item.Id)
 else
  assert(item.IsGachaAvailable and item.GachaWeight>0)
  counts[item.Rarity]=(counts[item.Rarity] or 0)+1
 end
end
assert(#starters==4 and #config.DefaultLoadout==4)
local total=0
for rarity,weight in config.Draw.RarityWeights do
 assert(counts[rarity] and counts[rarity]>0)
 total+=weight
end
assert(total==100 and config.Draw.Prices[1]==500 and config.Draw.Prices[10]==4500)

assert(not Gear.enabled("Classic"))
assert(Gear.pick(1,2,"Classic",nil,starters)==nil)
assert(Gear.pick(2,2,"ItemRace",nil,{})==nil)
assert(Gear.pick(1,1,"ItemRace",nil,{"RandomBox"})==nil)
assert(Gear.pick(1,1,"ItemRace","RandomBox",{"RandomBox","ITEM_001"})=="Rocket")
assert(Gear.pick(2,3,"NaturalDisaster",nil,{"Banana","Magnet","LifeRing"})=="LifeRing")
assert(Gear.pick(2,3,"Chaos",nil,{"Ice","SuperPaddle"})=="SuperPaddle")
assert(Gear.pick(1,1,"Escape",nil,{"Octopus"})==nil)

local front,back=0,0
local draws=3000
for _=1,draws do
 if Gear.pick(1,2,"ItemRace",nil,{"Banana","Rocket"})=="Rocket" then front+=1 end
 if Gear.pick(2,2,"ItemRace",nil,{"Banana","Rocket"})=="Rocket" then back+=1 end
end
assert(front<draws*.3 and back>draws*.7)
print("RaceItemRules: catalog, loadouts, rank weighting and mode eligibility passed")
