-- Temporary ModuleScript ServerScriptService.AvatarContactServer.
-- Controlled position injection verifies real Heartbeat chase/contact; NOT natural driving.
return function(c)
 local Players=game:GetService("Players")
 local shared=game.ReplicatedStorage.PaddlePanic
 local Route=require(script.Parent.PaddleRoute)
 local report={map=c.mapId,kind="Controlled avatar contact integration",naturalDrive=false,
  positionInjection="Kayak placed near authored avatar; kayak righted and motion reset once before swimmer boarding fixture",checks={},contacts={}}
 local function check(name,value) assert(value,name);table.insert(report.checks,name) end
 local function waitFor(fn,seconds,label)
  local deadline=os.clock()+seconds
  repeat task.wait(.03) until fn() or os.clock()>deadline
  assert(fn(),"Timeout: "..label)
 end
 local originalEject,entry,record,boat,health
 local ok,err=xpcall(function()
  waitFor(function()
   local count=0;for _ in c.ready do count+=1 end
   return count==3 and #c.round.events.candidates()==3
  end,90,"three clients ready")
  shared:SetAttribute("FiveThemesDriving",false)
  c.voting.map=c.mapId;c.voting.mode="Classic";c.modes:choose("Classic")
  c.round:set("Preparing")
  check("prepare accepted",c.round.events.prepare(c.round.events.candidates(),workspace:GetServerTimeNow()+2))
  -- Production immediately enters Starting after prepare. Remaining in Preparing
  -- lets Physics:update mistake the deliberately anchored countdown kayak for a lost boat.
  c.round:set("Starting",workspace:GetServerTimeNow()+3)
  for _,candidate in c.mapEvents.gimmicks do
   if candidate.object:GetAttribute("AvatarChaser")==true and (not entry or candidate.object.Name<entry.object.Name) then entry=candidate end
  end
  check("native avatar chaser exists",entry~=nil)
  check("R15 avatar rig",entry.object:FindFirstChildOfClass("Humanoid").RigType==Enum.HumanoidRigType.R15 and entry.root.Name=="HumanoidRootPart")
  local joints=0;for _ in entry.joints do joints+=1 end
  check("authored animated joints present",joints>=4)
  report.avatar=entry.object.Name
  for candidate in c.physics.boats do if #candidate.members==1 then boat=candidate;break end end
  check("solo fixture available",boat~=nil)
  record=c.physics.players[boat.members[1]];health=record.humanoid.Health
  waitFor(function()return boat.model.Seat1.Occupant==record.humanoid end,5,"seated player")
  local route=Route.new(c.physics.map.RouteNodes)
  local along=route:nearest(entry.origin.Position).along
  local frame=route:sample(math.max(0,along-12))
  frame=CFrame.new(frame.Position.X,c.physics:waterHeight(frame.Position),frame.Position.Z)*frame.Rotation
  boat.model:PivotTo(frame);boat.hull.AssemblyLinearVelocity=Vector3.zero;boat.hull.AssemblyAngularVelocity=Vector3.zero
  boat.race:resetSample(workspace:GetServerTimeNow())
  -- Collision suppression isolates the avatar source, not its contact/ejection path.
  boat.collisionUntil=workspace:GetServerTimeNow()+30
  originalEject=c.physics.eject
  c.physics.eject=function(self,player,velocity,spin,ignoreProtection)
   local observation
   if player==record.player then
    local seat=record.humanoid.SeatPart
    observation={distance=(entry.root.Position-record.root.Position).Magnitude,
     targeted=entry.playerTarget==record,warning=entry.object:GetAttribute("Warning"),active=entry.object:GetAttribute("Active"),ignoreProtection=ignoreProtection==true,
     source=debug.traceback("eject observer",2),beforeState=record.state,humanoidState=tostring(record.humanoid:GetState()),
     seat=seat and seat.Name or "none",seatWeld=seat~=nil and seat:FindFirstChild("SeatWeld")~=nil,
     capsized=boat.capsized==true,up=boat.hull.CFrame.UpVector.Y,speed=boat.hull.AssemblyLinearVelocity.Magnitude,
     angularSpeed=boat.hull.AssemblyAngularVelocity.Magnitude,velocity=tostring(velocity),spin=tostring(spin)}
   end
   local accepted=originalEject(self,player,velocity,spin,ignoreProtection)
   if observation then
    observation.accepted=accepted;observation.state=record.player:GetAttribute("PaddleState")
    observation.ragdollEnabled=record.ragdoll.active;observation.health=record.humanoid.Health
    table.insert(report.contacts,observation)
   end
   return accepted
  end
  task.wait(.2)
  local started=workspace:GetServerTimeNow()
  record.protectedUntil=started+2
  c.round.events.start(started);c.round:set("Playing",started+35)
  task.wait(1)
  check("boarding grace prevents acquisition and ejection",entry.playerTarget==nil and record.state~="Ragdoll" and #report.contacts==0)
  waitFor(function()return entry.object:GetAttribute("Warning")==true end,5,"proximity warning")
  check("nearest actual player selected",entry.playerTarget==record)
  report.warningObserved=true
  local before=entry.root.Position
  local animated=false
  waitFor(function()
   for joint,base in entry.joints do if joint.C0~=base then animated=true end end
   return #report.contacts>0
  end,12,"heartbeat contact")
  local contact=report.contacts[1]
  check("chaser moved toward player",(entry.root.Position-before).Magnitude>1)
  check("avatar contact called existing protected eject",contact.targeted and contact.active and not contact.warning and not contact.ignoreProtection and contact.accepted)
  check("contact within authored radius",contact.distance<=entry.object:GetAttribute("ContactRadius")+.5)
  check("server and replicated player state are ragdoll",contact.state=="Ragdoll" and contact.ragdollEnabled)
  check("avatar joints animate",animated)
  check("contact does not damage health",contact.health==health)
  local now=workspace:GetServerTimeNow()
  report.cooldownRemaining=(c.mapEvents.hits[boat] or 0)-now
  check("shared boat cooldown prevents another gimmick hit",report.cooldownRemaining>10 and not c.mapEvents:canHit(boat,c.physics,now))
  waitFor(function()return record.state=="Swimming" end,8,"ragdoll recovers into swimming")
  check("ragdoll constraints restored",not record.ragdoll.active)
  check("health preserved after swimming recovery",record.humanoid.Health==health)
  report.reboardFixture={capsized=boat.capsized==true,up=boat.hull.CFrame.UpVector.Y,
   speed=boat.hull.AssemblyLinearVelocity.Magnitude,angularSpeed=boat.hull.AssemblyAngularVelocity.Magnitude}
  -- Isolate reboarding from residual motion/contact with the ejected swimmer.
  -- This is one explicit fixture reset, not continuous stabilization of the kayak.
  c.physics:right(boat)
  -- Boarding itself still uses normal distance/state validation and Seat:Sit.
  record.character:PivotTo(boat.model.Seat1.CFrame*CFrame.new(6,0,0))
  record.root.AssemblyLinearVelocity=Vector3.zero;record.root.AssemblyAngularVelocity=Vector3.zero
  check("existing reboard interaction accepted",c.physics:interact(record.player,boat,1))
  waitFor(function()return record.state=="Seated" and boat.model.Seat1.Occupant==record.humanoid end,5,"reboard confirmation")
  report.reboardConfirmed={seatWeld=boat.model.Seat1:FindFirstChild("SeatWeld")~=nil,
   humanoidState=tostring(record.humanoid:GetState()),up=boat.hull.CFrame.UpVector.Y}
  task.wait(1)
  check("contact does not repeatedly ragdoll protected crew",#report.contacts==1 and record.state=="Seated")
  report.reboarded=true
 end,debug.traceback)
 if originalEject then c.physics.eject=originalEject end
 report.ok=ok;report.error=not ok and err or nil
 local clean,cleanupError=xpcall(function()
  if c.physics and c.physics.map then c.round:set("Results");c.round.events.results() end
  local originRestored,jointsRestored=true,true
  if entry then
   originRestored=(entry.root.Position-(entry.origin*entry.rootOffset).Position).Magnitude<.01
   for joint,base in entry.joints do if joint.C0~=base then jointsRestored=false end end
  end
  c.round:set("Resetting");c.round.events.reset();c.round:set("WaitingForPlayers")
  check("map and boats cleaned",not workspace.PaddlePanic:FindFirstChild("ActiveMap") and #workspace.PaddlePanic.Kayaks:GetChildren()==0)
  check("avatar origin restored",originRestored)
  check("avatar joints restored",jointsRestored)
 end,debug.traceback)
 report.cleanupOk=clean
 if not clean then report.ok=false;report.cleanupError=cleanupError end
 return report
end
