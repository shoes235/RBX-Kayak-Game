local Playback=require(script.Parent.PaddleAnimationPlayback)
local Pose=require(script.Parent.PaddleAnimationPose)
local Definitions=require(script.Parent.PaddleAnimationData)
local R6Grip=require(script.Parent.PaddleR6Grip)
local Preview={}
Preview.__index=Preview

function Preview.new(world,rig,paddle,animations,config,id)
 local model=rig:Clone()
 for _,v in model:GetDescendants() do
  if v:IsA("LuaSourceContainer") or v:IsA("Tool") or v.Name=="EquippedPaddle" then v:Destroy()
  elseif v:IsA("BasePart") then v.Anchored=v.Name=="HumanoidRootPart";v.CanCollide=false;v.CanTouch=false;v.CanQuery=false end
 end
 local root=model:FindFirstChild("HumanoidRootPart")
 local humanoid=model:FindFirstChildOfClass("Humanoid")
 local animator=humanoid and humanoid:FindFirstChildOfClass("Animator")
 if not root or not animator then model:Destroy();return nil end
 model:PivotTo(CFrame.identity);model.Parent=world
 humanoid.AutoRotate=false
 local gear=paddle:Clone();gear.Name="PreviewPaddle"
 for _,v in gear:GetDescendants() do
  if v:IsA("LuaSourceContainer") then v:Destroy()
  elseif v:IsA("BasePart") then v.Anchored=false;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false;v.Massless=true end
 end
 gear:PivotTo(root.CFrame*config.IdleOffset);gear.Parent=model
 local motor=Instance.new("Motor6D");motor.Name="PaddleGrip";motor.Part0=root;motor.Part1=gear.Shaft
 motor.C0=config.IdleOffset;motor.Parent=gear.Shaft
 for _,side in {"Left","Right"} do
  local hand=model:FindFirstChild(side.."Hand");local arm=model:FindFirstChild(side.."UpperArm")
  local target=gear.Shaft:FindFirstChild(side.."Grip")
  if hand and arm and target then
   local ik=Instance.new("IKControl");ik.Type=Enum.IKControlType.Position
   ik.ChainRoot=arm;ik.EndEffector=hand;ik.Target=target;ik.SmoothTime=.035;ik.Priority=10;ik.Parent=humanoid
  end
 end
 local playback=Playback.new(animator,humanoid.RigType.Name,animations,config);playback:setItem(id)
 return setmetatable({model=model,motor=motor,playback=playback,config=config,elapsed=0,step=-1,nextStroke=0,pose=config.IdleOffset},Preview)
end

function Preview:update(dt,visible)
 if not visible then self.playback:stop();self.step=-1;self.elapsed=0;self.nextStroke=0;return end
 local config=self.config
 self.elapsed+=dt
 if self.elapsed>=self.nextStroke then
  self.step+=1
  local side=self.step%2==0 and "Left" or "Right"
  local _,id,duration=self.playback:stroke(side)
  self.strokeStart=self.elapsed
  self.nextStroke=self.elapsed+(config.PreviewStrokeInterval or duration or config.StrokeDuration)
  local item=id and Definitions.ById[id]
  self.clipDriven=item and item.IncludesPaddleJoint
  self.model.PreviewPaddle:SetAttribute("HandsOnly",item and item.HandsOnly or false)
  local hidden=item and item.HidePaddle or false
  for _,part in self.model.PreviewPaddle:GetDescendants() do
   if part:IsA("BasePart") then part.LocalTransparencyModifier=hidden and 1 or 0 end
  end
 end
 if self.clipDriven then
  self.motor.C0=config.IdleOffset;self.pose=config.IdleOffset
  R6Grip.apply(self.model,self.model.PreviewPaddle);return
 end
 local target=Pose.target(config,self.step%2==0 and -1 or 1,self.elapsed-(self.strokeStart or 0))
 self.pose=self.pose:Lerp(target,1-math.exp(-config.PoseResponse*math.min(dt,.1)))
 self.motor.C0=self.pose
 R6Grip.apply(self.model,self.model.PreviewPaddle)
end

function Preview:destroy()
 self.playback:destroy();self.model:Destroy()
end
return Preview
