local Events={}
Events.__index=Events
local defaults={Period=18,WarningSeconds=2.5,Duration=4,Radius=32,Strength=10,
 Amplitude=18,Speed=22,HitCooldown=10,AttachSeconds=2,Slowdown=.7,UpImpulse=18,
 LeashRadius=120,ChaseSeconds=8,RestSeconds=6,ContactRadius=4.5,ContactUpImpulse=8}
local function setting(object,name)
 local value=object:GetAttribute(name)
 return typeof(value)=="number" and value or defaults[name]
end
local function pivot(object,cf)
 if object:IsA("Model") then object:PivotTo(cf) else object.CFrame=cf end
end
local function restore(entry)
 pivot(entry.object,entry.origin)
 for part,state in entry.parts do
  part.Transparency=state.alpha;part.Color=state.color;part.CanCollide=state.solid
 end
 for light,enabled in entry.lights do light.Enabled=enabled end
 for _,sound in entry.sounds do sound:Stop() end
 for joint,cf in entry.joints do joint.C0=cf end
 entry.object:SetAttribute("Warning",nil)
 entry.object:SetAttribute("Active",nil)
 entry.object:SetAttribute("Attached",nil)
 entry.target=nil;entry.attachedAt=nil
 entry.playerTarget=nil;entry.targetPosition=nil;entry.warningUntil=nil;entry.chaseUntil=nil
 entry.returning=nil;entry.restUntil=nil
end
function Events.new(map)
 local mode=game.ReplicatedStorage.PaddlePanic:GetAttribute("GameMode") or "Classic"
 local settings=map:FindFirstChild("GimmickSettings")
 local interval=settings and settings:GetAttribute(mode.."Interval") or (mode=="Chaos" and .6 or 1)
 local self=setmetatable({map=map,objects={},gimmicks={},time=0,hits={},
  interval=math.clamp(interval,.35,4),enabled=not settings or settings:GetAttribute(mode.."Enabled")~=false,
  hitCooldown=settings and settings:GetAttribute("HitCooldown") or 10},Events)
 for _,part in map.MovingObstacles:GetChildren() do
  table.insert(self.objects,{part=part,origin=part.CFrame,solid=part.CanCollide,alpha=part.Transparency})
 end
 local folder=map:FindFirstChild("Gimmicks")
 for _,object in folder and folder:GetChildren() or {} do
  local root=object:IsA("BasePart") and object or object:IsA("Model") and object.PrimaryPart
  if not root then warn("Gimmick requires a BasePart or PrimaryPart: "..object:GetFullName());continue end
  local entry={object=object,root=root,origin=object:IsA("Model") and object:GetPivot() or root.CFrame,
   kind=object:GetAttribute("Kind"),parts={},lights={},sounds={},joints={}}
  entry.rootOffset=entry.origin:ToObjectSpace(root.CFrame)
  local children=object:GetDescendants()
  if object:IsA("BasePart") then table.insert(children,object) end
  for _,child in children do
   if child:IsA("BasePart") then
    entry.parts[child]={alpha=child.Transparency,color=child.Color,solid=child.CanCollide}
   elseif child:IsA("Light") then entry.lights[child]=child.Enabled
   elseif child:IsA("Sound") then table.insert(entry.sounds,child)
   elseif child:IsA("Motor6D") and (string.find(child.Name,"Shoulder") or string.find(child.Name,"Hip")) then
    entry.joints[child]=child.C0
   end
  end
  if entry.kind=="Blackout" then
   local scenery=map:FindFirstChild("Scenery")
   for _,child in scenery and scenery:GetDescendants() or {} do
    if child:IsA("Light") then
     local holder=child.Parent
     local position=holder:IsA("Attachment") and holder.WorldPosition
      or holder:IsA("BasePart") and holder.Position
     if position and (position-entry.origin.Position).Magnitude<=setting(object,"Radius") then
      entry.lights[child]=child.Enabled
     end
    end
   end
  end
  table.insert(self.gimmicks,entry)
 end
 return self
end
function Events:canHit(boat,physics,time)
 return physics:activeBoat(boat) and time>=(self.hits[boat] or 0) and time>=(boat.penaltyUntil or 0)
end
function Events:hit(entry,boat,physics,time,effect)
 if not self:canHit(boat,physics,time) then return false end
 self.hits[boat]=time+math.max(self.hitCooldown,setting(entry.object,"HitCooldown"))
 physics:apply(boat,effect)
 return true
