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
assert(#starters==4 and #config.DefaultLoadout==0)
local prices={BOX_NORMAL=250,BOX_PREMIUM=750,BOX_LEGENDARY=2000}
for _,box in config.Draw.Boxes do
 local total=0
 for rarity,weight in box.RarityWeights do
  assert(counts[rarity] and counts[rarity]>0)
  total+=weight
 end
 assert(total==100 and box.Price==prices[box.BoxId])
end

assert(not Gear.enabled("Classic") and #Gear.pool("Classic",{"LifeRing"})==0)
assert(Gear.pick(1,1,{})==nil)
local loadout={"Whirlpool","LifeRing","SuperPaddle","RandomBox"}
local racePool=Gear.pool("ItemRace",loadout)
assert(#racePool==11)
local baseCount=#config.Legacy.Items
assert(baseCount==7)
for _,mode in {"ItemRace","NaturalDisaster","Chaos","Escape"} do
 local base=Gear.pool(mode,{})
 assert(#base==baseCount)
 for _,item in config.Legacy.Items do assert(table.find(base,item.Id)) end
end
assert(table.find(racePool,"Whirlpool") and table.find(racePool,"ITEM_007"))
assert(table.find(racePool,"SuperPaddle") and table.find(racePool,"ITEM_009"))
assert(#Gear.pool("ItemRace",{"ITEM_007","Whirlpool","Rocket","unknown"})==8)
local survival=Gear.pool("NaturalDisaster",loadout)
assert(#survival==8 and table.find(survival,"ITEM_015"))
for _,mode in {"Chaos","Escape"} do
 local legacy=Gear.pool(mode,loadout)
 assert(#legacy==9 and table.find(legacy,"ITEM_007") and table.find(legacy,"ITEM_009"))
end
for _=1,50 do assert(Gear.pick(1,2,racePool,"ITEM_016")~="ITEM_016") end

-- A purchased variant and its base namesake use different durations and handling.
local model=Instance.new("Model")
model.Parent=game.ServerStorage
model:SetAttribute("GameMode","ItemRace")
local boat={model=model,race={},startsAt=0,itemPool=racePool}
Gear.hold(boat,"SuperPaddle")
assert(model:GetAttribute("Item")=="SuperPaddle" and model:GetAttribute("ItemIsBase"))
assert(Gear.item(boat,10,{},nil) and boat.baseSuperUntil==14 and not boat.superUntil)
Gear.hold(boat,"ITEM_009")
assert(model:GetAttribute("Item")=="SuperPaddle" and not model:GetAttribute("ItemIsBase"))
assert(Gear.item(boat,11,{},nil) and boat.superUntil==16 and boat.baseSuperUntil==14)
Gear.clear(boat)
assert(not boat.baseSuperUntil and not boat.superUntil)
model:Destroy()

local front,back=0,0
local draws=3000
for _=1,draws do
 if Gear.pick(1,2,{"WaterShield","Rocket"})=="Rocket" then front+=1 end
 if Gear.pick(2,2,{"WaterShield","Rocket"})=="Rocket" then back+=1 end
end
assert(front<draws*.3 and back>draws*.7)
print("RaceItemRules: seven base items, four optional items, mode filters, rank weights and effect variants passed")
