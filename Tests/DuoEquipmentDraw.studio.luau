-- Read-only. Run in Studio on the integrated place.
local shared=game.ReplicatedStorage.PaddlePanic
local cfg=require(shared.ItemConfig)
local gear=require(game.ServerScriptService.PaddleGear)
assert(#cfg.Items==16)
local draws=0
for _,mode in {"ItemRace","NaturalDisaster","Chaos","Escape","Classic"} do
 local legacy=cfg.LegacyModes[mode]
 local available={}
 for _,row in (if legacy then cfg.Legacy.Items else cfg.Items) do
  if legacy or row.AllowedModes[mode] then available[row.Id]=true end
 end
 for _,row in cfg.Items do
  local expected=if available[row.Id] and row.Id~="RandomBox" then row.Id else nil
  for rank=1,3 do
   assert(gear.pick(rank,3,mode,nil,{row.ItemId})==expected, mode.." "..row.Id)
   draws+=1
  end
 end
 assert(gear.pick(1,1,mode,nil,{})==nil)
end
for i=1,128 do
 local roll=gear.pick(1,2,"ItemRace",nil,{"RandomBox","Rocket"})
 assert(roll=="Rocket" or roll=="RandomBox")
 assert(gear.pick(1,2,"ItemRace","RandomBox",{"RandomBox","Rocket"})=="Rocket")
end
return {singleItemDraws=draws,emptyDraws=5,pairedDraws=256}