end
function Events:updateLegacy(dt,boats,physics)
 self.time+=dt
 for _,entry in self.objects do
  local part=entry.part
  local period=math.max(1,(part:GetAttribute("Period") or 14)*self.interval)
  local phase=(self.time+(part:GetAttribute("Phase") or 0))%period
  if part:GetAttribute("Motion")=="Drift" then
   part.CFrame=entry.origin+entry.origin.RightVector*math.sin(phase/period*math.pi*2)*(part:GetAttribute("Amplitude") or 12)
  else
   local warning=period*.5
   local falling=period*.65
   local collapsed=phase>=falling
   if collapsed and not entry.collapsed and part.Name=="CollapsingBridge" then
    for boat in boats do
     local p=entry.origin:PointToObjectSpace(boat.hull.Position)
     if math.abs(p.X)<part.Size.X/2 and math.abs(p.Z)<part.Size.Z/2 and physics:activeBoat(boat) then
      physics:apply(boat,{velocity=entry.origin:VectorToWorldSpace(Vector3.new(0,12,-7)),spin=Vector3.new(1,0,1),eject=true,single=true})
     end
    end
   end
   entry.collapsed=collapsed
   part:SetAttribute("Warning",phase>=warning and phase<falling)
   part.CanCollide=entry.solid and phase<falling
   part.Transparency=phase>=falling and 1 or phase>=warning and .55 or entry.alpha
   part.CFrame=entry.origin-Vector3.yAxis*(phase>=falling and math.min(25,(phase-falling)*18) or 0)
  end
 end
end
function Events:chase(entry,dt,boats,physics,time,active)
 local object=entry.object
 local radius=setting(object,"Radius")
 if not active then
  entry.target=nil;entry.attachedAt=nil;object:SetAttribute("Attached",false)
  pivot(object,entry.origin)
  return
 end
 local target=entry.target
 if target and (not physics:activeBoat(target) or (target.hull.Position-entry.origin.Position).Magnitude>radius
  or (entry.attachedAt and time-entry.attachedAt>=setting(object,"AttachSeconds"))) then
  entry.target=nil;entry.attachedAt=nil;object:SetAttribute("Attached",false)
  pivot(object,entry.origin)
  target=nil
 end
 if not target then
  local distance=radius
  for boat in boats do
   local d=(boat.hull.Position-entry.origin.Position).Magnitude
   if d<distance and self:canHit(boat,physics,time) then target=boat;distance=d end
  end
  entry.target=target
 end
 if not target then return end
 local destination=target.hull.Position+target.hull.CFrame.RightVector*5
 local offset=destination-entry.root.Position
 if entry.attachedAt then
  pivot(object,CFrame.lookAt(destination,target.hull.Position))
 elseif offset.Magnitude<8 then
  if self:hit(entry,target,physics,time,{velocity=-target.hull.AssemblyLinearVelocity*(1-setting(object,"Slowdown")),spin=Vector3.new(.5,0,.7)}) then
   entry.attachedAt=time;object:SetAttribute("Attached",true)
  else entry.target=nil end
 elseif offset.Magnitude>.01 then
  local position=entry.root.Position+offset.Unit*math.min(offset.Magnitude,setting(object,"Speed")*dt)
  pivot(object,CFrame.lookAt(position,destination))
 end
end
local function poseChaser(entry,time,moving,reaching)
 for joint,cf in entry.joints do
  local side=string.find(joint.Name,"Left") and 1 or -1
  local stride=moving and math.sin(time*8)*side or 0
  local angle=string.find(joint.Name,"Shoulder") and stride*(reaching and .12 or .1) or stride*.35
  joint.C0=cf*CFrame.Angles(angle,0,0)
 end
end
function Events:releasePlayer(entry,time)
 entry.playerTarget=nil;entry.targetPosition=nil;entry.warningUntil=nil;entry.chaseUntil=nil
 entry.returning=true
 entry.restUntil=time+math.max(1,setting(entry.object,"RestSeconds")*self.interval)
 entry.object:SetAttribute("Warning",false);entry.object:SetAttribute("Active",false)
 for part,state in entry.parts do part.Color=state.color end
 for light,enabled in entry.lights do light.Enabled=enabled end
 for _,sound in entry.sounds do sound:Stop() end
