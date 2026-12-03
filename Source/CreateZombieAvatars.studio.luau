-- Native Roblox R15 avatars, authored once in Studio; no downloaded scripts or combat system.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode required")
local Route=require(game.ServerScriptService.PaddleRoute)
local Players=game:GetService("Players")
local description=Instance.new("HumanoidDescription")
description.HeadColor=Color3.fromRGB(113,145,100)
description.LeftArmColor=Color3.fromRGB(113,145,100)
description.RightArmColor=Color3.fromRGB(113,145,100)
description.TorsoColor=Color3.fromRGB(71,54,70)
description.LeftLegColor=Color3.fromRGB(50,57,52)
description.RightLegColor=Color3.fromRGB(50,57,52)
description.HeightScale=1.15;description.WidthScale=1.05;description.DepthScale=1.05
local template=Players:CreateHumanoidModelFromDescriptionAsync(description,Enum.HumanoidRigType.R15)
description:Destroy()
assert(template:FindFirstChild("HumanoidRootPart") and template:FindFirstChildOfClass("Humanoid"),"Avatar service did not return a complete R15 rig")
template.PrimaryPart=template.HumanoidRootPart
local humanoid=template:FindFirstChildOfClass("Humanoid")
humanoid.AutomaticScalingEnabled=false
humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
humanoid.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff
humanoid.BreakJointsOnDeath=false;humanoid.EvaluateStateMachine=false;humanoid.AutoRotate=false
-- These NPCs use the standard Motor6D R15 rig so authored reach/walk poses replicate
-- from the existing server controller. Player avatar rig settings are never changed.
for _,joint in template:GetDescendants() do
 if joint:IsA("AnimationConstraint") then
  local motor=Instance.new("Motor6D");motor.Name=joint.Name
  motor.Part0=joint.Part0;motor.Part1=joint.Part1;motor.C0=joint.C0;motor.C1=joint.C1
  motor.Parent=joint.Parent;joint:Destroy()
 elseif joint:IsA("BallSocketConstraint") then joint.Enabled=false end
end
for _,object in template:GetDescendants() do
 if object:IsA("LuaSourceContainer") then object:Destroy()
 elseif object:IsA("BasePart") then
  object.Anchored=object==template.PrimaryPart;object.CanCollide=false;object.CanTouch=false;object.CanQuery=false;object.Massless=true
 elseif object:IsA("Motor6D") and object.Name:find("Shoulder") then
  object.C0*=CFrame.Angles(math.rad(90),0,0)
 end
end
local sound=Instance.new("Sound");sound.Name="Footsteps";sound.SoundId="rbxassetid://127992015008072"
sound.Volume=.2;sound.RollOffMinDistance=12;sound.RollOffMaxDistance=105;sound.Parent=template.PrimaryPart
local backup=game.ServerStorage:FindFirstChild("FiveThemesBaseline")
assert(backup,"Create baseline backup before authoring avatar zombies")
local archive=backup:FindFirstChild("PreviousAvatarChaserProps")
if not archive then archive=Instance.new("Folder");archive.Name="PreviousAvatarChaserProps";archive.Parent=backup end
local function mummyAppearance(model)
 local colors=model:FindFirstChildOfClass("BodyColors")
 if colors then
  for _,property in {"HeadColor3","TorsoColor3","LeftArmColor3","RightArmColor3","LeftLegColor3","RightLegColor3"} do colors[property]=Color3.fromRGB(184,173,136) end
 end
 local limbs={}
 for _,p in model:GetDescendants() do
  if p:IsA("BasePart") and p~=model.PrimaryPart then p.Color=Color3.fromRGB(184,173,136);table.insert(limbs,p) end
 end
 for _,limb in limbs do
  for _,height in {-.25,.25} do
   local band=Instance.new("Part");band.Name="LinenBandage"
   band.Size=Vector3.new(limb.Size.X+.035,.12,limb.Size.Z+.035)
   band.CFrame=limb.CFrame*CFrame.new(0,limb.Size.Y*height,0)*CFrame.Angles(0,0,.06)
   band.Color=Color3.fromRGB(219,207,167);band.Material=Enum.Material.Fabric
   band.CanCollide=false;band.CanTouch=false;band.CanQuery=false;band.Massless=true;band.Parent=model
   local weld=Instance.new("WeldConstraint");weld.Part0=limb;weld.Part1=band;weld.Parent=band
  end
 end
end
for _,spec in {
 {map="HauntedMansion",name="ZombieAvatar",previous="ClingingZombie",locations={700,1450,2250,3100,3900,4700,5500,6400}},
 {map="EgyptianOasis",name="MummyAvatar",previous="WaterwayMummy",locations={1900,2700,3450,4200,5000,6100}},
} do
 local map=game.ServerStorage.Maps[spec.map];local folder=map.Gimmicks;local route=Route.new(map.RouteNodes)
 for _,old in folder:GetChildren() do
  if old.Name==spec.previous or old:GetAttribute("AvatarChaser") or old:GetAttribute("ZombieAvatar") then old.Parent=archive end
 end
 for i,d in spec.locations do
  local model=template:Clone();model.Name=string.format(spec.name.."%02d",i)
  if spec.name=="MummyAvatar" then mummyAppearance(model) end
  local side=i%2==0 and 1 or -1
  model:PivotTo(route:sample(d)*CFrame.new(side*34,2,0))
  for key,value in {Kind="Chase",AvatarChaser=true,TargetPlayers=true,AlwaysChase=true,EjectOnContact=true,
   Radius=90,LeashRadius=120,ChaseSeconds=8,WarningSeconds=1.2,RestSeconds=6,ContactRadius=4.5,
   Strength=12,ContactUpImpulse=8,HitCooldown=12,Speed=20,Period=24,Duration=8} do model:SetAttribute(key,value) end
  model:SetAttribute(spec.name,true)
  model.Parent=folder;task.wait()
 end
end
template:Destroy()
return "Native Roblox R15 chasers authored: 8 zombies and 6 mummies; previous props archived"
