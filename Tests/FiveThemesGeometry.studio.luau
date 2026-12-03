-- Edit-mode assertions and collision queries, not a natural paddling playtest.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode required")
local Http=game:GetService("HttpService")
local storage=game.ServerStorage.Maps
local function fresh(name)
 local module=game.ServerScriptService[name]:Clone()
 module.Name="FiveThemesVerification_"..name
 module.Parent=game.ServerScriptService
 local ok,value=pcall(require,module)
 module:Destroy()
 assert(ok,value)
 return value
end
local Route=fresh("PaddleRoute")
local Race=fresh("PaddleRace")
local Physics=fresh("PaddlePhysics")
local report={kind="Edit geometry and injected checkpoint tests",naturalDrive=false,existing={},maps={},ok=true}
for _,id in {"TropicalIsland","RapidCanyon","FrozenOcean","FloodedCity","PirateBay","StormySea","VolcanicIsland"} do
 local map=storage:FindFirstChild(id)
 local present=map~=nil and map:IsA("Model")
 table.insert(report.existing,{id=id,present=present})
 if not present then report.ok=false end
end
for _,id in {"WildRiver","Sewer","HauntedMansion","EgyptianOasis","LostOcean"} do
 local result={id=id,ok=false,blocked={},heightMismatches={},sampleCount=0}
 table.insert(report.maps,result)
 local temporary=Instance.new("Folder")
 temporary.Name="FiveThemesGeometryVerification_"..id
 local hull=Instance.new("Part")
 hull.Anchored=true;hull.CanCollide=false;hull.CanQuery=false
 local ok,err=xpcall(function()
  local template=storage:FindFirstChild(id)
  assert(template and template:IsA("Model"),"Missing map")
  assert(template:GetAttribute("MapId")==id,"MapId mismatch")
  assert(template:GetAttribute("Enabled")==true,"Map disabled")
  assert(type(template:GetAttribute("Difficulty"))=="number","Missing difficulty")
  assert(template:GetAttribute("TargetMinSeconds")==180 and template:GetAttribute("TargetMaxSeconds")==300,"Duration target mismatch")
  for _,name in {"Start","Checkpoints","RouteNodes","Gimmicks","GimmickSettings","LightingSettings","WaterSettings","AmbientSounds","SpawnPoints","FinishLine","WaterLevels"} do
   assert(template:FindFirstChild(name),"Missing "..name)
  end
  local supported=","..(template:GetAttribute("SupportedModes") or "")..","
  for _,mode in {"Classic","Chaos","NaturalDisaster"} do
   assert(string.find(supported,","..mode..",",1,true),"Missing mode "..mode)
   assert(template.GimmickSettings:GetAttribute(mode.."Enabled")==true,"Gimmick mode disabled "..mode)
   assert((template.GimmickSettings:GetAttribute(mode.."Interval") or 0)>0,"Invalid interval "..mode)
  end
  assert(template.GimmickSettings:GetAttribute("ChaosInterval")<template.GimmickSettings:GetAttribute("ClassicInterval"),"Chaos is not more frequent")
  assert(#template.Gimmicks:GetChildren()>0,"No gimmicks")
  local kinds={}
  for _,object in template.Gimmicks:GetChildren() do
   local kind=object:GetAttribute("Kind")
   assert(type(kind)=="string","Missing gimmick Kind")
   assert(object:IsA("BasePart") or object:IsA("Model") and object.PrimaryPart,"Invalid gimmick root")
   kinds[kind]=true
  end
  result.gimmicks=kinds
  local map=template:Clone();map.Parent=temporary;temporary.Parent=workspace
  local route=Route.new(map.RouteNodes)
  local physics=Physics.new(temporary);physics:setMap(map)
  assert(math.abs(physics:waterHeight(map.Start.Position)-map.Start.Position.Y)<.01,"Start water height mismatch")
  hull.CFrame=map.Start.CFrame
  local race=Race.new(hull,map.Start.CFrame,map.Checkpoints)
  assert(map.FinishLine.Value==race.route[#race.route],"FinishLine reference mismatch")
  assert(map.SpawnPoints.Start.Value==map.Start,"Spawn reference mismatch")
  local last=race.route[#race.route]
  hull.CFrame=last.CFrame*CFrame.new(0,0,5);race:resetSample(0)
  hull.CFrame=last.CFrame*CFrame.new(0,0,-5);race:update(.1)
  assert(race.index==0 and not race.finished,"Out-of-order finish accepted")
  for index,gate in race.route do
   hull.CFrame=gate.CFrame*CFrame.new(0,0,5);race:resetSample(index)
   hull.CFrame=gate.CFrame*CFrame.new(0,0,-5);race:update(index+.1)
   assert(race.index==index,"Checkpoint skipped: "..index)
   if index<#race.route then
    assert(math.abs(race.respawn.Position.Y-(gate:GetAttribute("RespawnHeight") or map.Start.Position.Y))<.01,"Respawn height mismatch")
    assert(race.respawn.LookVector:Dot(gate.CFrame.LookVector)>.99,"Respawn heading mismatch")
   end
  end
  assert(race.finished and race.progress==1,"Sequential finish failed")
  result.checkpoints=#race.route;result.sequentialFinish=true;result.skipRejected=true;result.length=route.length
  local surfaces={}
  for _,p in map:GetChildren() do
   if p:IsA("BasePart") and (p.Name=="River" or p.Name=="WaterSegment") then
    table.insert(surfaces,p)
    assert(math.abs(physics:waterHeight(p.Position)-((p:GetAttribute("WaterTop") or 8)+1))<.01,"Pool center height mismatch: "..p.Name)
   end
  end
  local params=OverlapParams.new()
  params.FilterType=Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances={map}
  params.RespectCanCollide=true
  for distance=0,route.length,35 do
   local f=route:sample(distance)
   local nearest,best
   for _,p in surfaces do
    local q=p.CFrame:PointToObjectSpace(f.Position)
    local dz=math.max(0,math.abs(q.Z)-p.Size.Z/2)
    local squared=q.X*q.X+dz*dz
    if not best or squared<best then nearest=p;best=squared end
   end
   local expected=(nearest:GetAttribute("WaterTop") or 8)+1
   local actual=physics:waterHeight(f.Position)
   if math.abs(expected-actual)>.01 then
    if #result.heightMismatches<15 then table.insert(result.heightMismatches,{along=distance,expected=expected,actual=actual}) end
   end
   local clear=false;local hitNames={}
   for _,offset in {0,20,-20,35,-35} do
    local p=(f*CFrame.new(offset,0,0)).Position
    local cf=CFrame.new(p.X,expected,p.Z)*f.Rotation
    local hits=workspace:GetPartBoundsInBox(cf,Vector3.new(8,4,16),params)
    if #hits==0 then clear=true;break end
    if #hitNames<5 then table.insert(hitNames,hits[1].Name) end
   end
   result.sampleCount+=1
   if not clear and #result.blocked<15 then table.insert(result.blocked,{along=distance,objects=hitNames}) end
   if result.sampleCount%50==0 then task.wait() end
  end
  assert(#result.heightMismatches==0,"Water height seams found")
  assert(#result.blocked==0,"No clear sampled kayak lane")
 end,debug.traceback)
 hull:Destroy();temporary:Destroy()
 result.ok=ok
 if not ok then result.error=err;report.ok=false end
 task.wait()
end
return Http:JSONEncode(report)
