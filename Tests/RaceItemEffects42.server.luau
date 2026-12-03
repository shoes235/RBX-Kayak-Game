-- Run on an isolated Studio server with the catalog and its model folder installed.
local shared=game.ReplicatedStorage.PaddlePanic
local items=require(shared.ItemConfig)
local Gear=require(game.ServerScriptService.PaddleGear)
local Modes=require(game.ServerScriptService.PaddleModes)
local Physics=require(game.ServerScriptService.PaddlePhysics)
local Effects=require(game.ServerScriptService.RaceItemEffects)
local fixture=Instance.new("Folder");fixture.Name="Race42EffectTest";fixture.Parent=workspace
local origin=Vector3.new(0,3500,0)
local time=workspace:GetServerTimeNow()
local function child(class,name,parent)
 local instance=Instance.new(class);instance.Name=name;instance.Parent=parent;return instance
end
local function part(name,position,size,parent)
 local p=child("Part",name,parent)
 p.Anchored=true;p.Size=size;p.CFrame=CFrame.new(position)
 return p
end

local function run()
 local map=child("Model","TestCourse",fixture)
 for _,name in {"Currents","MovingObstacles","WaterLevels","Scenery","Checkpoints","RaceBounds","ItemBoxes"} do child("Folder",name,map) end
 map:SetAttribute("BoundsX",500);map:SetAttribute("BoundsMinZ",-500);map:SetAttribute("BoundsMaxZ",500)
 local pool=part("Pool",origin,Vector3.new(100,1,100),map.WaterLevels);pool.CanCollide=false;pool.CanQuery=false;pool:SetAttribute("SurfaceHeight",origin.Y)
 local obstacle=part("FloatingLog",origin+Vector3.new(0,0,-38),Vector3.new(6,7,2),map.MovingObstacles)
 local boundary=part("Boundary",origin+Vector3.new(12,0,-10),Vector3.new(2,8,40),map.RaceBounds)
 local gate=part("NextGate",origin+Vector3.new(0,0,-24),Vector3.new(55,20,1),map.Checkpoints);gate.CanCollide=false;gate.CanQuery=false
 local physics=Physics.new(fixture);physics:setMap(map)
 local function boat(name,pos)
  local model=child("Model",name,fixture)
  model:SetAttribute("GameMode","ItemRace")
  local hull=part("Hull",pos,Vector3.new(3,2,5),model);hull.Anchored=false
  model.PrimaryPart=hull
  return {model=model,hull=hull,physics=physics,members={},race={index=0,route={gate}},startsAt=0,roundId=3}
 end
 local owner=boat("Owner",origin)
 local target=boat("Target",origin-Vector3.zAxis*13)
 local field={[owner]=true,[target]=true}
 local modes=Modes.new(shared,require(shared.ModeConfig))
 local function reset()
  Gear.clear(owner);Gear.clear(target)
  for _,b in {owner,target} do
   b.model:PivotTo(CFrame.new(b==owner and origin or origin-Vector3.zAxis*13))
   b.hull.AssemblyLinearVelocity=Vector3.zero;b.hull.AssemblyAngularVelocity=Vector3.zero
  end
 end
 local function use(id)
  Gear.hold(owner,id)
  assert(Gear.item(owner,time,field,map.ItemBoxes,12345),"failed use: "..id)
 end
 local checks={}
 for n=1,42 do
  reset()
  local key=string.format("R%02d",n)
  local item=assert(items.ById[key],key)
  use(key)
  assert(owner.model:GetAttribute("Item")==nil and owner.model:GetAttribute("ItemUsed")==item.Id,key.." consumption")
  assert(owner.model:GetAttribute("ItemUserId")==12345 and owner.model:GetAttribute("ItemUsedAt")==time,key.." use event")
  assert(not Gear.item(owner,time,field,map.ItemBoxes,12345),key.." double use")
  if item.TargetType=="Projectile" then
   assert(owner.raceShots and not target.model:GetAttribute("ItemHitAt"),key.." cannot hit before flight")
   for step=1,20 do Gear.update(field,time+step*.05,.05) end
   assert(target.model:GetAttribute("ItemHitAt"),key.." forward hit")
  elseif item.TargetType=="Zone" then
   assert(#owner.raceZones==1 and owner.raceZones[1].model.Parent==map.ItemBoxes,key.." model")
   target.model:PivotTo(CFrame.new(owner.raceZones[1].position))
   Gear.update(field,time+(item.EffectType=="DuckBomb" and .7 or .05),.05)
   assert(target.model:GetAttribute("ItemHitAt"),key.." zone contact")
  elseif item.TargetType=="Opponent" or item.TargetType=="Cone" then
   assert(target.model:GetAttribute("ItemHitAt"),key.." target")
  end
  if item.EffectType=="TurboPaddle" or item.EffectType=="EnergyDrink" or item.EffectType=="TwinEngine" then
   local _,thrust,_,_,turn=modes:tuning(owner,time+.01)
   assert(thrust==item.EffectPower and turn==(item.EffectParameters.TurnMultiplier or 1),key.." tuning")
   local _,ended=modes:tuning(owner,time+item.Duration+.01);assert(ended==1)
  elseif item.EffectType=="HyperMotor" then
   local _,first=modes:tuning(owner,time+.01);local _,second=modes:tuning(owner,time+2.01);local _,third=modes:tuning(owner,time+4.01)
   assert(first>1 and first<second and second<third)
  elseif item.EffectType=="WaterShield" then
   assert(not Effects.hit(owner,time,target) and owner.shieldCharges==0 and Effects.hit(owner,time+items.HitProtection+.01,target))
  elseif item.EffectType=="LifeRing" or item.EffectType=="PhoenixTube" then
   assert(owner.tubeCharges==1)
   physics:capsize(owner)
   assert(owner.tubeCharges==0 and not owner.capsized and (item.EffectType~="PhoenixTube" or owner.driveItem))
  elseif item.EffectType=="Ballast" or item.EffectType=="BubbleShield" then
   assert(Effects.resistance(owner,time+.01)==1-item.EffectParameters.Resistance and Effects.resistance(owner,time+item.Duration)==1)
  elseif item.EffectType=="AutoBalance" then assert(owner.balanceItem.expires==time+5)
  elseif item.EffectType=="GhostKayak" then
   local constraints=owner.ghostItem.folder:GetChildren()
   assert(#constraints>0)
   for _,constraint in constraints do assert(constraint.Part1==obstacle and constraint.Part1~=boundary and constraint.Part1~=gate) end
   physics:endGhost(owner,false);assert(not owner.ghostItem and boundary.CanCollide)
  elseif item.EffectType=="Grapple" then
   assert(owner.towItem.distance>0 and owner.towItem.distance<24 and owner.race.index==0)
  elseif item.EffectType=="WaveRide" then assert(owner.towItem.distance>0 and owner.race.index==0)
  elseif item.EffectType=="RubberKayak" then assert(owner.bounceItem.expires==time+5)
  elseif item.EffectType=="Propeller" then assert(owner.hoverItem.expires==time+2)
  elseif item.EffectType=="Octopus" then assert(target.model:GetAttribute("InkUntil")==time+3)
  elseif item.EffectType=="BubbleGun" then assert(target.model:GetAttribute("BubbleVisionUntil")>time)
  elseif item.EffectParameters.Options then
   assert(table.find(item.EffectParameters.Options,owner.model:GetAttribute("ItemEffectId")))
  end
  assert(owner.race.index==0 and target.race.index==0 and not owner.race.finished and not target.race.finished,key.." checkpoint integrity")
  table.insert(checks,key)
 end
 reset()
 target.model:PivotTo(CFrame.new(origin+Vector3.zAxis*12))
 use("WaterGun")
 Gear.update(field,time+1,1)
 assert(not target.model:GetAttribute("ItemHitAt"),"a forward projectile cannot hit a boat behind its owner")
 reset()
 target.model:PivotTo(CFrame.new(origin-Vector3.zAxis*46))
 use("DuckBazooka")
 Gear.update(field,time+1,1)
 assert(not target.model:GetAttribute("ItemHitAt"),"course obstacle stops swept shot")
 reset()
 target.race.finished=time
 use("WaterBomb")
 assert(not target.model:GetAttribute("ItemHitAt"),"finished boats cannot be hit")
 return #checks
end
local ok,result=xpcall(run,debug.traceback)
fixture:Destroy()
assert(ok,result)
print("RaceItemEffects42: "..result.." items, item consumption, target filters, map occlusion, ghost boundaries and ordered checkpoints passed")
