-- One-time edit-mode conversion. Existing themes are retained and old models archived.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local storage=game.ServerStorage
assert(not storage:FindFirstChild("StraightMapArchive"),"Curved maps already authored")
local archive=Instance.new("Folder");archive.Name="StraightMapArchive";archive.Parent=storage
local layouts={
 TropicalIsland={{0,0},{0,-1100},{900,-2000},{2100,-2000},{3000,-2900},{3000,-4000},{2000,-5000},{700,-5000},{0,-5900}},
 RapidCanyon={{0,0},{0,-1000},{1100,-2100},{100,-3100},{1200,-4200},{2400,-4200},{2400,-3100},{3500,-3100},{3500,-5000}},
 FrozenOcean={{0,0},{0,-1100},{-1100,-2100},{-2300,-2100},{-3300,-3100},{-3300,-4500},{-2100,-5500},{-700,-5500},{400,-6500}},
 FloodedCity={{0,0},{0,-1300},{1300,-1300},{1300,-2600},{-400,-2600},{-400,-3900},{1300,-3900},{1300,-5400}},
 PirateBay={{0,0},{0,-1500},{1200,-2500},{2700,-2500},{3700,-1500},{3700,-300},{4900,-300},{4900,-2000},{4000,-3100}},
 StormySea={{0,0},{0,-1000},{1300,-2300},{2600,-1000},{3900,-2300},{5200,-1000},{6500,-2300},{6500,-3800}},
 VolcanicIsland={{0,0},{0,-1600},{1400,-1600},{1400,-400},{2800,-400},{2800,-1800},{4300,-1800},{4300,-3400},{3000,-4700}},
}
local function part(parent,name,size,cf,color,solid)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 p.Anchored=true;p.CanCollide=solid;p.CanTouch=solid;p.Material=Enum.Material.SmoothPlastic;p.Parent=parent
 return p
