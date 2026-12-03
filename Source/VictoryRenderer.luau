local Sequences=require(script.Parent.VictorySequences)
local Config=require(script.Parent.VictoryConfig)
local Emotes=require(script.Parent.VictoryEmoteData)
local Renderer={}
Renderer.__index=Renderer
local function clean(model)
 for _,v in model:GetDescendants() do
  if v:IsA("LuaSourceContainer") or v:IsA("Tool") then v:Destroy()
  elseif v:IsA("BasePart") then v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false;v.CollisionGroup=Config.CollisionGroup end
 end
end
function Renderer.new(parent,templates,assets,origin,viewport)
 local self=setmetatable({actors={},assets=assets,origin=origin,viewport=viewport,destroyed=false},Renderer)
 self.folder=Instance.new("Folder");self.folder.Name="VictoryPresentation";self.folder.Parent=parent
 for i,template in templates do
  local model=template:Clone();clean(model);model.Parent=self.folder
  local h=model:FindFirstChildOfClass("Humanoid");assert(h and h.RigType==Enum.HumanoidRigType.R6,"Victory renderer requires an R6 presentation rig")
  h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;h.RequiresNeck=false;h.BreakJointsOnDeath=false;h.AutoRotate=false
  local actor={model=model,root=model.HumanoidRootPart,humanoid=h,joints={},welds={},props={},index=i,offset=#templates==1 and 0 or (i==1 and -2 or 2)}
  for _,m in model:GetDescendants() do
   if m:IsA("Motor6D") and m.Part0 and m.Part1 then
    local c0,c1=m.C0,m.C1
    if m.Name=="Left Shoulder" or m.Name=="Right Shoulder" then
     local side=m.Name=="Right Shoulder" and 1 or -1
     c0=CFrame.new(side*(m.Part0.Size.X/2+m.Part1.Size.X/2+Config.ShoulderExtraWidth),c0.Y,c0.Z)*c0.Rotation
     c1=CFrame.new(0,c1.Y,c1.Z)*c1.Rotation
    end
    table.insert(actor.joints,{motor=m,c0=c0,c1=c1})
   elseif m:IsA("Weld") and m.Part0 and m.Part1 then
    table.insert(actor.welds,m)
   end
  end
  table.insert(self.actors,actor)
 end
 return self
end
function Renderer:prop(actor,name,cf)
 local prop=actor.props[name]
 if not cf then if prop then prop:Destroy();actor.props[name]=nil end;return end
 if not prop then
  local template=self.assets and self.assets:FindFirstChild(name)
  if not template or not template:IsA("Model") then return end
  prop=template:Clone();clean(prop);prop.Parent=self.folder;actor.props[name]=prop
 end
 prop:PivotTo(actor.base*cf)
end
function Renderer:ragdoll(actor)
 if actor.ragdoll then return end
 actor.ragdoll=true
 local body={}
 for _,p in actor.model:GetChildren() do if p:IsA("BasePart") then table.insert(body,p) end end
 for i,a in body do for j=i+1,#body do local n=Instance.new("NoCollisionConstraint");n.Part0=a;n.Part1=body[j];n.Parent=a end end
 for _,j in actor.joints do
  local m=j.motor
  if m.Part0~=actor.root and m.Part1~=actor.root then
   local a=Instance.new("Attachment");a.CFrame=m.Part0.CFrame:ToObjectSpace(m.Part1.CFrame*j.c1);a.Parent=m.Part0
   local b=Instance.new("Attachment");b.CFrame=j.c1;b.Parent=m.Part1
   local socket=Instance.new("BallSocketConstraint");socket.Attachment0=a;socket.Attachment1=b;socket.LimitsEnabled=true;socket.UpperAngle=70;socket.TwistLimitsEnabled=true;socket.TwistLowerAngle=-60;socket.TwistUpperAngle=60;socket.Parent=m.Part0
   m.Enabled=false
  end
 end
 actor.humanoid.PlatformStand=true;actor.humanoid:ChangeState(Enum.HumanoidStateType.Physics)
 for _,p in actor.model:GetDescendants() do if p:IsA("BasePart") then p.Anchored=false;p.CanCollide=p.Parent==actor.model and p~=actor.root;p.Massless=p.Parent~=actor.model end end
 for _,p in body do p.AssemblyLinearVelocity=self.origin:VectorToWorldSpace(Config.LaunchVelocity);p.AssemblyAngularVelocity=self.origin:VectorToWorldSpace(Config.LaunchSpin) end
end
function Renderer.newAnimation(parent,templates,animation,origin)
 assert(animation and animation:IsA("Animation") and animation:GetAttribute("Approved")==true,"Approved victory animation required")
 local self=setmetatable({actors={},tracks={},animated=true,destroyed=false},Renderer)
 self.folder=Instance.new("Folder");self.folder.Name="VictoryPresentation";self.folder.Parent=parent
 for i,template in templates do
  local model=template:Clone();clean(model);model.Parent=self.folder
  local root=model.HumanoidRootPart
  local h=model:FindFirstChildOfClass("Humanoid")
  h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;h.AutoRotate=false
  for _,p in model:GetDescendants() do if p:IsA("BasePart") then p.Anchored=p==root end end
  local offset=#templates==1 and 0 or (i==1 and -2 or 2)
  model:PivotTo(origin*CFrame.new(offset,h.HipHeight+root.Size.Y/2,0))
  local animator=h:FindFirstChildOfClass("Animator") or Instance.new("Animator",h)
  local track=animator:LoadAnimation(animation);track.Priority=Enum.AnimationPriority.Action4;track.Looped=false;track:Play(0,1,0)
  table.insert(self.tracks,track);table.insert(self.actors,{model=model,root=root})
 end
 return self
end
function Renderer:update(id,t)
 if self.destroyed then return end
 if self.animated then
  for _,track in self.tracks do if track.Length>0 then track.TimePosition=math.clamp(t,0,math.max(0,track.Length-.01)) end end
  return
 end
 if self.viewport and self.lastTime and t<self.lastTime then
  for _,actor in self.actors do actor.tumbleAt=nil;actor.burst=nil;if actor.burstModel then actor.burstModel:Destroy();actor.burstModel=nil end end
 end
 self.lastTime=t
 if self.sequenceId~=id then
  self.sequenceId=id
  local item=Emotes.ById[id]
  if item and item.SFXId~="" and not self.viewport then
   local sound=Instance.new("Sound");sound.SoundId=item.SFXId;sound.Volume=.5;sound.Parent=self.folder;sound:Play()
  end
 end
 for i,actor in self.actors do
  local p=Sequences.sample(id,t,i)
  if actor.ragdoll then continue end
  local rootPose=self.fixedOrientation and CFrame.new(p.Root.Position) or p.Root
  actor.base=self.origin*CFrame.new(actor.offset,3,0)*rootPose
  actor.root.CFrame=actor.base
  -- R6 joint trees are shallow; repeated passes make ordering independent of GetDescendants.
  for _=1,3 do for _,j in actor.joints do
   local rotation=p.Joints[j.motor.Name] or CFrame.identity
   local c0=CFrame.new(j.c0.Position)*rotation*j.c0.Rotation
   j.motor.C0=c0;j.motor.C1=j.c1
   j.motor.Part1.CFrame=j.motor.Part0.CFrame*c0*j.c1:Inverse()
  end end
  for _,w in actor.welds do w.Part1.CFrame=w.Part0.CFrame*w.C0*w.C1:Inverse() end
  for _,name in {"Paddle","Kayak"} do self:prop(actor,name,p.Props[name]) end
  self:prop(actor,"Water",p.Water and CFrame.new(0,(p.WaterHeight or 0)-2,0)*CFrame.Angles(0,math.rad(p.WaterSpin or t*40),0) or nil)
  self:prop(actor,"Thumb",p.Thumb and actor.base:ToObjectSpace(actor.model["Right Arm"].CFrame)*CFrame.new(0,-.9,0) or nil)
  local faces=self.assets and self.assets:FindFirstChild("Faces")
  local face=faces and faces:FindFirstChild(p.Face)
  local decal=actor.model.Head:FindFirstChildWhichIsA("Decal")
  if face and face:IsA("Decal") and decal then decal.Texture=face.Texture end
  if p.Burst and not actor.burst then
   actor.burst=true
   local template=self.assets and self.assets:FindFirstChild("Burst")
   if template then local effect=template:Clone();effect:PivotTo(actor.base);effect.Parent=self.folder;actor.burstModel=effect;for _,e in effect:GetDescendants() do if e:IsA("ParticleEmitter") then e:Emit(e:GetAttribute("Count") or 12) end end end
  end
  -- Physical ragdoll runs only in the isolated world. Viewport previews use a deterministic tumble.
  if p.Ragdoll then
   if self.viewport then
    actor.tumbleAt=actor.tumbleAt or t
    local d=t-actor.tumbleAt
    local y=math.max(0,10*d-10*d*d)
    actor.model:PivotTo(self.origin*CFrame.new(actor.offset,y,math.min(d*5,7))*(self.fixedOrientation and CFrame.identity or CFrame.Angles(-d*6,0,0)))
   else self:ragdoll(actor) end
  end
 end
end
function Renderer:destroy()
 if self.destroyed then return end
 self.destroyed=true
 for _,track in self.tracks or {} do track:Stop(0);track:Destroy() end
 self.folder:Destroy();table.clear(self.actors)
end
return Renderer
