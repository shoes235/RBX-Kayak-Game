-- Run on an isolated place after installing the race inventory and map additions.
local gear=require(game.ServerScriptService.PaddleGear)
local config=require(game.ReplicatedStorage.PaddlePanic.ItemConfig)
local equipped={"WaterShield","BoatMagnet","TurboPaddle","LifeRing"}
local pool=gear.pool("Classic",equipped)
assert(#gear.pool("Classic",{})==0 and #pool==#equipped)
for _,id in equipped do
 local item=config.ById[id]
 assert(table.find(pool,item.ItemId))
 for _,weight in item.RankWeight do assert(weight>0) end
end
for _,count in {1,2,8} do
 for rank=1,count do
  assert(gear.pick(rank,count,{})==nil)
  assert(gear.pick(rank,count,{pool[1]})==pool[1])
  assert(table.find(pool,gear.pick(rank,count,pool)))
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
