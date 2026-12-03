-- Edit-mode authoring only. Run through Studio MCP; never install as a runtime Script.
local storage=game:GetService("ServerStorage")
assert(not game:GetService("RunService"):IsRunning(),"Build maps only in Edit mode")
assert(not storage:FindFirstChild("Maps"),"Maps already exists; edit the authored models instead")
local maps=Instance.new("Folder")
maps.Name="Maps"
maps.Parent=storage
local themes={
 {id="TropicalIsland",name="Tropical Island",land=Color3.fromRGB(246,213,132),water=Color3.fromRGB(47,201,203),accent=Color3.fromRGB(78,185,85),kind="Palm",events="WHIRLPOOL",current=2.5},
 {id="RapidCanyon",name="Rapid Canyon",land=Color3.fromRGB(211,119,67),water=Color3.fromRGB(79,183,221),accent=Color3.fromRGB(255,209,119),kind="Canyon",events="ROCKFALL",current=4},
 {id="FrozenOcean",name="Frozen Ocean",land=Color3.fromRGB(215,244,251),water=Color3.fromRGB(66,146,197),accent=Color3.fromRGB(123,214,239),kind="Ice",events="WHIRLPOOL",current=3},
 {id="FloodedCity",name="Flooded City",land=Color3.fromRGB(124,145,153),water=Color3.fromRGB(72,183,178),accent=Color3.fromRGB(251,190,69),kind="City",events="SURGE",current=3},
 {id="PirateBay",name="Pirate Bay",land=Color3.fromRGB(229,191,121),water=Color3.fromRGB(46,183,197),accent=Color3.fromRGB(194,72,73),kind="Pirate",events="CANNON,BARREL",current=3},
 {id="StormySea",name="Stormy Sea",land=Color3.fromRGB(106,131,169),water=Color3.fromRGB(64,124,188),accent=Color3.fromRGB(188,204,245),kind="Storm",events="TSUNAMI,TORNADO,WHIRLPOOL",current=4},
 {id="VolcanicIsland",name="Volcanic Island",land=Color3.fromRGB(90,85,106),water=Color3.fromRGB(56,169,181),accent=Color3.fromRGB(255,133,60),kind="Volcano",events="ERUPTION,ROCKFALL,STEAM",current=3},
}
local function part(parent,name,size,pos,color,collide,shape)
 local p=Instance.new(shape=="Wedge" and "WedgePart" or "Part")
 p.Name=name;p.Size=size;p.Position=pos;p.Color=color;p.Anchored=true
 p.Material=Enum.Material.SmoothPlastic
 p.CanCollide=collide~=false;p.CanTouch=p.CanCollide;p.CastShadow=p.CanCollide
 if shape=="Ball" then p.Shape=Enum.PartType.Ball end
 p.Parent=parent
 return p
end
local function folder(parent,name)
 local f=Instance.new("Folder");f.Name=name;f.Parent=parent;return f
end
local function zone(parent,name,x,z,width,length,velocity)
 local p=part(parent,name,Vector3.new(width,24,length),Vector3.new(x,9,z),Color3.new(1,1,1),false)
 p.Transparency=1;p.CanQuery=false;p:SetAttribute("Velocity",velocity);return p
