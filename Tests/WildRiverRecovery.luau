-- Temporary server ModuleScript. Call require(module)() in an isolated Run test.
-- Uses real Race/Physics/Maps with a real kayak; injected positions, no players or natural driving.
return function()
 assert(game:GetService("RunService"):IsRunning(),"Server Run test required")
 assert(not workspace.PaddlePanic:FindFirstChild("ActiveMap"),"Do not run during another race")
 local shared=game.ReplicatedStorage.PaddlePanic
 local Maps=require(game.ServerScriptService.PaddleMaps)
 local Physics=require(game.ServerScriptService.PaddlePhysics)
 local Race=require(game.ServerScriptService.PaddleRace)
 local original={}
 for _,name in {"Phase","MapId","MapName"} do original[name]=shared:GetAttribute(name) end
 local root=Instance.new("Folder");root.Name="WildRiverRecoveryVerification";root.Parent=workspace
 local kayaks=Instance.new("Folder");kayaks.Name="Kayaks";kayaks.Parent=root
 local manager=Maps.new(root,game.ServerStorage.Maps,shared)
 local physics=Physics.new(root)
 local boat
 local report={ok=false,scope="Injected server checkpoint and automatic out-of-bounds recovery; no player/natural-drive proof",gates={},startBoundary={}}
 local ok,err=xpcall(function()
  local map=manager:load("WildRiver");physics:setMap(map)
  for _,behind in {0,10,30} do
   local p=(map.Start.CFrame*CFrame.new(0,0,behind)).Position
   local sample=p-Vector3.yAxis*3
   local region=Region3.new(sample-Vector3.one*.1,sample+Vector3.one*.1):ExpandToGrid(4)
   local materials,occupancy=workspace.Terrain:ReadVoxels(region,4)
   table.insert(report.startBoundary,{behind=behind,position=tostring(p),waterHeight=physics:waterHeight(p),
    expectedStartHeight=map.Start.Position.Y,terrainWater=materials[1][1][1]==Enum.Material.Water and occupancy[1][1][1]>0})
   assert(math.abs(physics:waterHeight(p)-41)<.01,"Start boundary water height changed at "..behind.." studs behind start")
   assert(materials[1][1][1]==Enum.Material.Water and occupancy[1][1][1]>0,"Missing upper-pool Terrain water behind start")
  end
  shared:SetAttribute("Phase","Playing")
  local model=game.ServerStorage.PaddlePanicKayak:Clone();model.Name="RecoveryProbe"
  model:PivotTo(map.Start.CFrame);model.Parent=kayaks
  boat={model=model,hull=model.Hull,members={},startsAt=0,capsizes=0}
  report.initialSpawn={pivot=tostring(model:GetPivot().Position),hull=tostring(boat.hull.Position),
   waterHeight=physics:waterHeight(boat.hull.Position),startHeight=map.Start.Position.Y}
  boat.race=Race.new(boat.hull,map.Start.CFrame,map.Checkpoints)
  physics:attachBoat(boat)
  local upper,lower=0,0
  local sampleTime=workspace:GetServerTimeNow()
  for index,gate in boat.race.route do
   if index==#boat.race.route then break end -- Finish does not set a respawn checkpoint.
   local expected=gate:GetAttribute("RespawnHeight")
   assert(expected==41 or expected==9,"Unexpected recovery height")
   model:PivotTo(gate.CFrame*CFrame.new(0,0,5));boat.race:resetSample(sampleTime)
   model:PivotTo(gate.CFrame*CFrame.new(0,0,-5));sampleTime+=.1;boat.race:update(sampleTime)
   assert(boat.race.index==index,"Checkpoint failed to advance")
   assert(math.abs(boat.race.respawn.Position.Y-expected)<.01,"Race respawn height wrong")
   local checkpoint=boat.race.respawn
   assert(math.abs(physics:waterHeight(checkpoint.Position)-expected)<.01,"Respawn falls in wrong water-height zone")
   -- Trigger the actual automatic out-of-bounds branch, not a direct right/recover call.
   model:PivotTo(CFrame.new(20000,-50,20000))
   boat.hull.AssemblyLinearVelocity=Vector3.new(15,-10,5)
   boat.hull.AssemblyAngularVelocity=Vector3.new(1,2,1)
   physics:update(1/60)
   assert((boat.hull.Position-checkpoint.Position).Magnitude<.05,"Automatic recovery position wrong")
   assert(math.abs(boat.hull.Position.Y-expected)<.01,"Automatic recovery water height wrong")
   assert(boat.hull.CFrame.LookVector:Dot(checkpoint.LookVector)>.999,"Recovery heading wrong")
   assert(boat.hull.AssemblyLinearVelocity.Magnitude<.01 and boat.hull.AssemblyAngularVelocity.Magnitude<.01,"Recovery momentum not cleared")
   assert(boat.race.index==index,"Recovery lost checkpoint progress")
   local sample=boat.hull.Position-Vector3.yAxis*3
   local region=Region3.new(sample-Vector3.one*.1,sample+Vector3.one*.1):ExpandToGrid(4)
   local materials,occupancy=workspace.Terrain:ReadVoxels(region,4)
   assert(materials[1][1][1]==Enum.Material.Water and occupancy[1][1][1]>0,"No Terrain water below recovered kayak")
   table.insert(report.gates,{order=index,name=gate.Name,height=boat.hull.Position.Y,terrainWater=true,heading=true,progressRetained=true})
   if expected==41 then upper+=1 else lower+=1 end
  end
  assert(upper>0 and lower>0,"Both upper and lower pools must be covered")
  report.upper=upper;report.lower=lower;report.ok=true
 end,debug.traceback)
 if not ok then report.error=err end
 local clean,cleanupError=pcall(function()
  if boat then physics:removeBoat(boat) end
  physics:setMap(nil);manager:unload();root:Destroy()
  for _,name in {"Phase","MapId","MapName"} do shared:SetAttribute(name,original[name]) end
 end)
 report.cleanupOk=clean
 if not clean then report.ok=false;report.cleanupError=tostring(cleanupError) end
 return report
end
