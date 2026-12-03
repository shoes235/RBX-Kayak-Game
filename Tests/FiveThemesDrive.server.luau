-- Install as temporary ModuleScript ServerScriptService.FiveThemesDriveServer.
return function(c)
 local Players=game:GetService("Players")
 local shared=game.ReplicatedStorage.PaddlePanic
 local report={map=c.mapId,checks={},finishes={},clients=c.clients,fixture="3 clients: one duo and one solo",input="RemoteEvent paddles; no position or velocity correction",mode="Classic; authored gimmicks enabled",targetMin=180,targetMax=300}
 local function check(name,value)
  assert(value,name);table.insert(report.checks,name)
 end
 local function waitFor(fn,seconds,label)
  local deadline=os.clock()+seconds
  repeat task.wait(.1) until fn() or os.clock()>deadline
  assert(fn(),"Timeout: "..label)
 end
 local boats={}
 local function diagnostics()
  local list={}
  for _,boat in boats do
   table.insert(list,{mode=boat.model:GetAttribute("Mode"),checkpoint=boat.race.index,total=#boat.race.route,strokes=boat.strokes,finished=boat.race.finished~=nil,position=tostring(boat.hull.Position),speed=boat.hull.AssemblyLinearVelocity.Magnitude})
  end
  return list
 end
 local ok,err=xpcall(function()
  waitFor(function()
   local count=0;for _ in c.ready do count+=1 end
   return count==3 and #c.round.events.candidates()==3
  end,90,"clients ready in lobby")
  c.voting.map=c.mapId;c.voting.mode="Classic";c.modes:choose("Classic")
  c.round:set("Preparing")
  check("prepare accepted",c.round.events.prepare(c.round.events.candidates(),workspace:GetServerTimeNow()+3))
  local map=c.physics.map
  check("requested map active",shared:GetAttribute("MapId")==c.mapId)
  local oldNodes=game.ReplicatedStorage:FindFirstChild("FiveThemesDriveNodes")
  if oldNodes then oldNodes:Destroy() end
  local nodes=map.RouteNodes:Clone();nodes.Name="FiveThemesDriveNodes"
  nodes:SetAttribute("ExpectedCount",#nodes:GetChildren());nodes:SetAttribute("MapId",c.mapId);nodes.Parent=game.ReplicatedStorage
  for boat in c.physics.boats do table.insert(boats,boat) end
  check("one solo and one duo spawned",#boats==2 and #boats[1].members+#boats[2].members==3)
  c.round:set("Starting",workspace:GetServerTimeNow()+3);task.wait(3)
  local started=workspace:GetServerTimeNow()
  c.round.events.start(started);c.round:set("Playing",started+330)
  shared:SetAttribute("FiveThemesDriving",true)
  task.wait(3)
  check("spectator catalog contains both teams",#shared.SpectatorTeams:GetChildren()==2)
  local deadline=os.clock()+327
  local nextLog=0
  repeat
   task.wait(.5)
   if os.clock()>=nextLog then
    nextLog=os.clock()+20
    print("FIVE_THEMES_DRIVE_PROGRESS",game:GetService("HttpService"):JSONEncode({map=c.mapId,boats=diagnostics(),recoveries=c.recoveries}))
   end
   local done=true
   for _,boat in boats do if not boat.race.finished then done=false end end
   if done then break end
  until os.clock()>deadline
  for _,boat in boats do
   check(boat.model:GetAttribute("Mode").." reached finish",boat.race.finished~=nil)
   local elapsed=boat.race.finished-boat.startsAt
   table.insert(report.finishes,{mode=boat.model:GetAttribute("Mode"),seconds=elapsed,checkpoints=boat.race.index,strokes=boat.strokes,withinTarget=elapsed>=180 and elapsed<=300,capsizes=boat.capsizes})
   check("all ordered checkpoints reached",boat.race.index==#boat.race.route)
   check("rank replicated",typeof(boat.model:GetAttribute("Rank"))=="number")
  end
  for _,player in Players:GetPlayers() do
   local data=c.clients[player.Name]
   check(player.Name.." receives minimap and standings",data and data.mapId==c.mapId and data.courseMapName==map:GetAttribute("DisplayName") and data.coursePoints>0 and data.courseGates>0 and data.sawStandings)
  end
 end,debug.traceback)
 shared:SetAttribute("FiveThemesDriving",false)
 report.ok=ok;report.error=not ok and err or nil;report.lastState=diagnostics()
 report.recoveries=c.recoveries;report.reboardRequests=c.reboardRequests
 -- Reset on success AND failure so another map never inherits boats, sounds or callbacks.
 local clean,cleanupError=xpcall(function()
  if c.physics and c.physics.map then
   c.round:set("Results");c.round.events.results();task.wait(1)
  end
  c.round:set("Resetting");c.round.events.reset();c.round:set("WaitingForPlayers")
  local nodes=game.ReplicatedStorage:FindFirstChild("FiveThemesDriveNodes")
  if nodes then nodes:Destroy() end
  check("active map removed",not workspace.PaddlePanic:FindFirstChild("ActiveMap"))
  check("kayaks removed",#workspace.PaddlePanic.Kayaks:GetChildren()==0)
  check("physics map released",c.physics.map==nil)
 end,debug.traceback)
 report.cleanupOk=clean
 if not clean then report.ok=false;report.cleanupError=cleanupError end
 return report
end