end
function Events:chasePlayers(entry,dt,physics,time,active)
 local object=entry.object
 local function eligible(record)
  return record and record.root and record.root.Parent and record.humanoid.Health>0 and record.boat
   and record.state~="Ragdoll" and record.state~="Recovering" and record.state~="Boarding"
   and time>=(record.protectedUntil or 0) and self:canHit(record.boat,physics,time)
 end
 local target=entry.playerTarget
 if target and (not active or physics.players[target.player]~=target or not eligible(target)
  or (target.root.Position-entry.origin.Position).Magnitude>setting(object,"LeashRadius")
  or time>=(entry.chaseUntil or 0)) then
  self:releasePlayer(entry,time);target=nil
 end
 if entry.returning then
  local destination=(entry.origin*entry.rootOffset).Position
  local offset=destination-entry.root.Position
  if offset.Magnitude<=.1 then
   pivot(object,entry.origin);entry.returning=nil;poseChaser(entry,time,false,false)
  else
   local position=entry.root.Position+offset.Unit*math.min(offset.Magnitude,setting(object,"Speed")*math.max(0,dt))
   pivot(object,CFrame.lookAt(position,position+offset.Unit)*entry.rootOffset:Inverse())
   poseChaser(entry,time,true,false)
  end
  return
 end
 if not target and active and time>=(entry.restUntil or 0) then
  local distance=setting(object,"Radius")
  for _,record in physics.players do
   if eligible(record) then
    local d=(record.root.Position-entry.root.Position).Magnitude
    if d<distance and (record.root.Position-entry.origin.Position).Magnitude<=setting(object,"LeashRadius") then
     target=record;distance=d
    end
   end
  end
  if target then
   entry.playerTarget=target;entry.targetPosition=target.root.Position
   entry.warningUntil=time+math.max(.5,setting(object,"WarningSeconds"))
   entry.chaseUntil=entry.warningUntil+math.max(.5,setting(object,"ChaseSeconds"))
   for _,sound in entry.sounds do sound:Play() end
  end
 end
 local warned=target~=nil and time<entry.warningUntil
 object:SetAttribute("Warning",warned);object:SetAttribute("Active",target~=nil and not warned)
 for part,state in entry.parts do
  part.CanCollide=false
  part.Color=warned and Color3.fromRGB(255,180,65) or state.color
 end
 for light,enabled in entry.lights do light.Enabled=enabled or warned end
 if not target then poseChaser(entry,time,false,false);return end
 if warned then entry.targetPosition=target.root.Position;poseChaser(entry,time,false,true);return end
 local destination=target.root.Position
 local origin=entry.root.Position
 local offset=destination-origin
 local direction=offset.Magnitude>.01 and offset.Unit or entry.root.CFrame.LookVector
 local position=origin+direction*math.min(offset.Magnitude,setting(object,"Speed")*math.max(0,dt))
 -- Relative swept distance catches a moving player crossing the zombie between updates.
 local from=(entry.targetPosition or destination)-origin
 local to=destination-position
 local delta=to-from
 local fraction=delta:Dot(delta)>.0001 and math.clamp(-from:Dot(delta)/delta:Dot(delta),0,1) or 0
 local contact=from:Lerp(to,fraction).Magnitude<=setting(object,"ContactRadius")
 entry.targetPosition=destination
 pivot(object,CFrame.lookAt(position,position+direction)*entry.rootOffset:Inverse())
 poseChaser(entry,time,true,true)
 if contact then
  local boat=target.boat
  if object:GetAttribute("EjectOnContact")==true and self:canHit(boat,physics,time)
   and not physics:blockEffect(boat,time)
   and physics:eject(target.player,direction*setting(object,"Strength")+Vector3.yAxis*setting(object,"ContactUpImpulse"),Vector3.new(.4,0,.3),false) then
   self.hits[boat]=time+math.max(self.hitCooldown,setting(object,"HitCooldown"))
  end
  self:releasePlayer(entry,time)
 end
