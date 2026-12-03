return function(c)
 local Players=game:GetService("Players")
 local shared=game.ReplicatedStorage.PaddlePanic
 local remote=shared.HUDTest
 local report={checks={},clients={}}
 local replies,ready={},{}
 c.round.busy=true
 remote.OnServerEvent:Connect(function(p,id,data) if id=="ready" then ready[p]=true else replies[id]=data end end)
 local function check(name,ok) assert(ok,name);table.insert(report.checks,name);shared:SetAttribute("HUDTestStage",name) end
 local function waitFor(fn,label,timeout)
  local untilTime=os.clock()+(timeout or 10)
  repeat task.wait(.05) until fn() or os.clock()>untilTime
  assert(fn(),label)
 end
 local serial=0
 local function request(p,kind,value)
  serial+=1;local id=tostring(serial);remote:FireClient(p,kind,id,value)
  waitFor(function() return replies[id] end,"client response",45)
  return replies[id]
 end
 local function inspect(p,name)
  local result=request(p,"inspect");report.clients[name]=result;return result
 end
 local function cross(boat,gate)
  local before=gate.CFrame:PointToWorldSpace(Vector3.new(0,-8,2))
  boat.model:PivotTo(CFrame.new(before));boat.hull.AssemblyLinearVelocity=Vector3.zero
  boat.race:resetSample(workspace:GetServerTimeNow())
  boat.model:PivotTo(CFrame.new(before+gate.CFrame.LookVector*4));task.wait(.15)
 end
 local function run()
  waitFor(function() local n=0 for _ in ready do n+=1 end return n==3 and #c.round.events.candidates()==3 end,"three clients ready",75)
  local players=Players:GetPlayers()
  local lobby=inspect(players[1],"lobby")
  check("lobby hides racing HUD",not lobby.map and not lobby.timer and not lobby.item and not lobby.left)
  c.round:set("Intermission",workspace:GetServerTimeNow());c.round.busy=false
  waitFor(function() return c.round.phase=="Playing" end,"round starts",40)
  c.round.busy=true;c.disasters().nextAt=math.huge
  local boats={} for b in c.active do table.insert(boats,b) end
  table.sort(boats,function(a,b)return #a.members<#b.members end)
  local solo,duo=boats[1],boats[2]
  check("solo and duo share team HUD",#boats==2 and #solo.members==1 and #duo.members==2)
  local firstMap=shared:GetAttribute("MapId")
  for _,p in players do
   local ui=inspect(p,"race "..p.Name)
   local n=0 for _ in ui.markers do n+=1 end
   check(p.Name.." sees two numbered kayak markers",ui.map and ui.timer and n==2 and ui.markers[ui.own].yellow)
   check(p.Name.." paddle buttons and item slot",ui.left and ui.right and ui.item)
  end
  local p=solo.members[1]
  local strokes=solo.strokes
  request(p,"action","Left");request(p,"action","Right")
  check("existing paddle actions accepted",solo.strokes>=strokes+2)
  local keepMoving=true
  task.spawn(function() while keepMoving do solo.hull.AssemblyLinearVelocity=solo.hull.CFrame.LookVector*30;task.wait(.05) end end)
  local speed=inspect(p,"speed")
  keepMoving=false
  check("speed gauge shows real velocity",tonumber(speed.speedValue)>0 and speed.fill>0)
  solo.model:SetAttribute("Item","Rocket")
  local item=inspect(p,"item ready")
  check("held item icon label",item.itemName=="Rocket")
  local used=solo.model:GetAttribute("ItemsUsed") or 0
  request(p,"action","Item")
  check("item uses existing server system",solo.model:GetAttribute("Item")==nil and solo.model:GetAttribute("ItemsUsed")==used+1)
  check("empty slot after consumption",inspect(p,"item empty").itemName=="EMPTY")
  cross(duo,duo.race.route[1]);task.wait(.3)
  local leader=inspect(p,"leader change")
  check("server checkpoint ranking reaches HUD",duo.model:GetAttribute("Rank")==1 and leader.markers[duo.model.Name].rank==1)
  c.physics:recoverBoat(duo);task.wait(.8)
  local recovered=inspect(p,"checkpoint return")
  check("checkpoint recovery keeps team marker",recovered.markers[duo.model.Name]~=nil)
  c.physics:eject(p,Vector3.zero,Vector3.zero,true)
  task.wait(.5)
  local splash=inspect(p,"ragdoll")
  check("ragdoll keeps marker hides controls",splash.markers[solo.model.Name]~=nil and not splash.left and not splash.speed)
  for i=solo.race.index+1,#solo.race.route do cross(solo,solo.race.route[i]) end
  waitFor(function()return p:GetAttribute("Spectating") end,"finish spectating")
  local finish=inspect(p,"finished spectator")
  check("finished row and spectator map",finish.rows[solo.model.Name].status=="FINISH" and finish.map and finish.spectator)
  check("spectator hides driving widgets",not finish.left and not finish.item and not finish.speed)
  local rank=solo.race.finishRank
  duo.race.dnf=true;duo.model:SetAttribute("RaceStatus","DNF")
  local dnf=inspect(p,"dnf")
  check("DNF distinct and finish rank fixed",dnf.rows[duo.model.Name].status=="DNF" and solo.race.finishRank==rank)
  shared:SetAttribute("PhaseUntil",workspace:GetServerTimeNow()+25)
  local urgent=inspect(p,"low timer")
  check("timer MM SS uses round deadline",urgent.time:match("^00:2%d$")~=nil)
  c.round:set("Results",workspace:GetServerTimeNow()+100);c.round.events.results()
  local results=inspect(p,"results")
  check("results hides racing HUD",not results.map and not results.timer and not results.item)
  c.round.events.reset()
  c.round:set("WaitingForPlayers")
  waitFor(function()return #c.round.events.candidates()==3 end,"respawn candidates",20)
  local reset=inspect(p,"reset")
  check("round reset clears marker objects",next(reset.markers)==nil)
  c.round:set("Intermission",workspace:GetServerTimeNow());c.round.busy=false
  waitFor(function()return c.round.phase=="Playing" end,"second round",40)
  c.round.busy=true;c.disasters().nextAt=math.huge
  local nextRound=inspect(p,"next round")
  check("new map route and HUD restored",shared:GetAttribute("MapId")~=firstMap and nextRound.map and nextRound.segments>0 and nextRound.left)
  report.ok=true;return report
 end
 local ok,result=pcall(run)
 if not ok then report.ok=false;report.error=tostring(result) end
 return report
end
