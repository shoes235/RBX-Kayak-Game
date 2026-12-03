-- Run on an isolated place after installing the seven-item deck and map additions.
local shared=game.ReplicatedStorage.PaddlePanic
local gear=require(game.ServerScriptService.PaddleGear)
local deck=require(shared.RaceDeck)
local items=require(shared.ItemConfig).Items
assert(#items==7)
local defaults=deck.read({})
local only={Rocket=true}
for _,item in items do
 assert(defaults[item.Id])
 for _,w in item.Weights do assert(w>0 and w%1==0) end
end
for _,count in {1,2,8} do
 for rank=1,count do
  assert(gear.pick(rank,count,{})==nil)
  for _=1,32 do assert(gear.pick(rank,count,only)=="Rocket") end
 end
end
local profile={RaceOwned={Rocket=true,OtherExpansionItem=true},RaceLoadout={"OtherExpansionItem","Rocket"}}
assert(deck.read(profile).Rocket)
assert(not deck.set(profile,"Whirlpool",true))
assert(deck.set(profile,"Rocket",false))
local empty=deck.read(profile)
assert(next(empty)==nil)
assert(profile.RaceOwned.OtherExpansionItem and #profile.RaceLoadout==2)
assert(deck.set(profile,"Rocket",true))
assert(deck.read(profile).Rocket)
local all={}
for _,item in items do assert(deck.set(all,item.Id,false)) end
assert(#all.LegacyRaceLoadout==0)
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