end
function Events:updateGimmick(entry,dt,boats,physics,time)
 local object,kind=entry.object,entry.kind
 if kind=="Chase" and object:GetAttribute("TargetPlayers")==true and object:GetAttribute("AlwaysChase")==true then
  self:chasePlayers(entry,dt,physics,time,true)
  return
 end
 local warning=math.max(.5,setting(object,"WarningSeconds"))
 local duration=math.max(.5,setting(object,"Duration"))
 local period=math.max(warning+duration+2,setting(object,"Period")*self.interval)
 local phase=(self.time+(object:GetAttribute("Phase") or 0))%period
 local warned=phase<warning
 local active=phase>=warning and phase<warning+duration
 local elapsed=phase-warning
 if warned and not entry.warned then for _,sound in entry.sounds do sound:Play() end end
 entry.warned=warned
 object:SetAttribute("Warning",warned);object:SetAttribute("Active",active)
 for light,enabled in entry.lights do
  light.Enabled=kind=="Blackout" and enabled and not active or kind~="Blackout" and (enabled or warned)
 end
 for part,state in entry.parts do
  part.Color=warned and Color3.fromRGB(255,180,65) or state.color
  if kind=="Ghost" or kind=="Jet" or kind=="Wave" then
   part.Transparency=active and state.alpha or warned and math.max(.65,state.alpha) or 1
  end
  if kind=="Chase" or kind=="Ghost" or kind=="Whirlpool" or kind=="Jet" or kind=="Wave" or kind=="Drop" then part.CanCollide=false end
 end
 local cf=entry.origin
 local amplitude=setting(object,"Amplitude")
 if kind=="Gate" then
  local amount=active and math.min(1,elapsed/.6,(duration-elapsed)/.6) or 0
  pivot(object,cf*CFrame.new(0,-amplitude*amount,0))
 elseif kind=="Rotate" then
  local axis=object:GetAttribute("Axis") or Vector3.zAxis
  local speed=object:GetAttribute("Speed") or 1.2
  pivot(object,cf*CFrame.fromAxisAngle(axis,active and elapsed*speed or 0))
 elseif kind=="Rockfall" then
  pivot(object,cf-Vector3.yAxis*(active and math.min(amplitude,elapsed*setting(object,"Speed")) or 0))
  for part,state in entry.parts do part.CanCollide=active and state.solid end
 elseif kind=="Chase" then
  if object:GetAttribute("TargetPlayers")==true then self:chasePlayers(entry,dt,physics,time,active)
  else self:chase(entry,dt,boats,physics,time,active) end
 elseif kind=="Ghost" then pivot(object,cf+Vector3.yAxis*(active and math.sin(elapsed*3)*3 or 0))
 elseif kind=="Wave" then pivot(object,cf+cf.RightVector*(active and math.sin(elapsed*2)*amplitude or 0)) end
 if not active or kind=="Gate" or kind=="Blackout" or kind=="Chase" then return end
 for boat in boats do
  local delta=boat.hull.Position-entry.root.Position
  if delta.Magnitude>setting(object,"Radius") or not self:canHit(boat,physics,time) then continue end
  local strength=setting(object,"Strength")
  local velocity,spin=Vector3.zero,Vector3.zero
  if kind=="Whirlpool" then
   local horizontal=delta*Vector3.new(1,0,1)
   local direction=horizontal.Magnitude>.01 and horizontal.Unit or cf.RightVector
   velocity=(direction:Cross(Vector3.yAxis)-direction*.4)*strength;spin=Vector3.yAxis*.9
  elseif kind=="Rotate" then velocity=cf.RightVector*strength*.5;spin=Vector3.yAxis*.6
  elseif kind=="Jet" then velocity=cf.LookVector*strength+Vector3.yAxis*3;spin=cf.LookVector*.5
  elseif kind=="Wave" then velocity=cf.RightVector*strength+Vector3.yAxis*4;spin=cf.LookVector*.8
  elseif kind=="Rockfall" then velocity=cf.RightVector*strength;spin=Vector3.new(.8,0,.4)
  elseif kind=="Ghost" then velocity=-boat.hull.AssemblyLinearVelocity*.15;spin=Vector3.yAxis*.5
  elseif kind=="Drop" then velocity=cf.LookVector*strength+Vector3.yAxis*setting(object,"UpImpulse")
  else continue end
  self:hit(entry,boat,physics,time,{velocity=velocity,spin=spin})
 end
end
function Events:update(dt,boats,physics)
 if not self.enabled then return end
 self:updateLegacy(dt,boats,physics)
 local time=workspace:GetServerTimeNow()
 for _,entry in self.gimmicks do self:updateGimmick(entry,dt,boats,physics,time) end
 for boat in self.hits do if not boats[boat] then self.hits[boat]=nil end end
end
function Events:destroy()
 for _,entry in self.objects do
  entry.part.CFrame=entry.origin
  entry.part.CanCollide=entry.solid
  entry.part.Transparency=entry.alpha
  entry.part:SetAttribute("Warning",nil)
 end
 for _,entry in self.gimmicks do restore(entry) end
 table.clear(self.objects);table.clear(self.gimmicks);table.clear(self.hits)
end
return Events
