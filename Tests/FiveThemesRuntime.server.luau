-- Server Run test: state/physics integration with injected positions and times, not a natural-driving test.
local ts=game:GetService("StudioTestService")
if ts:GetTestArgs()~="FiveThemesRuntime" then return end
local Maps=require(script.Parent.PaddleMaps)
local Physics=require(script.Parent.PaddlePhysics)
local Race=require(script.Parent.PaddleRace)
local Events=require(script.Parent.PaddleMapEvents)
local Disaster=require(script.Parent.PaddleDisasters)
local Route=require(script.Parent.PaddleRoute)
local modes=require(game.ReplicatedStorage.PaddlePanic.ModeConfig)
local shared=game.ReplicatedStorage.PaddlePanic
local Lighting=game:GetService("Lighting")
local ids={"WildRiver","Sewer","HauntedMansion","EgyptianOasis","LostOcean"}
local report={maps={},kinds={},scope="Injected server integration; no human players or natural completion time",
 modeCreationGuard={scope="Static source inspection, not end-to-end round execution",source="Source/PaddleServer.luau",
 expression="if modes.mode==\"NaturalDisaster\" then disasters=Disaster.new(map,map.Checkpoints,shared,map) end",
 Classic=false,Chaos=false,NaturalDisaster=true}}
local oldPhase,oldMode=shared:GetAttribute("Phase"),shared:GetAttribute("GameMode")
local root,manager,events,disaster
local function cell(position)
 local region=Region3.new(position-Vector3.one*.1,position+Vector3.one*.1):ExpandToGrid(4)
 local material,occupancy=workspace.Terrain:ReadVoxels(region,4)
 return material[1][1][1],occupancy[1][1][1]
end
local function check(condition,message) assert(condition,message) end
local function close(a,b,property)
 -- Lighting truncates a fractional ClockTime to whole seconds (16.8 reads back as 16:47:59).
 -- Keep the tighter tolerance for every other numeric property and gameplay setting.
 if typeof(a)=="number" then return math.abs(a-b)<(property=="ClockTime" and 1.01/3600 or .0001) end
 if typeof(a)=="Color3" then return math.abs(a.R-b.R)+math.abs(a.G-b.G)+math.abs(a.B-b.B)<.001 end
 return a==b
end
local function environment(template)
 local values={}
 for _,pair in {{template.LightingSettings,Lighting},{template.WaterSettings,workspace.Terrain}} do
  for property,value in pair[1]:GetAttributes() do
   table.insert(values,{target=pair[2],property=property,before=pair[2][property],expected=value})
  end
 end
 return values
end
local function audioReport(map)
 local sounds,assets={},{}
 for _,object in map:GetDescendants() do
  if object:IsA("Sound") and object.SoundId~="" then
   table.insert(sounds,object)
   assets[object.SoundId]=assets[object.SoundId] or {instances=0,loaded=0}
   assets[object.SoundId].instances+=1
  end
 end
 local complete,loadError=false,nil
 local worker=task.spawn(function()
  local ok,err=pcall(function()
   game:GetService("ContentProvider"):PreloadAsync(sounds,function(asset,status)
    if assets[asset] then assets[asset].fetchStatus=tostring(status) end
   end)
  end)
  if not ok then loadError=tostring(err) end
  complete=true
 end)
 local deadline=os.clock()+4
 while not complete and os.clock()<deadline do task.wait(.05) end
 if not complete then pcall(task.cancel,worker) end
 for _,sound in sounds do if sound.IsLoaded then assets[sound.SoundId].loaded+=1 end end
 return {scope="Server preload/IsLoaded diagnostics; not a listening test",timeoutSeconds=4,
  completed=complete,error=loadError,assets=assets}