end
for index,t in themes do
 local map=Instance.new("Model");map.Name=t.id
 local length=5200
 for key,value in {DisplayName=t.name,Enabled=true,Length=length,TargetMinSeconds=180,TargetMaxSeconds=300,BoundsX=132,BoundsMinZ=-length-100,BoundsMaxZ=90,Current=Vector3.new(0,0,-t.current),DisasterTypes=t.events,DisasterMinInterval=13,DisasterMaxInterval=23,DisasterWarning=3.5,GateClearance=65} do map:SetAttribute(key,value) end
 local scenery=folder(map,"Scenery")
 local gates=folder(map,"Checkpoints")
 local boxes=folder(map,"ItemBoxes")
 local currents=folder(map,"Currents")
 local moving=folder(map,"MovingObstacles")
 local sites=folder(map,"HazardSites")
 local routes=folder(map,"Routes")
 local segmentLength=(length+170)/7
 for segment=1,7 do
  local z=90-(segment-.5)*segmentLength
  local water=part(map,segment==1 and "River" or "WaterSegment",Vector3.new(252,2,segmentLength),Vector3.new(0,7,z),t.water,false)
  water.Transparency=.18;water.CanQuery=false
  part(scenery,"Riverbed",Vector3.new(256,2,segmentLength),Vector3.new(0,3,z),t.land)
  for _,x in {-134,134} do
   part(scenery,"Shore",Vector3.new(16,14,segmentLength),Vector3.new(x,8,z),t.land)
  end
 end
 local start=part(map,"Start",Vector3.new(216,1,1),Vector3.new(0,9,34),t.accent,false)
 start.Transparency=1
 for n=0,7 do
  local z=n==0 and 25 or n==7 and -length or -n*740
  if n>0 then
   local gate=part(gates,n==7 and "Finish" or "Gate"..n,Vector3.new(246,32,2),Vector3.new(0,16,z),t.accent,false)
   gate.Transparency=1;gate.CanQuery=false;gate:SetAttribute("Order",n)
  end
  local color=n==7 and Color3.fromRGB(255,220,80) or t.accent
  for _,x in {-122,122} do part(scenery,"GatePost",Vector3.new(4,28,4),Vector3.new(x,18,z),color) end
  part(scenery,n==7 and "FinishArch" or "CheckpointArch",Vector3.new(248,3,4),Vector3.new(0,33,z),color,false)
  if n>0 and n<7 then
   for _,x in {-90,90} do
    local box=part(boxes,"ItemBox",Vector3.new(6,6,6),Vector3.new(x,11,z-35),Color3.fromRGB(255,212,75),false)
    box.CanTouch=true
   end
  end
 end
 for section=1,7 do
  local z=-section*740+380
  local safeSide=section%2==1 and 1 or -1
  part(scenery,"OuterShoal",Vector3.new(88,12,42),Vector3.new(-safeSide*82,8,z+235),t.land)
  for _,side in {-1,1} do
   local x=side*49
   part(scenery,"RouteIsland",Vector3.new(52,12,230),Vector3.new(x,8,z),t.land)
   -- Rounded ends guide the kayak around the safe outer channel.
   part(scenery,"IslandTip",Vector3.new(52,12,55),Vector3.new(x,8,z-115),t.land,false,"Ball")
   if side==safeSide then
    for step=1,3 do
     local mark=part(routes,"SafeRoute",Vector3.new(3,.2,10),Vector3.new(side*(step==2 and 103 or 94),8.1,z+(step-2)*160),Color3.fromRGB(152,255,178),false)
     mark.CanQuery=false
    end
   end
   if t.kind=="Palm" then
    local trunk=part(scenery,"PalmTrunk",Vector3.new(3,23,3),Vector3.new(x,25,z),Color3.fromRGB(155,103,59))
    trunk.Orientation=Vector3.new(0,0,side*12)
    for a=0,2 do
     local leaf=part(scenery,"PalmLeaf",Vector3.new(32,2,7),Vector3.new(x,37,z),t.accent,false,"Wedge")
     leaf.Orientation=Vector3.new(0,a*60,side*7)
    end
   elseif t.kind=="Canyon" then
    local cliff=part(scenery,"CanyonMesa",Vector3.new(40,65+section*3,105),Vector3.new(x,35,z),t.land)
    part(scenery,"MesaCap",Vector3.new(44,5,109),Vector3.new(x,69+section*1.5,z),t.accent,false)
    local fall=part(scenery,"Waterfall",Vector3.new(3,55,18),Vector3.new(x-side*22,35,z),t.water,false)
    fall.Transparency=.2
   elseif t.kind=="Ice" then
    local ice=part(scenery,"GlacierPeak",Vector3.new(80,45,42),Vector3.new(x,30,z),t.land,true,"Wedge")
    ice.Orientation=Vector3.new(0,side*90,0)
    local drift=part(moving,"MovingIceberg",Vector3.new(14,16,24),Vector3.new(side*10,10,z-45),t.accent,true,"Wedge")
    for key,value in {Motion="Drift",Amplitude=9,Period=16+section,Phase=section*2} do drift:SetAttribute(key,value) end
   elseif t.kind=="City" then
    part(scenery,"Building",Vector3.new(35,50+section*4,50),Vector3.new(x,30,z),t.land)
    for floor=1,3 do part(scenery,"WindowBand",Vector3.new(36,5,51),Vector3.new(x,20+floor*11,z),t.accent,false) end
    part(scenery,"Roof",Vector3.new(39,4,54),Vector3.new(x,56+section*2,z),t.accent)
    local car=part(scenery,"CarWreck",Vector3.new(9,4,16),Vector3.new(side*11,10,z+75),Color3.fromRGB(218,108,90))
    part(scenery,"CarCabin",Vector3.new(8,4,8),car.Position+Vector3.yAxis*4,Color3.fromRGB(149,211,228))
   elseif t.kind=="Pirate" then
    local hull=part(scenery,"PirateShipHull",Vector3.new(30,15,90),Vector3.new(x,18,z),Color3.fromRGB(121,75,51),true,"Wedge")
    part(scenery,"ShipDeck",Vector3.new(29,3,65),Vector3.new(x,26,z),Color3.fromRGB(183,130,72))
    part(scenery,"Mast",Vector3.new(3,53,3),Vector3.new(x,49,z),Color3.fromRGB(100,65,47))
    part(scenery,"Sail",Vector3.new(25,29,2),Vector3.new(x,55,z),Color3.fromRGB(255,236,199),false)
    part(scenery,"PirateFlag",Vector3.new(12,7,1),Vector3.new(x+6,75,z),t.accent,false)
    local cannon=part(scenery,"Cannon",Vector3.new(12,5,5),Vector3.new(x-side*12,29,z-12),Color3.fromRGB(62,70,86))
   elseif t.kind=="Storm" then
    part(scenery,"SeaStack",Vector3.new(33,35,70),Vector3.new(x,23,z),t.land,true,"Wedge")
    for a=1,3 do
     part(scenery,"Cloud",Vector3.new(45,14,40),Vector3.new(side*(70+a*10),100,z+a*22),t.accent,false,"Ball")
    end
   else
    local cone=part(scenery,"Volcano",Vector3.new(100,65,48),Vector3.new(x,40,z),t.land,true,"Wedge")
    cone.Orientation=Vector3.new(0,side*90,0)
    part(scenery,"LavaCrater",Vector3.new(8,3,24),Vector3.new(x+side*20,68,z),t.accent,false)
    part(scenery,"LavaSeam",Vector3.new(3,38,4),Vector3.new(x-side*25,35,z),t.accent,false)
   end
  end
  local fast=zone(currents,"ShortcutCurrent",0,z,43,360,Vector3.new(t.kind=="Storm" and 2 or 0,0,-(t.kind=="Canyon" and 11 or 7)))
  for n=1,3 do
   local foam=part(routes,"FastRoute",Vector3.new(3,.15,14),Vector3.new((n-2)*7,8.15,z+145),Color3.fromRGB(255,206,108),false)
   foam.CanQuery=false
  end
  if t.kind=="Palm" then
   part(scenery,"Reef",Vector3.new(12,7,16),Vector3.new(9,8,z-30),Color3.fromRGB(213,143,148),true,"Wedge")
   local log=part(moving,"DriftingLog",Vector3.new(17,3,4),Vector3.new(-7,9,z+65),Color3.fromRGB(133,88,54))
   log:SetAttribute("Motion","Drift");log:SetAttribute("Amplitude",5);log:SetAttribute("Period",24)
  elseif t.kind=="Ice" or t.kind=="City" then
   local bridge=part(moving,t.kind=="Ice" and "CollapsingIce" or "CollapsingBridge",Vector3.new(44,3,20),Vector3.new(0,t.kind=="Ice" and 7 or 23,z+115),t.accent,t.kind=="Ice")
   bridge:SetAttribute("Motion","Collapse");bridge:SetAttribute("Period",18+section);bridge:SetAttribute("Phase",section*2)
  end
  local eventNames=string.split(t.events,",")
  for n=1,3 do
   local site=zone(sites,eventNames[(section+n-2)%#eventNames+1],(n-2)*7,z+(n-2)*80,30,30,Vector3.zero)
   site:SetAttribute("EventType",site.Name);site:SetAttribute("Radius",t.kind=="Storm" and 37 or 23)
  end
 end
 -- Length tuned against observed solo paddling (~37 studs/s); retain prop proportions.
 local routeScale=7600/5200
 map:SetAttribute("Length",7600)
 map:SetAttribute("BoundsMinZ",(-length-100)*routeScale)
 map:SetAttribute("BoundsMaxZ",90*routeScale)
 map:SetAttribute("RouteScale",routeScale)
 for _,p in map:GetDescendants() do
  if p:IsA("BasePart") then
   p.Position=Vector3.new(p.Position.X,p.Position.Y,p.Position.Z*routeScale)
   if p.Name=="River" or p.Name=="WaterSegment" or p.Name=="Riverbed" or p.Name=="Shore"
    or p.Name=="RouteIsland" or p.Name=="IslandTip" or p.Parent==currents then
    p.Size=Vector3.new(p.Size.X,p.Size.Y,p.Size.Z*routeScale)
   end
  end
 end
 -- Each editable map is small enough to insert as a bounded chunk.
 map.Parent=maps
 task.wait()
end
return "Created seven editable maps in ServerStorage.Maps"
