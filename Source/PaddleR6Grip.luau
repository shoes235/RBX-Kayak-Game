-- Preserve both hand contacts while Animator crossfades independently authored joints.
local Grip={}
function Grip.apply(character,gear)
 local torso=character:FindFirstChild("Torso")
 local root=character:FindFirstChild("HumanoidRootPart")
 local shaft=gear:FindFirstChild("Shaft")
 local rootJoint=root and root:FindFirstChild("RootJoint")
 local paddleJoint=shaft and shaft:FindFirstChild("PaddleGrip")
 if not torso or not rootJoint or not paddleJoint then return end
 local torsoFrame=root.CFrame*rootJoint.C0*rootJoint.Transform*rootJoint.C1:Inverse()
 -- R6 hips are children of Torso. Counter its cosmetic motion to hold the seated legs still.
 for _,side in {"Left","Right"} do
  local hip=torso:FindFirstChild(side.." Hip")
  if hip then
   local sign=side=="Left" and -1 or 1
   local leg=root.CFrame*CFrame.new(sign*.5,-1.15,-.9)*CFrame.Angles(math.rad(-80),0,math.rad(sign*4))
   hip.Transform=hip.C0:Inverse()*torsoFrame:Inverse()*leg*hip.C1
  end
 end
 if gear:GetAttribute("HandsOnly") then return end
 local paddleFrame=root.CFrame*paddleJoint.C0*paddleJoint.Transform*paddleJoint.C1:Inverse()
 for _,side in {"Left","Right"} do
  local joint=torso:FindFirstChild(side.." Shoulder")
  local grip=shaft:FindFirstChild(side.."Grip")
  if joint and grip and joint.Part1 then
   local sign=side=="Left" and -1 or 1
   local target=paddleFrame:PointToWorldSpace(grip.Position)
   local shoulder=torsoFrame:PointToWorldSpace(Vector3.new(sign*(torso.Size.X/2+joint.Part1.Size.X/2),torso.Size.Y*.325,0))
   local offset=shoulder-target
   if offset.Magnitude<.001 then continue end
   local up=offset.Unit
   local back=math.abs(up.Z)>.98 and Vector3.xAxis or Vector3.zAxis
   local right=up:Cross(back).Unit;back=right:Cross(up).Unit
   local arm=CFrame.fromMatrix(target+up*(joint.Part1.Size.Y/2),right,up,back)
   joint.Transform=joint.C0:Inverse()*torsoFrame:Inverse()*arm*joint.C1
  end
 end
end
return Grip