end
local function safeLaneChecks(map)
 local route=Route.new(map.RouteNodes)
 local half=map:GetAttribute("ChannelWidth")/2
 local params=OverlapParams.new()
 params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={map};params.RespectCanCollide=true
 local result={sites=0,minimumOpenWidth=math.huge,scope="Static kayak clearance and simultaneous local hazard footprints; no driving proof"}
 for _,site in map.HazardSites:GetChildren() do
  local sample=route:nearest(site.Position)
  local f=route:sample(sample.along)
  f=CFrame.new(f.Position.X,site.Position.Y,f.Position.Z)*f.Rotation
  local x=f:PointToObjectSpace(site.Position).X
  local radius=site:GetAttribute("Radius")
  check(radius and radius<half,map.Name.." disaster spans channel")
  local openWidth=half+math.abs(x)-radius
  check(openWidth>20,map.Name.." disaster has no kayak-sized bypass")
  local found=false
  for lane=-half+12,half-12,8 do
   if math.abs(lane-x)<radius+8 then continue end
   local cf=f*CFrame.new(lane,0,0)
   local blocked=#workspace:GetPartBoundsInBox(cf,Vector3.new(12,5,20),params)>0
   for _,object in map.Gimmicks:GetChildren() do
    local kind=object:GetAttribute("Kind")
    local rootPart=object:IsA("BasePart") and object or object:IsA("Model") and object.PrimaryPart
    if rootPart and table.find({"Gate","Rotate","Jet","Rockfall"},kind) then
     local localPosition=f:PointToObjectSpace(rootPart.Position)
     if kind=="Gate" then
      if math.abs(localPosition.Z)<rootPart.Size.Z/2+10 and math.abs(lane-localPosition.X)<rootPart.Size.X/2+6 then blocked=true end
     elseif Vector2.new(lane-localPosition.X,localPosition.Z).Magnitude<(object:GetAttribute("Radius") or 32)+8 then blocked=true end
    end
   end
   if not blocked then found=true;break end
  end
  check(found,map:GetAttribute("MapId").." simultaneous hazard blocks sampled lane at "..math.floor(sample.along))
  result.sites+=1;result.minimumOpenWidth=math.min(result.minimumOpenWidth,openWidth)
 end
 return result
