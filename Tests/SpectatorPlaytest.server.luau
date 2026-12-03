return function(c)
 local Players=game:GetService("Players")
 local test=game:GetService("StudioTestService")
 local shared=game.ReplicatedStorage.PaddlePanic
 local remote=shared.SpectatorTest
 local report={checks={},clients={}}
 c.round.busy=true
 local replies,ready={},{}
 remote.OnServerEvent:Connect(function(p,id,data)
  if id=="ready" then ready[p]=true else replies[id]=data end
 end)
 local function check(name,ok) assert(ok,name);table.insert(report.checks,name);shared:SetAttribute("SpectatorTestStage",name) end
 local function waitFor(fn,label,seconds)
  local deadline=os.clock()+(seconds or 10)
  repeat task.wait(.05) until fn() or os.clock()>deadline
  assert(fn(),label)
 end
 local serial=0
 local function inspect(p,label)
  serial+=1;local id=tostring(serial)
  remote:FireClient(p,"inspect",id)
  waitFor(function() return replies[id] end,"client reply "..label)
  report.clients[label]=replies[id]
  return replies[id]
 end
 local function action(p,name)
  serial+=1;local id="action"..serial
  task.wait(.25)
  remote:FireClient(p,"action",{action=name,id=id})
  waitFor(function() return replies[id] end,"action round trip "..name,20)
 end
 local function cross(boat,gate)
  local before=gate.CFrame:PointToWorldSpace(Vector3.new(0,-8,2))
  boat.model:PivotTo(CFrame.new(before))
  boat.hull.AssemblyLinearVelocity=Vector3.zero
  boat.race:resetSample(workspace:GetServerTimeNow())
  boat.model:PivotTo(CFrame.new(before+gate.CFrame.LookVector*4))
  task.wait(.12)
 end
 local function run()
  waitFor(function()
   local count=0
   for p in ready do if p.Parent==Players then count+=1 end end
   return count==3 and #c.round.events.candidates()==3
  end,"three ready candidates",60)
  local lobbyPlayer=Players:GetPlayers()[1]
  action(lobbyPlayer,"Spectate")
  waitFor(function() return lobbyPlayer:GetAttribute("Spectating") end,"lobby enter remote round trip")
  check("lobby spectate accepted without AFK",lobbyPlayer:GetAttribute("Spectating") and not lobbyPlayer:GetAttribute("AFK"))
  local idle=inspect(lobbyPlayer,"empty lobby")
  check("zero targets lobby camera",idle.visible and idle.camera=="Enum.CameraType.Scriptable" and idle.target==nil)
  c.round:set("Intermission",workspace:GetServerTimeNow())
  c.round.busy=false
  waitFor(function() return c.round.phase=="Playing" end,"first round",30)
  c.round.busy=true;c.disasters().nextAt=math.huge
  check("lobby spectator joins next round",lobbyPlayer:GetAttribute("Boat") and not lobbyPlayer:GetAttribute("Spectating"))
  local boats={}
  for boat in c.active do table.insert(boats,boat) end
  table.sort(boats,function(a,b) return #a.members>#b.members end)
  check("three players two teams",#boats==2)
  local finished,other=boats[2],boats[1]
  local member=finished.members[1]
  action(member,"Spectate")
  check("racer cannot spectate or teleport",not member:GetAttribute("Spectating"))
  waitFor(function() return c.physics:canPaddle(member,finished) end,"initial seating")
  action(member,"Left")
  check("normal paddling accepted",finished.strokes>0)
  local record=c.physics.players[member]
  record.protectedUntil=0
  c.physics:eject(member,Vector3.zero,Vector3.zero,true)
  check("water and ragdoll retain racing team",not member:GetAttribute("Spectating") and record.boat==finished)
  c.physics:recoverBoat(finished)
  record.character:PivotTo(finished.model.Seat1.CFrame+Vector3.yAxis*2)
  check("existing boarding interaction accepted",c.physics:interact(member,finished,1))
  waitFor(function() return c.physics:canPaddle(member,finished) end,"remount",10)
  check("checkpoint recovery remount preserved",record.boat==finished and not member:GetAttribute("Spectating"))
  test:AddPlayers(1)
  waitFor(function() return #Players:GetPlayers()==4 end,"late player connected",45)
  local late
  for _,p in Players:GetPlayers() do if not p:GetAttribute("Boat") then late=p end end
  waitFor(function() return late and late:GetAttribute("Spectating") and ready[late] end,"late auto spectate",45)
  local joined=inspect(late,"late join")
  check("late join real client camera",joined.visible and joined.camera=="Enum.CameraType.Scriptable" and joined.target~=nil)
  local first=late:GetAttribute("SpectateBoat")
  action(late,"SpectateNext")
  check("next switches team",late:GetAttribute("SpectateBoat")~=first)
  action(late,"SpectatePrevious")
  check("previous returns team",late:GetAttribute("SpectateBoat")==first)
  if late:GetAttribute("SpectateBoat")~=finished.model.Name then action(late,"SpectateNext") end
  for _,gate in finished.race.route do cross(finished,gate) end
  waitFor(function() return finished.race.finishRank~=nil end,"finish",5)
  check("finisher automatically spectates",finished.members[1]:GetAttribute("Spectating"))
  waitFor(function() return #shared.SpectatorTeams:GetChildren()==1 and late:GetAttribute("SpectateBoat")==other.model.Name end,"watched finished team removed")
  local view=inspect(member,"finished")
  check("finish UI camera controls",view.visible and view.camera=="Enum.CameraType.Scriptable" and not view.paddles and not view.item and view.team~="")
  local strokes=finished.strokes
  action(member,"Left");action(member,"Item");action(member,"Balance")
  check("spectator gameplay actions ignored",finished.strokes==strokes and c.physics.players[member].boat==nil)
  local old=other.model:GetPivot()
  other.model:PivotTo(old*CFrame.Angles(0,0,math.pi))
  other.hull.AssemblyAngularVelocity=Vector3.zero;task.wait(.3)
  local flipped=inspect(member,"capsized target")
  check("camera remains upright when kayak flips",flipped.finite and flipped.up>.2)
  other.model:PivotTo(old);c.physics:right(other)
  remote:FireClient(other.members[1],"leave")
  waitFor(function() return #Players:GetPlayers()==3 end,"first teammate disconnect",20)
  check("one teammate disconnect retains target",shared.SpectatorTeams:FindFirstChild(other.model.Name)~=nil)
  local remaining=next(other.members) and other.members[next(other.members)]
  remote:FireClient(remaining,"leave")
  waitFor(function() return other.race.dnf end,"last teammate disconnect",20)
  waitFor(function() return #shared.SpectatorTeams:GetChildren()==0 and not member:GetAttribute("SpectateBoat") end,"no targets")
  check("disconnected target falls back to lobby",inspect(member,"no active teams").visible)
  action(member,"SpectateExit")
  local exited=inspect(member,"exit")
  check("exit restores character camera",not exited.spectating and not exited.visible and exited.camera=="Enum.CameraType.Custom")
  check("exit returns lobby",(member.Character.HumanoidRootPart.Position-workspace.PaddleLobby.LobbySpawn.Position).Magnitude<12)
  c.round.busy=false;c.round.deadline=workspace:GetServerTimeNow()
  waitFor(function() return c.round.phase=="Results" end,"results")
  local result=inspect(member,"results")
  check("existing results shown",result.results and not result.visible)
  c.round.deadline=workspace:GetServerTimeNow()
  waitFor(function() return c.round.phase=="WaitingForPlayers" or c.round.phase=="Intermission" end,"reset")
  check("reset clears spectator roster",#shared.SpectatorTeams:GetChildren()==0)
  for _,p in Players:GetPlayers() do check(p.Name.." reset state",not p:GetAttribute("Spectating") and not p:GetAttribute("SpectateBoat")) end
  waitFor(function() return #c.round.events.candidates()==2 end,"next participants",30)
  c.round:set("Intermission",workspace:GetServerTimeNow())
  waitFor(function() return c.round.phase=="Playing" end,"next round",30)
  check("finishers and late joiner participate next round",member:GetAttribute("Boat") and late:GetAttribute("Boat") and not late:GetAttribute("Spectating"))
  c.round.deadline=workspace:GetServerTimeNow()
  waitFor(function() return c.round.phase=="Results" end,"timeout results")
  check("timeout DNF enters spectator state with results precedence",late:GetAttribute("Spectating") and string.find(late:GetAttribute("Result"),"DNF",1,true))
  local dnf=inspect(late,"DNF results")
  check("DNF result screen restores camera",dnf.results and not dnf.visible and dnf.camera=="Enum.CameraType.Custom")
 end
 local ok,err=xpcall(run,debug.traceback)
 report.ok=ok;report.error=not ok and err or nil
 return report
end
