-- Apply after CourseLandmarks and CourseVistas. BlockMesh changes how a collision
-- wall renders, leaving its original CFrame, physical size and query flags intact.
local profiles={
 RapidCanyon={"Mesa","Sandstone","9F715D","B58D75","D7AA81",145},
 WildRiver={"Forest","Grass","697B66","709280","547969",95},
 TropicalIsland={"Island","Sand","CEBC94","87AAA1","6E9A81",68},
 PirateBay={"Island","Rock","697E79","90A69E","648F80",83},
 StormySea={"Sea","Slate","526B7D","718699","8197A2",59},
 LostOcean={"Sea","Slate","47667B","6A8396","8395A5",76},
 VolcanicIsland={"Caldera","Basalt","6F5D63","897177","A28174",143},
 FrozenOcean={"Ice","Glacier","8EB7C6","A7C6D8","CFDEEB",93},
 FloodedCity={"City","Concrete","748590","8498A7","A1B2BD",106},
 EgyptianOasis={"Dune","Sand","C8AE83","C9AA80","DBC195",86},
 HauntedMansion={"Manor","Brick","726575","817782","A18B91",37},
 Sewer={"Tunnel","Concrete","647675","727F7A","87958D",31},
}

return function(map)
 local t=assert(profiles[map.Name],map.Name)
 local kind,mat=t[1],Enum.Material[t[2]]
 local nodes=map.RouteNodes:GetChildren()
 table.sort(nodes,function(a,b) return a.Name<b.Name end)
 local width=map:GetAttribute("ChannelWidth")
 local out=map:FindFirstChild("CourseSkyline")
 if out then out:ClearAllChildren() else out=Instance.new("Folder");out.Name="CourseSkyline";out.Parent=map end
 local count=0
 local function make(name,size,cf,col,material,shape)
  local p=Instance.new(if shape=="Wedge" then "WedgePart" else "Part")

  p.Name=name;p.Size=size;p.CFrame=cf;p.Material=material;p.Color=Color3.fromHex(col)
  p.Anchored=true;p.CanTouch=false;p.CanQuery=false;p.CanCollide=false;p.CastShadow=false
  p:SetAttribute("KeepRaceBackdrop",true);p.Parent=out;count+=1
 end
 -- Remove tall art wedges formerly used to feather specific holes in the old screens.
 local landmarks=map:FindFirstChild("CourseLandmarks")
 if landmarks then
  for _,p in landmarks:GetDescendants() do
   if p:IsA("BasePart") and (p.Name=="Descending ridge" or p.Name=="Weathered ridge crest" or p.Name=="OpeningCut") then p.Transparency=1 end
  end
 end
 local openings={}
 if landmarks then
  for _,model in landmarks:GetChildren() do
   if model:IsA("Model") and (model.Name=="Distant silhouette" or table.find({"mill","pavilion","trestle","altar"},model.Name) or model==landmarks:FindFirstChildWhichIsA("Model")) then
    local center,size=model:GetBoundingBox()
    table.insert(openings,{center.Position,math.max(40,size.Magnitude*.55)})
   end
  end
 end
 local indoor=kind=="Manor" or kind=="Tunnel"
 if indoor then
  for _,p in map.Scenery:GetDescendants() do
   if p:IsA("BasePart") and (p.Name=="ManorWall" or p.Name=="ManorCeiling" or p.Name=="CeilingCrossbeam" or p.Name=="TunnelCeiling") then
    p:SetAttribute("KeepRaceBackdrop",true)
    if p:GetAttribute("SkylineBaseColor")==nil then p:SetAttribute("SkylineBaseColor",p.Color) end
    p.Color=p:GetAttribute("SkylineBaseColor"):Lerp(Color3.fromHex(t[5]),.22)
   end
  end
 end
 local waterLevels={}
 for _,surface in map:GetChildren() do
  if surface:IsA("BasePart") and (surface.Name=="River" or surface.Name=="WaterSegment") then
   table.insert(waterLevels,surface)
  end
 end
 local function waterTop(point)
  local top
  for _,surface in waterLevels do
   local rel=surface.CFrame:PointToObjectSpace(point)
   if math.abs(rel.X)<=surface.Size.X/2 and math.abs(rel.Z)<=surface.Size.Z/2 then
    top=math.max(top or -math.huge,surface:GetAttribute("WaterTop") or 8)
   end
  end
  return top or 8
 end
 local screens=map.TrackSideScreens
 for _,p in screens:GetChildren() do
  if not p:IsA("BasePart") or p.Name~="SideWall" then continue end
  local index,min=1,math.huge
  for i,n in nodes do
   local delta=(n.Position-p.Position)*Vector3.new(1,0,1)
   if delta.Magnitude<min then index,min=i,delta.Magnitude end
  end
  local side=if p.CFrame:PointToObjectSpace(nodes[index].Position).X<0 then 1 else -1
  local offshore=kind=="Sea" or kind=="Island"
  local height=if indoor then 24 else (if offshore then 8 else 15)+3*math.sin(index*.34)
  local depth=if indoor then 18 else 65
  local mesh=p:FindFirstChild("SkylineEmbankment")
  if not mesh then mesh=Instance.new("BlockMesh");mesh.Name="SkylineEmbankment";mesh.Parent=p end
  mesh.Scale=Vector3.new(depth/p.Size.X,height/p.Size.Y,1.10)
  local top=waterTop(nodes[index].Position)
  local base=top-8
  mesh.Offset=Vector3.new(side*(depth-p.Size.X)/2,base+height/2-p.Position.Y,0)
  p.Color=Color3.fromHex(t[3])
  if p.Material~=mat then
   if not p.CustomPhysicalProperties then p.CustomPhysicalProperties=p.CurrentPhysicalProperties end
   p.Material=mat
  end
  p:SetAttribute("KeepRaceBackdrop",true)
  p.Transparency=0
  for _,opening in openings do
   local near=p.CFrame:PointToObjectSpace(opening[1])
   if math.abs(near.X)<depth+opening[2] and math.abs(near.Z)<p.Size.Z/2+opening[2] then
    -- A low waterside shelf leaves the wheel, landing and shore architecture visible.
    local shelf=4
    mesh.Scale=Vector3.new(depth/p.Size.X,shelf/p.Size.Y,1.06)
    mesh.Offset=Vector3.new(side*(depth-p.Size.X)/2,top-2+shelf/2-p.Position.Y,0)
    break
   end
  end
 end
 -- Layer large forms along successive bank tangents. The continuous low screens
 -- beneath these forms close seams at sharp course bends.
 local sections=if indoor then 12 else 21
 for j=0,sections-1 do
  local i=math.clamp(math.round(1+j*(#nodes-2)/(sections-1)),1,#nodes-1)
  local n=nodes[i].Position
  local dir=(nodes[i+1].Position-n)*Vector3.new(1,0,1)
  if dir.Magnitude<1 then continue end
  local facing=CFrame.lookAt(n,n+dir)
  for _,side in {-1,1} do
   local v=(math.sin(j*2.47+side*1.35)+1)/2
   local length=(nodes[math.min(#nodes,i+math.ceil(#nodes/sections))].Position-n).Magnitude
   length=math.clamp(length*1.15,200,560)
   local h=t[6]*(.53+.47*v)
   local depth=if indoor then 22 else 65+v*32
   local bank=width/2+(if indoor then 45 else 110)+depth/2
   local shoreY=waterTop(n)
   local base=(facing.Rotation+Vector3.new(n.X,shoreY-8,n.Z))*CFrame.new(side*bank,0,0)
   -- Avoid scenery from a loop intruding into an adjacent navigable channel.
   local free=true
   for k=1,#nodes-1 do
    if math.abs(k-i)<9 then continue end
    local a=base:PointToObjectSpace(nodes[k].Position)
    if math.abs(a.Z)<length*.55+width*.52 and math.abs(a.X)<depth*.56+width*.55 then free=false;break end
   end
   if not free then continue end
   local col=if v>.45 then t[4] else t[5]
   if kind=="City" or indoor then
    make(kind.." facade",Vector3.new(depth,h,length*.83),base*CFrame.new(0,h/2-4,0),col,mat)
    make(kind.." roof",Vector3.new(depth*1.10,4,length*.87),base*CFrame.new(0,h-3,0),t[5],mat)
   elseif kind=="Mesa" then
    make("Weathered bluff",Vector3.new(depth,h,length*1.10),base*CFrame.new(0,h*.26,0)*CFrame.Angles(0,side<0 and math.pi or 0,0),col,mat,"Wedge")
    make("Mesa crown",Vector3.new(depth*.68,h*.76,length*.57),base*CFrame.new(side*4,h*.32,length*.08)*CFrame.Angles(0,math.pi,0),t[5],mat,"Wedge")
   elseif kind=="Ice" or kind=="Caldera" then
    make("Distant ridge",Vector3.new(depth,h,length),base*CFrame.new(0,h*.33,0)*CFrame.Angles(0,v>.5 and math.pi or 0,0),col,mat,"Wedge")
    make("Low shoulder",Vector3.new(depth*1.12,h*.50,length*.93),base*CFrame.new(0,h*.10,length*.25)*CFrame.Angles(0,v>.5 and 0 or math.pi,0),t[4],mat,"Wedge")
   else
        -- Opposing wedges meet at one common ridge, with both solid feet reaching below water.
    local crest=length*(v-.5)*.28
    local left=length*.55+crest
    local right=length*.55-crest
    make(kind.." rising shore",Vector3.new(depth,h,left),base*CFrame.new(0,h*.35,crest-left/2),col,mat,"Wedge")
    make(kind.." falling shore",Vector3.new(depth,h,right),base*CFrame.new(0,h*.35,crest+right/2)*CFrame.Angles(0,math.pi,0),col,mat,"Wedge")
   end
  end
 end
 return count
end
