-- Run on an isolated place after installing the race inventory and map additions.
local gear=require(game.ServerScriptService.PaddleGear)
local config=require(game.ReplicatedStorage.PaddlePanic.ItemConfig)
local base=gear.pool("Classic",{})
assert(#base==7)
for _,item in config.Legacy.Items do
 assert(table.find(base,item.Id))
 for _,w in item.Weights do assert(w>0 and w%1==0) end
end
for _,count in {1,2,8} do
 for rank=1,count do
  assert(gear.pick(rank,count,{})==nil)
  assert(gear.pick(rank,count,{"Rocket"})=="Rocket")
  assert(table.find(base,gear.pick(rank,count,base)))
 end
end
local counts={}
for _,map in game.ServerStorage.Maps:GetChildren() do
 if not map:IsA("Model") then continue end
 local moving=map:FindFirstChild("MovingObstacles")
 local gimmicks=map:FindFirstChild("Gimmicks")
 local n=moving and #moving:GetChildren() or 0
 for _,g in gimmicks and gimmicks:GetChildren() or {} do
  assert(g:IsA("BasePart") or g:IsA("Model") and g.PrimaryPart, g:GetFullName())
  assert(type(g:GetAttribute("Kind"))=="string",g:GetFullName())
  n+=1
 end
 assert(n>0,map.Name.." has no moving obstacle or gimmick")
 counts[map.Name]=n
end
return counts
