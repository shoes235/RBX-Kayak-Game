-- Read-only. Run in Studio on the integrated place.
local cfg=require(game.ReplicatedStorage.PaddlePanic.ItemConfig)
local gear=require(game.ServerScriptService.PaddleGear)
local draws=0
for _,mode in {"ItemRace","NaturalDisaster","Chaos","Escape","Classic"} do
 assert(#gear.pool(mode,{})==0)
 for _,item in cfg.Items do
  local one=gear.pool(mode,{item.Id,item.ItemId})
  local expected=item.IsActive and item.AllowedModes[mode] and item.ItemId or nil
  assert(#one==(expected and 1 or 0))
  for rank=1,3 do
   assert(gear.pick(rank,3,one)==expected,mode.." "..item.Id)
   draws+=1
  end
 end
end
local left=gear.pool("Classic",{"TurboPaddle","Rocket"})
local right=gear.pool("Classic",{"LifeRing","Banana"})
for _=1,128 do
 assert(table.find(left,gear.pick(1,2,left)))
 assert(table.find(right,gear.pick(2,2,right)))
 assert(gear.pick(1,2,left,left[1])==left[2])
end
assert(#gear.pool("Unknown",{"Rocket"})==0)
return {singleItemDraws=draws,emptyDraws=5,pairedDraws=256}
