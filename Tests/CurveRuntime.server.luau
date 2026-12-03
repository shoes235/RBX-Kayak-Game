local ts=game:GetService("StudioTestService")
if ts:GetTestArgs()~="CurveRuntime" then return end
local Maps=require(script.Parent.PaddleMaps)
local Route=require(script.Parent.PaddleRoute)
local Physics=require(script.Parent.PaddlePhysics)
local Race=require(script.Parent.PaddleRace)
local Disaster=require(script.Parent.PaddleDisasters)
local function cell(p)
 local region=Region3.new(p-Vector3.one*.1,p+Vector3.one*.1):ExpandToGrid(4)
 local m,o=workspace.Terrain:ReadVoxels(region,4)
 return m[1][1][1],o[1][1][1]
end
local report={}
local function run()
 local root=Instance.new("Folder");root.Name="CurveRuntimeArena";root.Parent=workspace
 local kayaks=Instance.new("Folder");kayaks.Name="Kayaks";kayaks.Parent=root
 local shared=Instance.new("Folder");shared.Parent=root
 for _,template in game.ServerStorage.Maps:GetChildren() do
  local map=template:Clone()
  local manager=Maps.new(root,game.ServerStorage.Maps,shared)
  local route=Route.new(map.RouteNodes)
  local point=route:sample(route.length*.47).Position-Vector3.yAxis*9
  local beforeMaterial,beforeOccupancy=cell(point)
  manager:createWater(map);map.Parent=root;manager.active=map
  local wet=0
  for distance=30,route.length-30,240 do
   local material=cell(route:sample(distance).Position-Vector3.yAxis*9)
   assert(material==Enum.Material.Water,template.Name.." water missing at "..distance)
   wet+=1
  end
  local physics=Physics.new(root);physics:setMap(map)
  local model=game.ServerStorage.PaddlePanicKayak:Clone();model:PivotTo(map.Start.CFrame);model.Parent=kayaks
  local boat={model=model,hull=model.Hull,members={},startsAt=workspace:GetServerTimeNow()-1,capsizes=0}
  boat.race=Race.new(boat.hull,map.Start.CFrame,map.Checkpoints)
  physics:attachBoat(boat)
  local gate
  for _,g in map.Checkpoints:GetChildren() do if math.abs(g.CFrame.LookVector.X)>.5 then gate=g;break end end
  assert(gate,template.Name.." lacks sideways checkpoint")
  boat.race.respawn=CFrame.new(gate.Position.X,9,gate.Position.Z)*gate.CFrame.Rotation*CFrame.new(0,0,-7)
  model:PivotTo(CFrame.new(10000,-50,10000))
  physics:update(.016)
  assert((boat.hull.Position-boat.race.respawn.Position).Magnitude<.1,"Recovery position")
  assert(boat.hull.CFrame.LookVector:Dot(gate.CFrame.LookVector)>.99,"Recovery direction")
  assert(not physics:outOfBounds(boat.hull.Position),"Recovered position considered outside")
  local flow=physics:current(boat.hull.Position)
  assert(flow:Dot(gate.CFrame.LookVector)>0,"Current runs against route")
  local wave=false
  if template.Name=="StormySea" then
   local d=Disaster.new(map,map.Checkpoints,shared,map)
   for _,site in d.sites do
    if site:GetAttribute("EventType")~="TSUNAMI" or math.abs(site.CFrame.LookVector.X)<.2 then continue end
    local clear=true
    for _,g in map.Checkpoints:GetChildren() do if ((site.Position-g.Position)*Vector3.new(1,0,1)).Magnitude<65 then clear=false end end
    if not clear then continue end
    d.sites={site}
    model:PivotTo(CFrame.new(site.Position-site.CFrame.LookVector*68.3))
    boat.hull.AssemblyLinearVelocity=Vector3.zero
    d:warn(boat,workspace:GetServerTimeNow())
    assert(d.current,"Rotated wave warning missing")
    d:update(d.current.startsAt+.1,.1,{[boat]=true})
    task.wait(.05)
    assert(boat.hull.AssemblyLinearVelocity:Dot(site.CFrame.LookVector)>1,"Wave force is not route aligned")
    wave=true;break
   end
   d:destroy();assert(wave,"No rotated wave site tested")
  end
  physics:removeBoat(boat);model:Destroy();physics:setMap(nil)
  manager:unload()
  local afterMaterial,afterOccupancy=cell(point)
  assert(beforeMaterial==afterMaterial and beforeOccupancy==afterOccupancy,"Terrain not restored")
  table.insert(report,{map=template.Name,waterSamples=wet,recovery=true,current=true,terrainRestored=true,rotatedWave=wave})
 end
 root:Destroy()
 return report
end
local ok,result=pcall(run)
ts:EndTest({ok=ok,result=result,report=report})
