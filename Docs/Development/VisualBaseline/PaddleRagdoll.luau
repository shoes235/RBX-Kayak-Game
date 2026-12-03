local config = require(game.ReplicatedStorage.PaddlePanic.PhysicsConfig)
local Ragdoll = {}
Ragdoll.__index = Ragdoll

function Ragdoll.new(character)
 local humanoid = character:FindFirstChildOfClass("Humanoid")
 local self = setmetatable({character=character, humanoid=humanoid, joints={}, animationJoints={}, parts={}, objects={}, active=false}, Ragdoll)
 self.requiresNeck = humanoid.RequiresNeck
 self.breakJoints = humanoid.BreakJointsOnDeath
 humanoid.RequiresNeck = false
 humanoid.BreakJointsOnDeath = false
 local body = {}
 for _,part in character:GetChildren() do
  if part:IsA("BasePart") then
   self.parts[part] = {collide=part.CanCollide, massless=part.Massless}
   table.insert(body,part)
  end
 end
 for i,a in body do
  for j=i+1,#body do
   local constraint=Instance.new("NoCollisionConstraint")
   constraint.Part0=a
   constraint.Part1=body[j]
   constraint.Enabled=false
   constraint.Parent=a
   table.insert(self.objects,constraint)
  end
 end
 for _,motor in character:GetDescendants() do
  if motor:IsA("AnimationConstraint") then
   if motor.Part0 and motor.Part1 and motor.Part0.Name~="HumanoidRootPart" and motor.Part1.Name~="HumanoidRootPart" then
    table.insert(self.animationJoints,{joint=motor,kinematic=motor.IsKinematic,torque=motor.MaxTorque})
   end
   continue
  end
  if not motor:IsA("Motor6D") or not motor.Part0 or not motor.Part1 then continue end
  if motor.Part0.Name=="HumanoidRootPart" or motor.Part1.Name=="HumanoidRootPart" then continue end
  local a=Instance.new("Attachment")
  a.Name="RagdollAttachment"
  a.CFrame=motor.C0
  a.Parent=motor.Part0
  local b=Instance.new("Attachment")
  b.Name="RagdollAttachment"
  b.CFrame=motor.C1
  b.Parent=motor.Part1
  local socket=Instance.new("BallSocketConstraint")
  socket.Name="RagdollJoint"
  socket.Attachment0=a
  socket.Attachment1=b
  socket.LimitsEnabled=true
  socket.UpperAngle=config.JointAngle
  socket.TwistLimitsEnabled=true
  socket.TwistLowerAngle=-config.JointTwist
  socket.TwistUpperAngle=config.JointTwist
  socket.Enabled=false
  socket.Parent=motor.Parent
  table.insert(self.joints,{motor=motor,socket=socket,enabled=motor.Enabled})
  table.insert(self.objects,a)
  table.insert(self.objects,b)
  table.insert(self.objects,socket)
 end
 return self
end

function Ragdoll:setEnabled(enabled)
 if self.active==enabled then return end
 self.active=enabled
 local humanoid=self.humanoid
 if enabled then
  self.autoRotate=humanoid.AutoRotate
  self.platformStand=humanoid.PlatformStand
 end
 humanoid.AutoRotate=not enabled and self.autoRotate
 humanoid.PlatformStand=enabled or self.platformStand
 for _,object in self.objects do
  if object:IsA("NoCollisionConstraint") then object.Enabled=enabled end
 end
 for part,original in self.parts do
  part.CanCollide=enabled and part.Name~="HumanoidRootPart" or original.collide
  part.Massless=not enabled and original.massless
 end
 for _,joint in self.joints do
  joint.socket.Enabled=enabled
  joint.motor.Enabled=not enabled and joint.enabled
 end
 for _,entry in self.animationJoints do
  entry.joint.IsKinematic=not enabled and entry.kinematic
  entry.joint.MaxTorque=enabled and 0 or entry.torque
 end
 if humanoid.Health>0 then
  humanoid:ChangeState(enabled and Enum.HumanoidStateType.Physics or Enum.HumanoidStateType.GettingUp)
 end
end

function Ragdoll:destroy()
 self:setEnabled(false)
 for _,object in self.objects do object:Destroy() end
 self.humanoid.RequiresNeck=self.requiresNeck
 self.humanoid.BreakJointsOnDeath=self.breakJoints
end
return Ragdoll


