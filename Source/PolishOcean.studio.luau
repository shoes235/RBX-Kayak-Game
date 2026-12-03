-- Edit-time polish requested for Lost Ocean: wider open sea, readable daylight and a sea-serpent silhouette.
-- Existing route width, checkpoint bounds, WaterLevels and the creature PrimaryPart are preserved.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode required")
local map=game.ServerStorage.Maps:FindFirstChild("LostOcean")
assert(map,"LostOcean must be authored first")
local Route=require(game.ServerScriptService.PaddleRoute)
local route=Route.new(map.RouteNodes)
local V,C=Vector3.new,Color3.fromRGB
local widened=0
for _,p in map:GetChildren() do
 if p:IsA("BasePart") and (p.Name=="River" or p.Name=="WaterSegment") then
  local d=route:nearest(p.Position).along
  local width=d>=4500 and d<=5600 and 300 or 900
  p.Size=V(width,p.Size.Y,p.Size.Z)
  widened+=1
  if widened%20==0 then task.wait() end
 end
end
map.LightingSettings:SetAttribute("ClockTime",16.8)
map.LightingSettings:SetAttribute("FogEnd",2200)
map.LightingSettings:SetAttribute("Ambient",C(110,125,145))
local creature=map.Gimmicks:FindFirstChild("DeepwaterLeviathan")
assert(creature and creature:IsA("Model") and creature.PrimaryPart,"Missing leviathan PrimaryPart")
local body=creature.PrimaryPart
local origin=body.CFrame
body.Size=V(28,20,68);body.Shape=Enum.PartType.Ball;body.Material=Enum.Material.Slate;body.Color=C(31,62,72)
local head=creature:FindFirstChild("Head")
assert(head and head:IsA("Part"),"Missing leviathan head")
head.Size=V(22,15,31);head.Shape=Enum.PartType.Ball;head.Material=Enum.Material.Slate;head.Color=C(39,76,83)
head.CFrame=origin*CFrame.new(0,5,-41)
local arms,legs,eyes={},{},{}
for _,p in creature:GetChildren() do
 if p:IsA("BasePart") then
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  if p.Name=="Arm" then table.insert(arms,p)
  elseif p.Name=="Leg" then table.insert(legs,p)
  elseif p.Name=="Eye" then table.insert(eyes,p) end
 end
end
for i,p in arms do
 local side=i==1 and -1 or 1
 p.Name="PectoralFin"..i;p.Shape=Enum.PartType.Ball;p.Size=V(31,3,21)
 p.CFrame=origin*CFrame.new(side*22,0,-9)*CFrame.Angles(0,side*.3,side*.18)
 p.Material=Enum.Material.Slate;p.Color=C(43,84,92)
end
for i,p in legs do
 local side=i==1 and -1 or 1
 p.Name="TailFluke"..i;p.Shape=Enum.PartType.Ball;p.Size=V(25,3,18)
 p.CFrame=origin*CFrame.new(side*9,-2,81)*CFrame.Angles(0,-side*.5,side*.12)
 p.Material=Enum.Material.Slate;p.Color=C(39,76,85)
end
for i,p in eyes do
 local side=i==1 and -1 or 1
 p.Size=V(2.5,2,2);p.Shape=Enum.PartType.Ball
 p.CFrame=origin*CFrame.new(side*9,8,-49);p.Color=C(185,224,133);p.Material=Enum.Material.Neon
end
local function part(parent,name,size,cf,color,material,wedge)
 local p=parent:FindFirstChild(name)
 if not p then p=Instance.new(wedge and "WedgePart" or "Part");p.Name=name;p.Parent=parent end
 p.Size=size;p.CFrame=cf;p.Color=color;p.Material=Enum.Material[material]
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 if not wedge then p.Shape=Enum.PartType.Ball end
 return p
end
for i=1,3 do
 part(creature,"SerpentTailSegment"..i,V(24-i*4,17-i*3,29),origin*CFrame.new(math.sin(i*.8)*4,-i*.6,26+i*15),C(30+i*3,60+i*3,71+i*3),"Slate")
 part(creature,"DorsalFin"..i,V(3,14-i*2,19),origin*CFrame.new(0,13-i,(-2+i)*22)*CFrame.Angles(0,math.pi,0),C(48,91,98),"Slate",true)
end
-- A tall navigational sea stack and ship ribs make the wreck district visible across the expanded water.
local landmarks=map.Scenery:FindFirstChild("OceanLandmarks")
if not landmarks then landmarks=Instance.new("Folder");landmarks.Name="OceanLandmarks";landmarks.Parent=map.Scenery end
local wreckFrame=route:sample(3300)
part(landmarks,"WreckDistrictSeaStack",V(70,120,85),wreckFrame*CFrame.new(-245,29,0),C(68,87,94),"Rock")
part(landmarks,"SeaStackCrown",V(50,22,53),wreckFrame*CFrame.new(-240,87,0),C(85,112,85),"Grass")
part(landmarks,"SeaStackShoulder",V(65,66,85),wreckFrame*CFrame.new(-210,4,30),C(75,96,102),"Rock",true)
local wreck=wreckFrame*CFrame.new(110,0,0)*CFrame.Angles(0,.3,.2)
for i=1,3 do
 for _,side in {-1,1} do
  part(landmarks,"BrokenShipBow"..i.."_"..side,V(5,32-i*4,7),wreck*CFrame.new(side*(20-i*3),20,-45-i*12)*CFrame.Angles(-.2,0,-side*.25),C(104,77,50),"Wood",true)
 end
end
creature:SetAttribute("OceanPolishVersion",1)
map:SetAttribute("OceanPolishVersion",1)
return "LostOcean polished: "..widened.." water strips; 900-stud exterior / 300-stud cave; lighting, serpent and wreck landmarks"