end
local function disasterChecks(map,boat,physics,detail)
 shared:SetAttribute("GameMode","NaturalDisaster")
 local site
 for _,candidate in map.HazardSites:GetChildren() do
  local clear=true
  for _,gate in map.Checkpoints:GetChildren() do
   if ((candidate.Position-gate.Position)*Vector3.new(1,0,1)).Magnitude<65 then clear=false;break end
  end
  if clear then site=candidate;break end
 end
 check(site,map.Name.." no disaster site clear of checkpoints")
 disaster=Disaster.new(map,map.Checkpoints,shared,map)
 disaster.sites={site}
 local applied=0
 local proxy={players=physics.players}
 function proxy:blockEffect(target,time) return physics:blockEffect(target,time) end
 function proxy:apply(target,effect) applied+=1;physics:apply(target,effect) end
 boat.physics=proxy
 local tested={}
 for i=1,#modes.MapDisasters[shared:GetAttribute("MapId")] do
  local time=workspace:GetServerTimeNow()+i*60
  boat.model:PivotTo(site.CFrame*CFrame.new(0,0,80))
  disaster:warn(boat,time)
  local state=disaster.current
  check(state and state.marker.Parent==disaster.parent,map.Name.." real disaster warning missing")
  check(shared:GetAttribute("Disaster")==state.definition.name and shared:GetAttribute("DisasterAt")==state.startsAt,map.Name.." disaster warning not published")
  local prior=applied
  disaster:update(state.startsAt-.1,.1,{[boat]=true})
  check(applied==prior,map.Name.." disaster hits before warning expires")
  local age=.1
  local center=state.center
  if state.definition.name=="TORNADO" then center+=state.frame.RightVector*math.sin(age)*17
  elseif state.definition.name=="TSUNAMI" then center-=state.frame.LookVector*(70-age*17) end
  boat.model:PivotTo(CFrame.new(center+state.frame.RightVector*5)*site.CFrame.Rotation)
  boat.hull.AssemblyAngularVelocity=Vector3.zero
  disaster:update(state.startsAt+age,.1,{[boat]=true})
  check(applied>prior and state.hit[boat],map.Name.." disaster physical effect missing: "..state.definition.name)
  check(boat.hull.AssemblyAngularVelocity.Magnitude>0,map.Name.." disaster angular response missing")
  check(state.marker.Transparency<.63,map.Name.." warning marker did not become active")
  disaster:update(state.startsAt+state.definition.duration+.1,.1,{[boat]=true})
  check(not disaster.current and #disaster.parent:GetChildren()==0,map.Name.." expired disaster objects leaked")
  check(shared:GetAttribute("Disaster")==nil and shared:GetAttribute("DisasterAt")==nil,map.Name.." expired disaster state leaked")
  tested[state.definition.name]={warning=true,noEarlyHit=true,realImpulse=true,expiry=true}
 end
 for _,kind in modes.MapDisasters[shared:GetAttribute("MapId")] do check(tested[kind],map.Name.." disaster type untested: "..kind) end
 disaster:destroy();disaster=nil;boat.physics=physics
 check(not map:FindFirstChild("ActiveDisasters"),map.Name.." disaster container leaked")
 detail.disasters=tested
 shared:SetAttribute("GameMode","Classic")
end
local function cycle(id,iteration)
 local template=game.ServerStorage.Maps[id]
 local before=environment(template)
 local samples={}
 local surfaces={}
 for _,p in template:GetChildren() do
  if p:IsA("BasePart") and (p.Name=="River" or p.Name=="WaterSegment") then table.insert(surfaces,p) end
 end
 check(#surfaces>0,id.." has no water")
 for i=1,#surfaces,math.max(1,math.floor(#surfaces/12)) do
  local p=surfaces[i]
  local position=Vector3.new(p.Position.X,math.round((p:GetAttribute("WaterTop") or 8)/4)*4-4,p.Position.Z)
  local material,occupancy=cell(position)
  table.insert(samples,{position=position,material=material,occupancy=occupancy})
 end
 local map=manager:load(id)
 check(shared:GetAttribute("MapId")==id,id.." identity not published")
 for _,entry in before do check(close(entry.target[entry.property],entry.expected,entry.property),id.." environment "..entry.property..": expected "..tostring(entry.expected)..", actual "..tostring(entry.target[entry.property])) end
 for _,sample in samples do check(cell(sample.position)==Enum.Material.Water,id.." missing water") end
 local physics=Physics.new(root);physics:setMap(map)
 for _,level in map.WaterLevels:GetChildren() do
  check(math.abs(physics:waterHeight(level.Position)-level:GetAttribute("SurfaceHeight"))<.01,id.." buoyancy level mismatch")
 end
 local detail={map=id,cycle=iteration,waterSamples=#samples,environmentApplied=true,
  clockTime={requested=template.LightingSettings:GetAttribute("ClockTime"),applied=Lighting.ClockTime,toleranceSeconds=1.01}}
 if iteration==1 then
  local model=game.ServerStorage.PaddlePanicKayak:Clone();model:PivotTo(map.Start.CFrame);model.Parent=root.Kayaks
  local hull=model.Hull;hull.Anchored=false
  local boat={model=model,hull=hull,members={},startsAt=workspace:GetServerTimeNow()-1,capsizes=0}
  boat.race=Race.new(hull,map.Start.CFrame,map.Checkpoints)
  boat.physics=physics
  physics.boats[boat]=true
  hull.AssemblyAngularVelocity=Vector3.zero
  physics:apply(boat,{velocity=Vector3.new(2,0,0),spin=Vector3.new(0,.7,0)})
  check(hull.AssemblyAngularVelocity.Y>.6,id.." real physics impulse path failed")
  detail.realAngularImpulse=true
  events=Events.new(map)
  check(#events.gimmicks>0,id.." no gimmicks registered")
  local counts={}
  local applied=0
  local proxy={players=physics.players}
  function proxy:activeBoat(target) return physics:activeBoat(target) end
  function proxy:apply(target,effect) applied+=1;physics:apply(target,effect) end
  for index,entry in events.gimmicks do
   local object=entry.object
   if object:GetAttribute("TargetPlayers")==true then
    -- This harness has no Player records. Player acquisition/contact is exercised by the multiplayer NPC test.
    local prior=applied
    events:updateGimmick(entry,.1,{},proxy,workspace:GetServerTimeNow())
    check(object:GetAttribute("Active")==false and object:GetAttribute("Warning")==false,id.." player-target NPC activates without players")
    check(applied==prior and entry.playerTarget==nil,id.." playerless NPC produced an effect")
    local humanoid=object:FindFirstChildOfClass("Humanoid")
    check(humanoid and humanoid.RigType==Enum.HumanoidRigType.R15,id.." player-target NPC is not an R15 avatar")
    detail.playerTargetActors=detail.playerTargetActors or {}
    table.insert(detail.playerTargetActors,{name=object.Name,idleWithoutPlayers=true,nativeR15=true,
     pending="Requires separate multiplayer nearest-player, contact, ragdoll and cooldown test"})
    counts[entry.kind]=(counts[entry.kind] or 0)+1
    report.kinds[entry.kind]=true
    continue
   end
   local warning=math.max(.5,object:GetAttribute("WarningSeconds") or 2.5)
   local duration=math.max(.5,object:GetAttribute("Duration") or 4)
   local period=math.max(warning+duration+2,(object:GetAttribute("Period") or 18)*events.interval)
   local phase=object:GetAttribute("Phase") or 0
   local time=workspace:GetServerTimeNow()+index*30
   events.time=period-phase+.1
   events:updateGimmick(entry,.1,{},proxy,time)
   check(object:GetAttribute("Warning")==true,id.." warning missing: "..object.Name)
   check(object:GetAttribute("Active")==false,id.." activated during warning: "..object.Name)
   events.time=period-phase+warning+.15
   events:updateGimmick(entry,.1,{},proxy,time)
   check(object:GetAttribute("Active")==true,id.." active state missing: "..object.Name)
   if entry.kind=="Rotate" then
    local speed=object:GetAttribute("Speed") or 1.2
    local axis=object:GetAttribute("Axis") or Vector3.zAxis
    local expected=entry.origin*CFrame.fromAxisAngle(axis,.15*speed)
    local actual=object:IsA("Model") and object:GetPivot() or object.CFrame
    check(actual.RightVector:Dot(expected.RightVector)>.9999 and actual.UpVector:Dot(expected.UpVector)>.9999,id.." rotation Speed is not radians/second")
   end
   local target=entry.root.Position
   model:PivotTo(CFrame.new(target-entry.root.CFrame.RightVector*5)*entry.root.CFrame.Rotation)
   events.hits[boat]=nil
   if entry.kind=="Rotate" then hull.AssemblyAngularVelocity=Vector3.zero end
   local prior=applied
   events:updateGimmick(entry,.1,{[boat]=true},proxy,time)
   if table.find({"Chase","Whirlpool","Jet","Wave","Ghost","Drop","Rockfall","Rotate"},entry.kind) then
    if entry.kind=="Rotate" then
     check(hull.AssemblyAngularVelocity.Y>.5,id.." rotating obstacle has no physical angular response")
    end
    check(applied>prior,id.." effect not applied: "..object.Name)
    events:updateGimmick(entry,.1,{[boat]=true},proxy,time+.1)
    check(applied==prior+1,id.." repeated hit protection failed: "..object.Name)
   elseif entry.kind=="Gate" then
    local current=object:IsA("Model") and object:GetPivot() or object.CFrame
    check(current~=entry.origin,id.." moving obstacle did not move: "..object.Name)
   elseif entry.kind=="Blackout" then
    local sceneryLights=0
    for light,enabled in entry.lights do
     check(not light.Enabled,id.." blackout light still enabled")
     if light:IsDescendantOf(map.Scenery) and enabled then sceneryLights+=1 end
    end
    check(sceneryLights>0,id.." blackout does not include actual room lighting")
    detail.blackoutSceneryLights=sceneryLights
   end
   events.time=period-phase+warning+duration+.1
   events:updateGimmick(entry,.1,{},proxy,time+duration+.1)
   check(object:GetAttribute("Active")==false and object:GetAttribute("Warning")==false,id.." gimmick did not expire: "..object.Name)
   if entry.kind=="Blackout" then
    for light,enabled in entry.lights do check(light.Enabled==enabled,id.." room lighting not restored after blackout") end
   end
   counts[entry.kind]=(counts[entry.kind] or 0)+1
   report.kinds[entry.kind]=true
  end
  local entries=table.clone(events.gimmicks)
  events:destroy();events=nil
  for _,entry in entries do
   local object=entry.object
   local cf=object:IsA("Model") and object:GetPivot() or object.CFrame
   check((cf.Position-entry.origin.Position).Magnitude<.01,id.." gimmick origin not restored")
   check(object:GetAttribute("Active")==nil and object:GetAttribute("Warning")==nil,id.." state not cleared")
   for part,state in entry.parts do check(part.CanCollide==state.solid and part.Transparency==state.alpha,id.." part state not restored") end
   for light,enabled in entry.lights do check(light.Enabled==enabled,id.." lighting not restored") end
   for joint,cf in entry.joints or {} do check(joint.C0==cf,id.." NPC joint pose not restored") end
  end
  detail.gimmicks=counts;detail.effectsApplied=applied;detail.hitProtection=true
  detail.modeIntervals={}
  for _,mode in {"Classic","Chaos","NaturalDisaster"} do
   shared:SetAttribute("GameMode",mode)
   events=Events.new(map)
   local expected=map.GimmickSettings:GetAttribute(mode.."Interval")
   check(close(events.interval,expected),id.." configured mode interval ignored: "..mode)
   check(events.enabled,id.." mode disables intrinsic gimmicks: "..mode)
   events:update(.1,{},proxy)
   check(not map:FindFirstChild("ActiveDisasters"),id.." intrinsic gimmicks created natural disasters in "..mode)
   detail.modeIntervals[mode]={interval=events.interval,enabled=events.enabled,intrinsicModuleCreatesNoDisasters=true}
   events:destroy();events=nil
  end
  check(detail.modeIntervals.Chaos.interval<detail.modeIntervals.Classic.interval,id.." Chaos frequency not increased")
  check(modes.MapDisasters[id] and #modes.MapDisasters[id]>0,id.." no disaster configuration")
  shared:SetAttribute("GameMode","Classic")
  detail.safeLanes=safeLaneChecks(map)
  disasterChecks(map,boat,physics,detail)
  hull.Anchored=true -- Audio may yield; this isolated harness does not run the kayak buoyancy controller.
  detail.audio=audioReport(map)
  -- Ordered crossing injection verifies the authoritative gate rule, not physical traversal.
  hull.Anchored=true
  local race=Race.new(hull,map.Start.CFrame,map.Checkpoints)
  local last=race.route[#race.route]
  hull.CFrame=last.CFrame*CFrame.new(0,0,4);race:resetSample(1)
  hull.CFrame=last.CFrame*CFrame.new(0,0,-4);race:update(2)
  check(race.index==0,id.." finish shortcut bypassed checkpoints")
  for index,gate in race.route do
   hull.CFrame=gate.CFrame*CFrame.new(0,0,4);race:resetSample(index*2+1)
   hull.CFrame=gate.CFrame*CFrame.new(0,0,-4);race:update(index*2+2)
   check(race.index==index,id.." checkpoint did not advance "..index)
  end
  check(race.finished~=nil,id.." finish not reached")
  detail.checkpoints=#race.route;detail.orderedFinish=true;detail.skipRejected=true
  physics.boats[boat]=nil;model:Destroy()
 end
 physics:setMap(nil)
 manager:unload()
 check(root:FindFirstChild("ActiveMap")==nil,id.." active map leaked")
 check(shared:GetAttribute("MapId")==nil,id.." shared map identity leaked")
 for _,entry in before do check(close(entry.target[entry.property],entry.before,entry.property),id.." environment not restored: "..entry.property) end
 for _,sample in samples do
  local material,occupancy=cell(sample.position)
  check(material==sample.material and occupancy==sample.occupancy,id.." Terrain not restored")
 end
 detail.environmentRestored=true;detail.terrainRestored=true;detail.noMapLeak=true
 table.insert(report.maps,detail)
end
local function run()
 root=Instance.new("Folder");root.Name="FiveThemesRuntimeArena";root.Parent=workspace
 local kayaks=Instance.new("Folder");kayaks.Name="Kayaks";kayaks.Parent=root
 manager=Maps.new(root,game.ServerStorage.Maps,shared)
 shared:SetAttribute("Phase","Playing");shared:SetAttribute("GameMode","Classic")
 local natural=false
 for _,mode in modes.Modes do if mode.Id=="NaturalDisaster" then natural=true end end
 check(natural,"NaturalDisaster not registered")
 for iteration=1,2 do for _,id in ids do cycle(id,iteration) end end
 return report
end
local ok,result=xpcall(run,debug.traceback)
local cleanupOk,cleanupError=pcall(function()
 if disaster then disaster:destroy() end
 if events then events:destroy() end
 if manager then manager:unload() end
 if root then root:Destroy() end
 shared:SetAttribute("Phase",oldPhase);shared:SetAttribute("GameMode",oldMode)
end)
ts:EndTest({ok=ok and cleanupOk,result=result,cleanupError=not cleanupOk and tostring(cleanupError) or nil,report=report})
