return function(c)
 local Players=game:GetService("Players")
 local shared=game.ReplicatedStorage.PaddlePanic
 local remote=shared.RewardTest
 local report={ok=false,clients=c.count,checks={},ui={}}
 local function check(name,ok) assert(ok,name);table.insert(report.checks,name) end
 local function waitFor(f,seconds,label)
  local deadline=os.clock()+seconds
  repeat task.wait(.05) until f() or os.clock()>deadline
  assert(f(),"Timeout: "..label)
 end
 remote.OnServerEvent:Connect(function(p,command,value) if command=="ui" then report.ui[p.Name]=value end end)
 report.dataChecks=require(game.ServerStorage.RewardData)()
 local function start(count)
  waitFor(function() return #c.round.events.candidates()==count end,35,"candidates")
  c.round.busy=false
  c.round:set("Intermission",workspace:GetServerTimeNow())
  waitFor(function() return c.round.phase=="Playing" end,20,"playing")
  c.round.busy=true
  c.disasters().nextAt=math.huge
  local boat=next(c.active)
  waitFor(function()return c.physics:occupied(boat)==count end,5,"seats")
  return boat
 end
 local function reset()
  c.round.events.reset()
  c.round:set("WaitingForPlayers")
 end
 local function paddle(boat)
  for i=1,8 do
   local at=workspace:GetServerTimeNow()+.15
   for _,p in boat.members do remote:FireClient(p,"stroke",i%2==0 and "Right" or "Left",at) end
   task.wait(.6)
  end
  for _,p in boat.members do
   local a=boat.contributions[p]
   check("network activity recorded "..p.Name,a.strokes>=6 and a.seconds>=3)
  end
 end
 local boat=start(c.count)
 local crew=table.clone(boat.members)
 paddle(boat)
 if c.count==2 then check("individual sync contribution",boat.contributions[crew[1]].syncs>0 and boat.contributions[crew[2]].syncs>0) end
 for _,gate in boat.race.route do
  local before=gate.CFrame:PointToWorldSpace(Vector3.new(0,-8,2))
  boat.model:PivotTo(CFrame.new(before))
  boat.hull.AssemblyLinearVelocity=Vector3.zero
  boat.race:resetSample(workspace:GetServerTimeNow())
  boat.model:PivotTo(CFrame.new(before+gate.CFrame.LookVector*4))
  task.wait(.1)
 end
 waitFor(function()return boat.race.finishRank~=nil end,5,"finish")
 for _,p in crew do
  check("finish awards before results "..p.Name,p:GetAttribute("Coins")>=55 and p:GetAttribute("Finishes")==1 and p:GetAttribute("Wins")==1)
 end
 c.round:set("Results",workspace:GetServerTimeNow()+100)
 c.round.events.results()
 local before=crew[1]:GetAttribute("Coins")
 c.round.events.results()
 check("results callback cannot double pay",crew[1]:GetAttribute("Coins")==before)
 for _,p in crew do remote:FireClient(p,"ui") end
 waitFor(function()local n=0 for _ in report.ui do n+=1 end return n==c.count end,5,"client UI")
 for name,ui in report.ui do check("reward breakdown replicated "..name,ui.visible and ui.fits and string.find(ui.text,"Participation",1,true)~=nil) end
 reset()
 boat=start(c.count)
 local p=boat.members[1]
 before=p:GetAttribute("Coins")
 c.round:set("Results",workspace:GetServerTimeNow()+100);c.round.events.results()
 check("idle DNF zero coins",p:GetAttribute("Coins")==before and boat.rewards[p].reason=="AFK")
 reset()
 boat=start(c.count)
 paddle(boat)
 p=boat.members[1]
 local q=boat.members[2]
 if q then
  local prior=q:GetAttribute("Coins")
  remote:FireClient(q,"leave")
  waitFor(function()return Players:GetPlayerByUserId(q.UserId)==nil end,8,"leave")
  check("leaver no reward",boat.rewards[q] and boat.rewards[q].reason=="LEFT" and boat.rewards[q].total==0 and q:GetAttribute("Coins")==prior)
  check("remaining crew preserved",boat.members[1]==p and not boat.race.dnf)
 end
 before=p:GetAttribute("Coins")
 c.round:set("Results",workspace:GetServerTimeNow()+100);c.round.events.results()
 local r=boat.rewards[p]
 check("active DNF receives participation and coop only",r.reason=="DNF" and r.finish==0 and r.rank==0 and p:GetAttribute("Coins")==before+r.total and r.total>=5)
 check("participation and finish stats",p:GetAttribute("Participations")==3 and p:GetAttribute("Finishes")==1)
 reset()
 check("round cleanup",next(c.active)==nil and not p:GetAttribute("Result"))
 report.ok=true
 return report
end
