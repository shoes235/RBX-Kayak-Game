local test=game:GetService("StudioTestService")
if test:GetTestArgs()~="RaceIntegration" then return end
local remote=game.ReplicatedStorage.PaddlePanic:WaitForChild("RaceTestReport")
local reported={}
remote.OnServerEvent:Connect(function(player) if not reported[player] and player:GetAttribute("Spectating") then reported[player]=true;local shared=remote.Parent;shared:SetAttribute("SpectatorVerified",(shared:GetAttribute("SpectatorVerified") or 0)+1) end end)
local shared=game.ReplicatedStorage.PaddlePanic
local Physics=require(script.Parent.PaddlePhysics)
local Round=require(script.Parent.RoundManager)
local Race=require(script.Parent.PaddleRace)
local physics,round
local update=Physics.update
Physics.update=function(self,dt) physics=self; return update(self,dt) end
local new=Round.new
Round.new=function(config,events)
 local copy=table.clone(config)
 copy.MinimumPlayers=3
 copy.Intermission=2
 copy.Results=2
 round=new(copy,events)
 return round
end
local checks={}
local function check(name,ok) assert(ok,name);table.insert(checks,name) end
local function waitFor(f,timeout)
 local limit=os.clock()+timeout
 repeat task.wait(.05) until f() or os.clock()>limit
 assert(f(),"Timed out")
end
local function cross(boat,gate)
 local before=gate.CFrame:PointToWorldSpace(Vector3.new(0,-8,2))
 boat.model:PivotTo(CFrame.new(before))
 boat.hull.AssemblyLinearVelocity=Vector3.zero
 boat.race:resetSample(workspace:GetServerTimeNow())
 boat.model:PivotTo(CFrame.new(before+gate.CFrame.LookVector*4))
 task.wait(.1)
end
local function run()
 waitFor(function() return round and round.phase=="Playing" and physics end,35)
 local duo,solo
 for boat in physics.boats do
  if boat.members[2] then duo=boat else solo=boat end
 end
 check("three players assigned two kayak teams",duo and solo)
 cross(duo,duo.race.route[#duo.race.route])
 check("finish skipped before checkpoints rejected",not duo.race.finished and duo.race.index==0)
 physics:recoverBoat(duo)
 check("invalid finish recovery keeps checkpoint",duo.race.index==0)
 local member=duo.members[1]
 local record=physics.players[member]
 record.protectedUntil=0
 physics:eject(member,Vector3.zero,Vector3.zero,true)
 check("water ejection preserves team",record.boat==duo and member:GetAttribute("Boat")==duo.model.Name)
 physics:recover(record,true)
 record.character:PivotTo(duo.model.Seat1.CFrame+Vector3.yAxis*2)
 check("existing remount accepted",physics:interact(member,duo,1))
 waitFor(function() return record.state=="Seated" or record.state=="Paddling" end,6)
 cross(duo,duo.race.route[1])
 check("checkpoint advanced once",duo.race.index==1)
 physics:recoverBoat(duo)
 check("last checkpoint recovery", (duo.hull.Position-duo.race.respawn.Position).Magnitude<1 and duo.race.index==1)
 local oldCharacter=member.Character
 member:LoadCharacterAsync()
 waitFor(function() return member.Character~=oldCharacter and physics.players[member] and physics.players[member].boat==duo end,8)
 check("character replacement preserves team and progress",duo.race.index==1 and not member:GetAttribute("Result"))
 for i=2,#duo.race.route do cross(duo,duo.race.route[i]) end
 waitFor(function() return duo.race.finishRank~=nil end,3)
 check("duo finish rank and time",duo.race.finishRank==1 and duo.model:GetAttribute("FinishTime")>=0)
 check("both members spectate",duo.members[1]:GetAttribute("Spectating") and duo.members[2]:GetAttribute("Spectating"))
 check("finished boat removed from physics",not physics.boats[duo] and duo.hull.Anchored)
 task.wait(2)
 check("finished rank stable",duo.model:GetAttribute("Rank")==1)
 waitFor(function() return (shared:GetAttribute("SpectatorVerified") or 0)>=2 end,10)
 local clientReports=shared:GetAttribute("SpectatorVerified") or 0
 check("client spectator camera and hidden controls",clientReports>=2)
 round.deadline=workspace:GetServerTimeNow()+.2
 waitFor(function() return round.phase=="Results" end,3)
 check("unfinished team DNF",solo.race.dnf and solo.model:GetAttribute("RaceStatus")=="DNF")
 check("round result rank and completion time",string.find(duo.members[1]:GetAttribute("Result"),"#1",1,true)~=nil)
 check("round result DNF",string.find(solo.members[1]:GetAttribute("Result"),"DNF",1,true)~=nil)
 waitFor(function() return round.phase=="WaitingForPlayers" or round.phase=="Intermission" end,6)
 check("reset clears boats and spectator state",#workspace.PaddlePanic.Kayaks:GetChildren()==0 and not member:GetAttribute("Spectating"))
 return checks
end
task.spawn(function()
 local ok,result=xpcall(run,debug.traceback)
 test:EndTest({ok=ok,result=result,checks=checks})
end)
