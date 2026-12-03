-- Fill four legacy maps' empty moving-course slots using their existing route/hazard sites.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local specs = {
 RapidCanyon={key="FallingShale",site="ROCKFALL",kind="Rockfall",size=Vector3.new(10,9,12),shape="Ball",material="Slate",color="93624E",period=19,height=17,amplitude=17},
 PirateBay={key="DriftingBarrel",site="BARREL",kind="Wave",size=Vector3.new(7,6,6),shape="Cylinder",material="WoodPlanks",color="A86E3E",period=16,height=0,amplitude=8},
 StormySea={key="CrossSwell",site="TSUNAMI",kind="Wave",size=Vector3.new(19,3,6),shape="Ball",material="Glass",color="6ED9F2",period=15,height=0,amplitude=9},
 VolcanicIsland={key="SteamVent",site="STEAM",kind="Jet",size=Vector3.new(6,11,6),shape="Ball",material="SmoothPlastic",color="F6DFC0",period=18,height=2,amplitude=0},
}
local function node(parent,class,name)
 local part=parent:FindFirstChild(name)
 if part then assert(part:IsA(class));return part end
 part=Instance.new(class);part.Name=name;part.Parent=parent
 return part
end
local function decorate(part,cf,size,color,material,shape)
 part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false;part.CastShadow=false
 part.CFrame=cf;part.Size=size;part.Color=Color3.fromHex(color);part.Material=Enum.Material[material]
 part.Shape=Enum.PartType[shape]
end
local count=0
for name,spec in specs do
 local map=game.ServerStorage.Maps[name]
 local nodes=map.RouteNodes:GetChildren()
 table.sort(nodes,function(a,b)return a.Name<b.Name end)
 local index=math.clamp(math.round(#nodes*.48),2,#nodes-1)
 local ref=nodes[index].Position
 local chosen,dist=nil,math.huge
 for _,site in map.HazardSites:GetChildren() do
  local d=(site.Position-ref).Magnitude
  if site.Name==spec.site and d<dist then chosen,dist=site,d end
 end
 assert(chosen,name.." is missing "..spec.site)
 local nearest,near=2,math.huge
 for i=2,#nodes-1 do
  local d=(nodes[i].Position-chosen.Position).Magnitude
  if d<near then nearest,near=i,d end
 end
 local center=nodes[nearest].Position
 local forward=(nodes[nearest+1].Position-nodes[nearest-1].Position)*Vector3.new(1,0,1)
 local line=CFrame.lookAt(center,center+forward)
 local side=line:PointToObjectSpace(chosen.Position).X<0 and -1 or 1
 -- Leave the centre and opposite lane clear even at maximum wave excursion.
 local cf=line*CFrame.new(side*34,spec.height,0)
 local folder=node(map,"Folder","Gimmicks")
 local model=node(folder,"Model",spec.key)
 local main=node(model,"Part","Body")
 decorate(main,cf,spec.size,spec.color,spec.material,spec.shape)
 model.PrimaryPart=main
 if name=="PirateBay" then
  for i,x in {-2.3,2.3} do
   decorate(node(model,"Part","Hoop"..i),cf*CFrame.new(x,0,0),Vector3.new(.55,6.25,6.25),"536674","Metal","Cylinder")
  end
 elseif name=="RapidCanyon" then
  decorate(node(model,"Part","Facet"),cf*CFrame.new(2,2,-1)*CFrame.Angles(0,.3,.2),Vector3.new(5,5,6),"C68A5A","Slate","Block")
 elseif name=="StormySea" then
  decorate(node(model,"Part","Crest"),cf*CFrame.new(0,1.1,-.8),Vector3.new(16,1.6,3),"DEFAFF","SmoothPlastic","Ball")
 elseif name=="VolcanicIsland" then
  decorate(node(model,"Part","Plume"),cf*CFrame.new(1.7,3.5,0),Vector3.new(5,6,5),"FFF2D6","SmoothPlastic","Ball")
 end
 model:SetAttribute("Kind",spec.kind)
 model:SetAttribute("Period",spec.period)
 model:SetAttribute("WarningSeconds",2.8)
 model:SetAttribute("Duration",3)
 model:SetAttribute("Phase",spec.period*.43)
 model:SetAttribute("Amplitude",spec.amplitude)
 model:SetAttribute("Radius",13)
 model:SetAttribute("Strength",8)
 model:SetAttribute("HitCooldown",10)
 count+=1
end
return count
