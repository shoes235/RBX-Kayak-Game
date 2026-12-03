return function(c)
 local Players=game:GetService("Players")
 local shared=game.ReplicatedStorage.PaddlePanic
 local remote=shared.CoopTest
 local physics=c.physics
 local report={checks={},clients=c.count,clientDiagnostics={}}
 remote.OnServerEvent:Connect(function(player,command,data) if command=="promptDiagnostic" then report.clientDiagnostics[player.Name]=data end end)
 local function check(name,ok) assert(ok,name);table.insert(report.checks,name) end
 local function waitFor(fn,seconds,label)
  local deadline=os.clock()+seconds
  repeat task.wait(.05) until fn() or os.clock()>deadline
  if not fn() then
   local diagnostic={label=label,checks=report.checks,phase=c.round.phase,players={},clientDiagnostics=report.clientDiagnostics}
   for player,r in physics.players do table.insert(diagnostic.players,{name=player.Name,state=r.state,seat=tostring(r.humanoid.SeatPart),boat=r.boat and r.boat.model:GetAttributes()}) end
   error(game:GetService("HttpService"):JSONEncode(diagnostic))
  end
 end
 waitFor(function() return #Players:GetPlayers()==c.count and #c.round.events.candidates()==c.count end,40,"players ready")
 c.round:set("Intermission",workspace:GetServerTimeNow())
 waitFor(function() return c.round.phase=="Playing" end,15,"round start")
 c.round.busy=true
 c.disasters().nextAt=math.huge
 local boat=next(physics.boats)
 local crew=table.clone(boat.members)
 local p=crew[1]
 local r=physics.players[p]
 local q=crew[2]
 waitFor(function()return physics:occupied(boat)==c.count end,5,"seating")
 check("initial crew",boat.model:GetAttribute("Mode")==(q and "Duo" or "Solo"))
 local function stroke(member,side)
  local before=boat.strokes
  remote:FireClient(member,"stroke",side)
  waitFor(function()return boat.strokes>before end,4,"network stroke "..side)
 end
 stroke(p,"Left");stroke(p,"Right")
 check("both paddle sides accepted",boat.strokes>=2)
 check("basic movement",boat.hull.AssemblyLinearVelocity.Magnitude>0)
 if q then
  stroke(q,"Left");stroke(q,"Right")
  boat.last={};require(game.ServerScriptService.PaddleCoop).reset(boat)
  local paired=boat.pairedStrokes
  local at=workspace:GetServerTimeNow()+.5
  remote:FireClient(p,"stroke","Left",at)
  remote:FireClient(q,"stroke","Right",at)
  waitFor(function()return boat.pairedStrokes>paired end,4,"network synchronization")
  check("sync feedback",boat.model:GetAttribute("SyncAt")~=nil and boat.hull.SyncSound.IsLoaded)
  boat.last={}
  local base=os.clock()+1
  require(game.ServerScriptService.PaddleCoop).reset(boat)
  boat:stroke(p,"Left",base);boat:stroke(q,"Left",base+.05)
  check("same-side two-player sync",boat.model:GetAttribute("Sync")=="PERFECT")
  boat.last={}
  boat:stroke(p,"Left",base+1);boat:stroke(p,"Right",base+1.05)
  check("one player cannot sync alone",boat.model:GetAttribute("Sync")=="MISS")
  boat.last={}
  boat:stroke(p,"Left",base+2);boat:stroke(q,"Right",base+2.4)
  check("late strokes keep base movement",boat.model:GetAttribute("Sync")=="MISS")
  boat.last={} -- Synthetic future timestamps must not affect subsequent real-time input.
 end
 local original=boat.hull.CFrame
 boat.model:PivotTo(original*CFrame.Angles(0,0,math.rad(40)))
 boat.hull.AssemblyAngularVelocity=Vector3.zero
 check("balance accepted",physics:balance(p,boat))
 check("balance applies righting motion",boat.hull.AssemblyAngularVelocity:Dot(boat.hull.CFrame.UpVector:Cross(Vector3.yAxis))>0)
 check("balance flood rejected",not physics:balance(p,boat))
 physics:right(boat)
 if q then
  local teammate=physics.players[q]
  physics:eject(q,Vector3.zero,Vector3.zero,true)
  check("fall clears sync",boat.pending==nil and boat.combo==0)
  teammate.character:PivotTo(CFrame.new(boat.hull.Position+Vector3.new(35,0,0)))
  check("distant rescue rejected",not physics:rescue(p,boat))
  teammate.character:PivotTo(CFrame.new(r.root.Position+Vector3.new(5,0,0)))
  teammate.root.AssemblyLinearVelocity=Vector3.zero
  check("ragdoll rescue accepted",physics:rescue(p,boat))
  check("ragdoll disabled before boarding",not teammate.ragdoll.active and teammate.state=="Boarding")
  check("duplicate rescue rejected",not physics:rescue(p,boat))
  check("rescue credited once",boat.contributions[p].rescues==1 and boat.contributions[q].rescues==0)
  waitFor(function()return teammate.state=="Seated" end,5,"rescue confirmed")
  check("rescued teammate occupies seat",boat.model.Seat2.Occupant==teammate.humanoid)
  physics:eject(q,Vector3.zero,Vector3.zero,true)
  physics:recover(teammate,true)
  teammate.character:PivotTo(CFrame.new(boat.hull.Position+Vector3.new(5,-1,0)))
  teammate.root.AssemblyLinearVelocity=Vector3.zero
  stroke(p,"Left");stroke(p,"Right")
  check("solo controls while partner overboard",physics:canPaddle(p,boat))
  teammate.character:PivotTo(CFrame.new(boat.hull.Position+Vector3.new(5,-1,0)))
  physics:right(boat)
  teammate.character:PivotTo(CFrame.new(boat.hull.Position+Vector3.new(5,-1,0)))
  teammate.root.AssemblyLinearVelocity=Vector3.zero
  waitFor(function()return physics:rescueTarget(p,boat)~=nil end,3,"rescue range")
  task.wait(.4) -- Let prompt availability replicate before simulated input.
  remote:FireClient(p,"prompt","rescue")
  waitFor(function()return teammate.state=="Seated" end,6,"client rescue prompt")
  check("prompt rescue confirmed",not teammate.ragdoll.active)
 end
 physics:eject(p,Vector3.zero,Vector3.zero,true)
 physics:recover(r,true)
 r.character:PivotTo(boat.model.Seat1.CFrame+Vector3.new(4,0,0))
 check("self boarding accepted",physics:interact(p,boat,1))
 waitFor(function()return r.state=="Seated" end,5,"self boarding")
 boat.model:PivotTo(boat.hull.CFrame*CFrame.Angles(0,0,math.pi))
 waitFor(function()return boat.capsized end,2,"physical capsize")
 check("capsize ejects",r.state=="Ragdoll")
 check("capsized rescue rejected",not physics:rescue(p,boat))
 physics:recover(r,true)
 r.character:PivotTo(CFrame.new(boat.hull.Position+Vector3.new(4,0,0)))
 check("manual flip",physics:interact(p,boat))
 check("upright after flip",boat.hull.CFrame.UpVector.Y>.99)
 r.character:PivotTo(boat.model.Seat1.CFrame+Vector3.new(4,0,0))
 check("boarding after flip",physics:interact(p,boat,1))
 waitFor(function()return r.state=="Seated" end,5,"post-flip boarding")
 physics:capsize(boat)
 boat.capsizedAt=workspace:GetServerTimeNow()-35
 waitFor(function()return not boat.capsized end,3,"fallback checkpoint recovery")
 check("checkpoint retained",boat.race.index==0 or boat.race.respawn~=nil)
 if q then
  remote:FireClient(q,"leave")
  waitFor(function()return Players:GetPlayerByUserId(q.UserId)==nil end,8,"partner disconnect")
  check("partner removed",boat.members[2]==nil and boat.model:GetAttribute("PartnerConnected")==false)
 end
 physics:recover(r,true)
 r.character:PivotTo(boat.model.Seat1.CFrame+Vector3.new(4,0,0))
 check("remaining player boarding",physics:interact(p,boat,1))
 waitFor(function()return r.state=="Seated" end,5,"remaining player seated")
 stroke(p,"Left");stroke(p,"Right")
 check("solo mode after disconnect",boat.model:GetAttribute("ControlMode")=="Solo")
 physics:eject(p,Vector3.zero,Vector3.zero,true)
 c.round:set("Results",workspace:GetServerTimeNow()+100)
 c.round.events.results()
 check("round ends ragdoll",r.state=="OnLand" and not r.ragdoll.active and not r.force.Enabled)
 check("round clears co-op",next(physics.boats)==nil and boat.pending==nil and next(boat.reservations)==nil and next(boat.balanceLast)==nil)
 check("post-round interaction rejected",not physics:interact(p,boat,1) and not physics:rescue(p,boat))
 for _,connection in boat.connections do assert(not connection.Connected,"connected boat event") end
 check("boat event cleanup",true)
 c.round.events.reset()
 check("map and team cleanup",next(c.active)==nil and r.boat==nil and p:GetAttribute("Boat")==nil)
 report.ok=true
 return report
end