end
local function rounded(layout)
 local controls={}
 for _,p in layout do table.insert(controls,Vector3.new(p[1],9,p[2]+50)) end
 local points={controls[1]}
 for i=2,#controls-1 do
  local a,c,b=controls[i-1],controls[i],controls[i+1]
  local incoming,outgoing=(c-a).Unit,(b-c).Unit
  local trim=math.min(340,(c-a).Magnitude*.3,(b-c).Magnitude*.3)
  local enter,leave=c-incoming*trim,c+outgoing*trim
  table.insert(points,enter)
  for n=1,10 do
   local t=n/10
   table.insert(points,enter*(1-t)^2+c*2*(1-t)*t+leave*t^2)
  end
 end
 table.insert(points,controls[#controls])
 local total=0;for i=2,#points do total+=(points[i]-points[i-1]).Magnitude end
 local scale=7600/total
 local refined={}
 for i=1,#points-1 do
  local a=controls[1]+(points[i]-controls[1])*scale
  local b=controls[1]+(points[i+1]-controls[1])*scale
  local steps=math.ceil((b-a).Magnitude/110)
  for n=0,steps-1 do table.insert(refined,a:Lerp(b,n/steps)) end
 end
 table.insert(refined,controls[1]+(points[#points]-controls[1])*scale)
 return refined
end
local Route=require(game.ServerScriptService.PaddleRoute)
for _,old in storage.Maps:GetChildren() do
 local map=old:Clone()
 local waterColor=map.River.Color
 local landColor=map.Scenery.RouteIsland.Color
 local oldStart=map.Start.Position.Z
 local nodes=Instance.new("Folder");nodes.Name="RouteNodes";nodes.Parent=map
 for i,p in rounded(layouts[map.Name]) do
  local node=part(nodes,string.format("Node%03d",i),Vector3.one,CFrame.new(p),waterColor,false)
  node.Transparency=1;node.CanQuery=false;node:SetAttribute("Order",i)
 end
 local route=Route.new(nodes)
 local oldLength=oldStart+map:GetAttribute("Length")
 local function frame(z) return route:sample(math.clamp((oldStart-z)/oldLength,0,1)*route.length) end
 local remove={}
 for _,p in map:GetDescendants() do
  if not p:IsA("BasePart") or p.Parent==nodes then continue end
  if p.Name=="River" or p.Name=="WaterSegment" or p.Name=="Riverbed" or p.Name=="Shore" then
   table.insert(remove,p)
  else
   local original=p.CFrame
   local f=frame(p.Position.Z)
   p.CFrame=f*CFrame.new(p.Position.X,p.Position.Y-9,0)*original.Rotation
   if p.Parent==map.Currents then p:SetAttribute("Velocity",f:VectorToWorldSpace(p:GetAttribute("Velocity"))) end
  end
 end
 for _,p in remove do p:Destroy() end
 local minX,maxX,minZ,maxZ=math.huge,-math.huge,math.huge,-math.huge
 for i,segment in route.segments do
  local a,b=segment.a,segment.b
  local cf=CFrame.lookAt((a+b)/2,(a+b)/2+segment.direction)
  local water=part(map,i==1 and "River" or "WaterSegment",Vector3.new(252,2,segment.length+12),cf*CFrame.new(0,-2,0),waterColor,false)
  water.Transparency=.18;water.CanQuery=false
  part(map.Scenery,"Riverbed",Vector3.new(280,2,segment.length+18),cf*CFrame.new(0,-18,0),landColor,true)
  local before=route.segments[math.max(1,i-1)].direction
  local after=route.segments[math.min(#route.segments,i+1)].direction
  local rightA=(before+segment.direction).Unit:Cross(Vector3.yAxis)
  local rightB=(after+segment.direction).Unit:Cross(Vector3.yAxis)
  for _,side in {-1,1} do
   local pa=a+rightA*side*134;local pb=b+rightB*side*134
   local bank=part(map.Scenery,"Shore",Vector3.new(16,14,(pb-pa).Magnitude+12),CFrame.lookAt((pa+pb)/2,pb)*CFrame.new(0,-1,0),landColor,true)
  end
  minX=math.min(minX,a.X,b.X);maxX=math.max(maxX,a.X,b.X)
  minZ=math.min(minZ,a.Z,b.Z);maxZ=math.max(maxZ,a.Z,b.Z)
 end
 -- Gates around every corner prevent cutting between parallel legs.
 for _,p in map.Checkpoints:GetChildren() do p:Destroy() end
 local order=0
 local lastGate=0
 for i,segment in route.segments do
  local nextSegment=route.segments[i+1]
  local turning=nextSegment and segment.direction:Dot(nextSegment.direction)<.9995
  local distance=segment.start+segment.length
  local clear=true
  for _,obstacle in map.MovingObstacles:GetChildren() do
   if (obstacle.Position-segment.b).Magnitude<75 then clear=false;break end
  end
  if i==#route.segments or (clear and distance-lastGate>=260 and (turning or distance-lastGate>=360)) then
   order+=1
   lastGate=distance
   local f=route:sample(segment.start+segment.length)
   local gate=part(map.Checkpoints,i==#route.segments and "Finish" or "Gate"..order,Vector3.new(246,32,2),f*CFrame.new(0,7,0),waterColor,false)
   gate.Transparency=1;gate.CanQuery=false;gate:SetAttribute("Order",order)
  end
 end
 map.Start.CFrame=route:sample(0)
 -- Keep the turning basin open; retain theme props on the outer shore.
 for _,p in map.Scenery:GetChildren() do
  if p:IsA("BasePart") and p.Name~="Shore" and p.Name~="Riverbed" and p.Name~="GatePost"
   and p.Name~="CheckpointArch" and p.Name~="FinishArch" then
   local near=route:nearest(p.Position)
   local before=route:sample(near.along-220).LookVector
   local after=route:sample(near.along+220).LookVector
   if before:Dot(after)<.99 and near.distance<120 then
    local cf=route:sample(near.along)
    local x=cf:PointToObjectSpace(p.Position).X
    p.CFrame+=cf.RightVector*(x>=0 and 160 or -160)
   end
  end
 end
 map:SetAttribute("RouteVersion",2);map:SetAttribute("ChannelWidth",252)
 map:SetAttribute("BoundsX",math.max(math.abs(minX),math.abs(maxX))+180)
 map:SetAttribute("BoundsMinZ",minZ-180);map:SetAttribute("BoundsMaxZ",maxZ+180)
 map:SetAttribute("CurrentSpeed",old:GetAttribute("Current").Magnitude)
 map:SetAttribute("Length",route.length)
 old.Parent=archive;map.Parent=storage.Maps
 task.wait()
end
return "Seven curved courses authored; straight models archived"
