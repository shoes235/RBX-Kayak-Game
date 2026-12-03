-- Edit-only authoring. The resulting Models are persistent and individually editable.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local Route=require(game.ServerScriptService.PaddleRoute)
local storage=game.ServerStorage.Maps
local C=Color3.fromRGB
local V=Vector3.new
local themes={
 {id="WildRiver",name="Wild River",width=180,length=7200,land=C(75,108,66),water=C(49,153,170),accent=C(247,207,94),material="Rock",clock=15,fog=1800,difficulty=1,layout={{0,0},{0,-1300},{700,-2100},{1900,-2100},{2600,-3100},{2400,-4400},{1200,-5100},{800,-6400}},stages={"FOREST CREEK","WHITEWATER","BOULDER RUN","THE FALLS","LOWER RIVER"}},
 {id="Sewer",name="Sewer",width=108,length=7300,land=C(62,75,72),water=C(68,100,46),accent=C(190,239,103),material="Concrete",clock=0,fog=620,difficulty=4,layout={{0,0},{0,-1500},{1200,-1500},{1200,-2700},{0,-2700},{0,-4000},{1500,-4000},{1500,-5300}},stages={"DRAIN INLET","UNDERCITY","TREATMENT WORKS","OUTFALL"}},
 {id="HauntedMansion",name="Haunted Mansion",width=140,length=7400,land=C(66,55,75),water=C(60,77,104),accent=C(209,164,248),material="Slate",clock=0,fog=700,difficulty=4,layout={{0,0},{0,-1200},{900,-2000},{1900,-2000},{1900,-3200},{700,-3200},{700,-4600},{2000,-5400}},stages={"GRAVEYARD","THE MANOR","FLOODED HALLS","CELLAR","ESCAPE"}},
 {id="EgyptianOasis",name="Egyptian Oasis",width=170,length=7500,land=C(213,169,94),water=C(45,163,146),accent=C(255,205,77),material="Sandstone",clock=13,fog=2200,difficulty=3,layout={{0,0},{0,-1300},{1000,-2100},{2400,-2100},{3200,-3100},{2400,-4100},{1000,-4100},{1000,-5700}},stages={"OASIS","SANDSTONE GORGE","PYRAMID WATERWAY","ANCIENT TEMPLE"}},
 {id="LostOcean",name="Lost Ocean",width=300,length=7600,land=C(65,85,111),water=C(18,59,99),accent=C(255,179,78),material="Rock",clock=18,fog=1700,difficulty=3,layout={{0,0},{0,-1000},{1100,-1900},{2400,-1900},{3400,-1000},{4500,-1600},{4500,-3000},{3200,-4100},{3200,-5300}},stages={"HARBOUR","REEF FIELD","THE WRECK","SEA CAVERN","LIGHTHOUSE"}},
}
local function folder(parent,name) local f=Instance.new("Folder");f.Name=name;f.Parent=parent;return f end
local function attrs(o,t) for k,v in t do o:SetAttribute(k,v) end return o end
local function part(parent,name,size,cf,color,material,solid,shape)
 local p=Instance.new(shape=="Wedge" and "WedgePart" or "Part")
 p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=Enum.Material[material or "SmoothPlastic"]
 p.Anchored=true;p.CanCollide=solid==true;p.CanTouch=solid==true;p.CanQuery=solid==true
 if shape=="Ball" then p.Shape=Enum.PartType.Ball elseif shape=="Cylinder" then p.Shape=Enum.PartType.Cylinder end
 p.Parent=parent;return p
end
local function light(p,color,range) local l=Instance.new("PointLight");l.Color=color;l.Range=range or 28;l.Brightness=1.4;l.Shadows=false;l.Parent=p end
local function label(parent,cf,text,color)
 local p=part(parent,"RouteSign",V(42,10,1),cf,color,"WoodPlanks",false)
 local s=Instance.new("SurfaceGui");s.Face=Enum.NormalId.Front;s.CanvasSize=Vector2.new(840,200);s.Parent=p
 local t=Instance.new("TextLabel");t.Size=UDim2.fromScale(1,1);t.BackgroundColor3=C(20,27,35);t.TextColor3=color;t.Font=Enum.Font.GothamBold;t.TextScaled=true;t.Text=text;t.Parent=s
 return p
end
local function beam(parent,name,a,b,width,color,material)
 return part(parent,name,V(width,width,(b-a).Magnitude),CFrame.lookAt((a+b)/2,b),color,material,false)
end
local function sound(parent,name,id,volume,speed,loop)
 local s=Instance.new("Sound");s.Name=name;s.SoundId=id;s.Volume=volume;s.PlaybackSpeed=speed or 1;s.Looped=loop==true;s.RollOffMinDistance=12;s.RollOffMaxDistance=150;s.Parent=parent;return s
end
local function tree(parent,cf,palm)
 part(parent,"Trunk",V(35,6,6),cf*CFrame.new(0,14,0)*CFrame.Angles(0,0,math.pi/2),C(93,66,43),"Wood",false,"Cylinder")
 if palm then
  for i=1,6 do part(parent,"PalmFrond",V(8,2,31),cf*CFrame.new(0,31,0)*CFrame.Angles(.25,i*math.pi/3,0)*CFrame.new(0,0,12),C(67,130,65),"Grass",false,"Wedge") end
 else
  for i=1,3 do part(parent,"Canopy",V(30-i*4,22,30-i*4),cf*CFrame.new(0,20+i*7,0),C(50+i*10,99+i*12,60),"Grass",false,"Ball") end
 end
end
local function creature(parent,name,cf,color,kind,scale)
 local m=Instance.new("Model");m.Name=name
 local body=part(m,"Body",V(5,8,3)*scale,cf,color,"Fabric",false);m.PrimaryPart=body
 part(m,"Head",V(4,4,4)*scale,cf*CFrame.new(0,6*scale,0),color,"SmoothPlastic",false,"Ball")
 for _,side in {-1,1} do
  part(m,"Arm",V(2,7,2)*scale,cf*CFrame.new(side*3.6*scale,0,-scale)*CFrame.Angles(-.7,0,side*.3),color,"Fabric",false)
  part(m,"Eye",V(.65,.65,.3)*scale,cf*CFrame.new(side*.85*scale,6.5*scale,-2*scale),C(240,245,139),"Neon",false)
  if kind~="Ghost" then part(m,"Leg",V(2,6,2)*scale,cf*CFrame.new(side*1.4*scale,-6*scale,0),color,"Fabric",false) end
 end
 if kind=="Mummy" then for i=-3,3 do part(m,"Bandage",V(5.2,.5,3.2)*scale,cf*CFrame.new(0,i*scale,0),C(207,188,143),"Fabric",false) end end
 m.Parent=parent;return m
end
local function routePoints(layout,length)
 local c={} for _,p in layout do table.insert(c,V(p[1],0,p[2])) end
 local q={c[1]}
 for i=2,#c-1 do
  local a,b,d=c[i-1],c[i],c[i+1];local trim=math.min(280,(b-a).Magnitude*.25,(d-b).Magnitude*.25)
  local e,f=b-(b-a).Unit*trim,b+(d-b).Unit*trim
  table.insert(q,e)
  for n=1,8 do local t=n/8;table.insert(q,e*(1-t)^2+b*2*t*(1-t)+f*t*t) end
 end
 table.insert(q,c[#c]);local total=0 for i=2,#q do total+=(q[i]-q[i-1]).Magnitude end
 local out={}
 for i=1,#q-1 do
  local a,b=q[i]*length/total,q[i+1]*length/total
  local steps=math.ceil((b-a).Magnitude/100)
  for n=0,steps-1 do table.insert(out,a:Lerp(b,n/steps)) end
 end
 table.insert(out,q[#q]*length/total);return out
end
local requested=script:GetAttribute("ThemeId")
for _,t in themes do
 if requested and requested~=t.id then continue end
 assert(not storage:FindFirstChild(t.id),"Map already exists: "..t.id)
 local map=Instance.new("Model");map.Name=t.id
 attrs(map,{MapId=t.id,DisplayName=t.name,MapName=t.name,Enabled=true,Difficulty=t.difficulty,TargetMinSeconds=180,TargetMaxSeconds=300,ChannelWidth=t.width,CurrentSpeed=t.id=="WildRiver" and 3 or 2.5,SupportedModes="Classic,Chaos,NaturalDisaster,Escape",Thumbnail="",DisasterMinInterval=18,DisasterMaxInterval=28,DisasterWarning=4,ThemeVersion=1})
 local scenery=folder(map,"Scenery");local nodes=folder(map,"RouteNodes");local gates=folder(map,"Checkpoints")
 local currents=folder(map,"Currents");local moving=folder(map,"MovingObstacles");local gimmicks=folder(map,"Gimmicks")
 local sites=folder(map,"HazardSites");local routes=folder(map,"Routes");folder(map,"ItemBoxes");local levels=folder(map,"WaterLevels")
 attrs(folder(map,"LightingSettings"),{ClockTime=t.clock,Brightness=t.clock==0 and 1.5 or 2.5,Ambient=t.clock==0 and C(90,88,113) or C(125,132,142),OutdoorAmbient=C(100,110,125),FogColor=t.water:Lerp(t.land,.35),FogStart=100,FogEnd=t.fog})
 attrs(folder(map,"WaterSettings"),{WaterColor=t.water,WaterTransparency=.3,WaterReflectance=.15,WaterWaveSize=t.id=="LostOcean" and .4 or .12,WaterWaveSpeed=t.id=="LostOcean" and 17 or 8})
 attrs(folder(map,"GimmickSettings"),{ClassicEnabled=true,ClassicInterval=1,ChaosEnabled=true,ChaosInterval=.65,NaturalDisasterEnabled=true,NaturalDisasterInterval=1,EscapeEnabled=true,EscapeInterval=1.3})
 local ambient=folder(map,"AmbientSounds")
 -- Bundled water audio works without third-party asset permissions. Per-theme voices are configurable Sound instances.
 sound(ambient,"WaterAmbience","rbxasset://sounds/impact_water.mp3",.12,t.id=="LostOcean" and .5 or .7,true)
 local pts=routePoints(t.layout,t.length)
 for i,p in pts do local n=part(nodes,string.format("Node%03d",i),V(1,1,1),CFrame.new(p+V(0,9,40)),t.accent,nil,false);n.Transparency=1;n:SetAttribute("Order",i) end
 local route=Route.new(nodes);map:SetAttribute("Length",route.length)
 -- The waterfall is a real drop at a segment boundary, with separate upper/lower pools.
 local dropIndex=math.floor(#route.segments*.72);local dropAlong=route.segments[dropIndex].start
 local function height(d) return t.id=="WildRiver" and d<dropAlong and 41 or 9 end
 local function frame(d) local f=route:sample(d);return CFrame.new(f.Position.X,height(d),f.Position.Z)*f.Rotation end
 local function prop(name,size,d,x,y,color,material,solid,shape) return part(scenery,name,size,frame(d)*CFrame.new(x,y,0),color or t.land,material or t.material,solid,shape) end
 local function hazard(name,kind,d,x,y,size,options)
  local p=part(gimmicks,name,size or V(18,6,12),frame(d)*CFrame.new(x or 0,y or 0,0),t.accent,t.material,kind=="Gate")
  attrs(p,{Kind=kind,Period=20,WarningSeconds=3,Duration=4,Phase=d%13,Radius=32,Strength=9,HitCooldown=12})
  attrs(p,options or {});light(p,t.accent,22);sound(p,"Warning","rbxasset://sounds/switch.wav",.3,.7,false);return p
 end
 local minX,maxX,minZ,maxZ=0,0,0,0
 for i,s in route.segments do
  local d=s.start+s.length/2;local h=height(d);local cf=CFrame.lookAt((s.a+s.b)/2,(s.a+s.b)/2+s.direction);cf=CFrame.new(cf.Position.X,h,cf.Position.Z)*cf.Rotation
  local extension=t.id=="WildRiver" and i==1 and 120 or 0
  local segmentLength=s.length+extension
  cf*=CFrame.new(0,0,extension/2)
  local water=part(map,i==1 and "River" or "WaterSegment",V(t.width,2,segmentLength+(t.id=="WildRiver" and 0 or 6)),cf*CFrame.new(0,-2,0),t.water,"Glass",false)
  water.Transparency=.3;water:SetAttribute("WaterTop",h-1)
  local level=part(levels,"Pool"..i,V(t.width+20,1,segmentLength),cf,t.water,nil,false);level.Transparency=1;level:SetAttribute("SurfaceHeight",h)
  part(scenery,"Riverbed",V(t.width+12,2,segmentLength+2),cf*CFrame.new(0,-19,0),t.land,t.material,true)
  if t.id~="LostOcean" then
   for _,side in {-1,1} do
    local bank=part(scenery,"Bank",V(18,t.id=="Sewer" and 36 or 18,segmentLength+10),cf*CFrame.new(side*(t.width/2+8),t.id=="Sewer" and 10 or -1,0),t.land,t.material,true)
    if i%3==0 and t.id=="WildRiver" then tree(scenery,cf*CFrame.new(side*(t.width/2+36),2,0),false) end
   end
  end
  minX=math.min(minX,s.a.X,s.b.X);maxX=math.max(maxX,s.a.X,s.b.X);minZ=math.min(minZ,s.a.Z,s.b.Z);maxZ=math.max(maxZ,s.a.Z,s.b.Z)
  if i%16==0 then
   -- Flush bounded subtrees to avoid long main-thread stalls in Studio.
   map.Parent=storage;task.wait()
  end
 end
 if t.id=="WildRiver" then attrs(map,{StartPoolExtended=true,StartPoolExtension=120}) end
 attrs(map,{BoundsX=math.max(math.abs(minX),math.abs(maxX))+t.width+150,BoundsMinZ=minZ-250,BoundsMaxZ=maxZ+250})
 local start=part(map,"Start",V(t.width-20,1,1),frame(0),t.accent,nil,false);start.Transparency=1
 local spawn=folder(map,"SpawnPoints");local spawnRef=Instance.new("ObjectValue");spawnRef.Name="Start";spawnRef.Value=start;spawnRef.Parent=spawn
 local last=0;local order=0
 for i,s in route.segments do
  local d=s.start+s.length;local nextS=route.segments[i+1];local corner=nextS and s.direction:Dot(nextS.direction)<.999
  if i==#route.segments or d-last>=340 or (corner and d-last>=210) then
   order+=1;last=d;local final=i==#route.segments
   local gate=part(gates,final and "Finish" or "Gate"..order,V(t.width-8,60,2),frame(d)*CFrame.new(0,12,0),t.accent,nil,false)
   gate.Transparency=1;attrs(gate,{Order=order,RespawnHeight=height(d)})
   for _,side in {-1,1} do prop("CheckpointMarker",V(3,18,3),d,side*(t.width/2-9),6,t.accent,"Neon",false) end
   if final then local ref=Instance.new("ObjectValue");ref.Name="FinishLine";ref.Value=gate;ref.Parent=map end
  end
 end
 for _,d in {0,route.length} do
  local f=frame(d);part(scenery,"RaceArch",V(t.width,4,5),f*CFrame.new(0,30,0),t.accent,"Metal",false)
  label(routes,f*CFrame.new(0,24,0),d==0 and t.name:upper().." / START" or "FINISH",t.accent)
 end
 for i,name in t.stages do local d=(i-1)*route.length/#t.stages+100;label(routes,frame(d)*CFrame.new(-t.width*.28,17,0),name,t.accent) end
 for d=200,route.length-200,240 do
  for _,side in {-1,1} do
   local buoy=prop("NavigationBuoy",V(4,5,4),d,side*(t.width/2-20),0,t.accent,"Metal",false,"Cylinder")
   if d%480==200 then light(buoy,t.accent,20) end
  end
 end
 for d=450,route.length-300,900 do
  local zone=part(currents,"Current",V(t.width*.7,24,130),frame(d),t.water,nil,false);zone.Transparency=1
  zone:SetAttribute("Velocity",frame(d).LookVector*(t.id=="WildRiver" and 8 or 4)+frame(d).RightVector*(t.id=="LostOcean" and 3 or 0))
  local site=part(sites,"Hazard",V(1,1,1),frame(d)*CFrame.new(-t.width*.25,0,0),t.accent,nil,false);site.Transparency=1;attrs(site,{EventType="WHIRLPOOL",Radius=26})
 end
 if t.id=="WildRiver" then
  for d=350,route.length-300,280 do
   for _,side in {-1,1} do
    prop("RiverBoulder",V(28,25,34),d,side*(t.width*.4),0,C(103,115,115),"Rock",true,"Ball")
    prop("FernBank",V(25,8,18),d,side*(t.width*.55),4,C(62,127,74),"Grass",false,"Ball")
   end
  end
  for _,d in {1100,2300,4200} do
   local p=part(moving,"FloatingLog",V(7,7,48),frame(d)*CFrame.new(-40,-1,0)*CFrame.Angles(0,.5,0),C(104,74,46),"Wood",true,"Cylinder")
   attrs(p,{Motion="Drift",Amplitude=15,Period=20,Phase=d%9})
  end
  hazard("Eddy","Whirlpool",1800,-40,-2,V(24,2,24),{Strength=5,Radius=23})
  -- A central island offers a wide safe lane and a narrow fast lane; checkpoints span the rejoin.
  prop("ForkIsland",V(44,18,140),3200,-25,-2,C(80,118,66),"Grass",true,"Ball")
  label(routes,frame(3050)*CFrame.new(30,16,0),"RIGHT: SAFE / LEFT: RAPIDS",t.accent)
  local fast=part(currents,"RiskyShortcut",V(30,20,180),frame(3200)*CFrame.new(-65,0,0),t.water,nil,false);fast.Transparency=1;fast:SetAttribute("Velocity",frame(3200).LookVector*15)
  local falls=frame(dropAlong);part(scenery,"WaterfallCurtain",V(t.width-12,32,5),CFrame.new(falls.Position.X,24,falls.Position.Z)*falls.Rotation,t.water,"Glass",false).Transparency=.25
  for _,side in {-1,1} do prop("FallsCliff",V(40,65,110),dropAlong,side*(t.width/2+10),-5,C(89,104,105),"Rock",true,"Ball") end
  label(routes,frame(dropAlong-140)*CFrame.new(0,20,0),"WATERFALL / KEEP STRAIGHT",t.accent)
  local bridge=frame(900);for x=-t.width/2,t.width/2,9 do part(scenery,"BridgePlank",V(8,3,20),bridge*CFrame.new(x,22,0),C(133,99,60),"WoodPlanks",false) end
 elseif t.id=="Sewer" then
  for d=200,route.length-100,180 do
   local f=frame(d)
   -- Open-bottom vaulted pipe ribs leave a clear kayak envelope.
   for i=0,8 do local a=i*math.pi/8;part(scenery,"TunnelRib",V(5,5,36),f*CFrame.new(math.cos(a)*59,math.sin(a)*43+5,0)*CFrame.Angles(0,0,a),C(103,114,104),"CorrodedMetal",false) end
   if d>900 then part(scenery,"TunnelCeiling",V(t.width+25,5,190),f*CFrame.new(0,50,0),C(59,65,64),"Concrete",false) end
   for _,side in {-1,1} do
    part(scenery,"RustPipe",V(7,7,170),f*CFrame.new(side*47,21,0),C(130,78,44),"CorrodedMetal",false)
    part(scenery,"Catwalk",V(13,2,170),f*CFrame.new(side*48,8,0),C(89,96,88),"DiamondPlate",false)
   end
   local lamp=part(scenery,"UtilityLamp",V(4,2,5),f*CFrame.new(40,25,0),t.accent,"Neon",false);light(lamp,t.accent,35)
  end
  for _,d in {1200,3400,5500} do
   local fan=hazard("VentilationFan","Rotate",d,-25,13,V(48,5,4),{Radius=25,Strength=7,Duration=8,Speed=1.3});fan.CanCollide=false
   hazard("PressureJet","Jet",d+230,32,0,V(5,12,8),{Radius=25,Strength=12,Duration=2})
   hazard("IronSluice","Gate",d+450,-26,25,V(40,24,6),{Amplitude=22,Duration=5})
  end
  for d=500,route.length-400,700 do local p=part(moving,"WasteDrum",V(7,8,7),frame(d)*CFrame.new(-28,0,0),C(107,106,59),"CorrodedMetal",true,"Cylinder");attrs(p,{Motion="Drift",Amplitude=10,Period=18}) end
  local monster=creature(gimmicks,"DrainCrawler",frame(4600)*CFrame.new(-35,3,0),C(78,99,62),"Crawler",1.7);attrs(monster,{Kind="Chase",Radius=65,Speed=14,Period=25,Duration=5,WarningSeconds=3,Strength=5})
  for _,d in {2600,2800} do prop("TreatmentTank",V(60,60,60),d,100,16,C(103,116,105),"Metal",false,"Cylinder") end
 elseif t.id=="HauntedMansion" then
  for d=180,1450,100 do
   for _,side in {-1,1} do
    local f=frame(d)*CFrame.new(side*83,5,0)
    part(scenery,"Gravestone",V(9,13,4),f*CFrame.Angles(0,0,side*.12),C(105,103,113),"Slate",false)
    part(scenery,"GraveCrown",V(9,7,4),f*CFrame.new(0,6,0),C(105,103,113),"Slate",false,"Ball")
    part(scenery,"Coffin",V(9,4,22),f*CFrame.new(side*12,-7,0),C(73,45,34),"WoodPlanks",false)
   end
  end
  for d=1550,route.length-600,180 do
   local f=frame(d);local cellar=d>route.length*.62
   for _,side in {-1,1} do
    part(scenery,"ManorWall",V(10,58,190),f*CFrame.new(side*77,18,0),cellar and C(64,62,70) or C(93,68,75),cellar and "Brick" or "WoodPlanks",false)
    part(scenery,"PanelColumn",V(12,65,9),f*CFrame.new(side*70,20,0),C(53,38,48),"Wood",false)
    local candle=part(scenery,"Candle",V(2,5,2),f*CFrame.new(side*64,12,0),C(250,221,153),"Neon",false);light(candle,C(255,176,84),28)
    local portrait=part(scenery,"PortraitFrame",V(1,18,13),f*CFrame.new(side*70,23,-45),C(164,121,54),"Metal",false)
    part(scenery,"PortraitSilhouette",V(2,12,8),portrait.CFrame*CFrame.new(-side,0,0),C(30,29,43),"Fabric",false,"Ball")
    for n=1,3 do beam(scenery,"Cobweb",(f*CFrame.new(side*68,43,-75)).Position,(f*CFrame.new(side*(68-n*8),43-n*5,-35)).Position,.3,C(174,175,181),"Fabric") end
   end
   part(scenery,"ManorCeiling",V(156,5,185),f*CFrame.new(0,54,0),C(47,38,52),"WoodPlanks",false)
  end
  local entrance=frame(1510)
  for _,side in {-1,1} do
   part(scenery,"ManorTower",V(45,100,70),entrance*CFrame.new(side*105,38,0),C(82,64,85),"Brick",false)
   part(scenery,"GabledRoof",V(65,45,80),entrance*CFrame.new(side*105,108,0),C(41,37,56),"Slate",false,"Wedge")
  end
  for _,d in {2000,3600,5300} do
   local zombie=creature(gimmicks,"ClingingZombie",frame(d)*CFrame.new(-45,3,0),C(115,139,103),"Zombie",1.2);attrs(zombie,{Kind="Chase",Radius=70,Speed=22,Period=22,Duration=5,WarningSeconds=3,Strength=6})
   hazard("SlammingDoor","Gate",d+180,36,30,V(48,30,5),{Amplitude=30,Duration=3})
   local furniture=hazard("PoltergeistCabinet","Rotate",d+340,-36,5,V(18,20,8),{Radius=21,Strength=7,Speed=.7});furniture.Material=Enum.Material.WoodPlanks
  end
  local ghost=creature(gimmicks,"HallSpectre",frame(2950)*CFrame.new(30,8,0),C(164,220,229),"Ghost",2);attrs(ghost,{Kind="Ghost",Period=19,Duration=4,Radius=38,Strength=5})
  hazard("LightsOut","Blackout",4200,55,20,V(3,3,3),{Period=25,Duration=3,Radius=140})
 elseif t.id=="EgyptianOasis" then
  for d=250,route.length-250,260 do
   for _,side in {-1,1} do
    prop("Dune",V(130,50,180),d,side*180,-8,C(226,183,106),"Sand",false,"Ball")
    if d<1700 then tree(scenery,frame(d)*CFrame.new(side*110,0,0),true) end
    if d>2000 then
     prop("TempleColumn",V(55,11,11),d,side*105,15,C(220,180,107),"Sandstone",false,"Cylinder").CFrame=frame(d)*CFrame.new(side*105,15,0)*CFrame.Angles(0,0,math.pi/2)
     prop("ColumnCapital",V(20,5,20),d,side*105,42,t.accent,"Sandstone",false)
    end
   end
  end
  local pyramid=frame(3700)*CFrame.new(220,0,0)
  for n=0,9 do part(scenery,"PyramidCourse",V(300-n*28,18,300-n*28),pyramid*CFrame.new(0,n*18,0),C(211+n*2,165+n*2,87+n*3),"Sandstone",false) end
  for d=route.length*.48,route.length*.76,150 do
   local f=frame(d)
   for _,side in {-1,1} do
    part(scenery,"BurialWall",V(12,55,155),f*CFrame.new(side*91,16,0),C(126,94,58),"Sandstone",false)
    for n=-2,2 do part(scenery,"CarvedGlyph",V(2,7,3),f*CFrame.new(side*84,18,n*17)*CFrame.Angles(0,0,.45),t.accent,"Sandstone",false) end
    local flame=part(scenery,"Torch",V(3,6,3),f*CFrame.new(side*78,16,0),C(255,164,61),"Neon",false);light(flame,C(255,173,78),34)
   end
   part(scenery,"BurialCeiling",V(195,9,160),f*CFrame.new(0,47,0),C(100,76,52),"Sandstone",false)
  end
  local sf=frame(1900)*CFrame.new(-155,0,0)
  part(scenery,"SphinxBody",V(36,24,85),sf*CFrame.new(0,12,0),t.land,"Sandstone",false,"Ball")
  part(scenery,"SphinxHead",V(26,34,24),sf*CFrame.new(0,38,-28),t.land,"Sandstone",false)
  for _,x in {-13,13} do part(scenery,"SphinxPaw",V(12,9,40),sf*CFrame.new(x,1,-42),t.land,"Sandstone",false) end
  for _,d in {2400,3900,5500} do
   hazard("StoneGate","Gate",d,-37,32,V(65,35,10),{Amplitude=32,Duration=5})
   hazard("StoneRotor","Rotate",d+240,32,4,V(46,8,8),{Radius=28,Speed=.6,Strength=9})
   hazard("FallingBlock","Rockfall",d+470,-32,35,V(24,20,24),{Amplitude=33,Radius=25,Strength=11,Duration=3})
  end
  local mummy=creature(gimmicks,"WaterwayMummy",frame(4800)*CFrame.new(40,3,0),C(187,174,139),"Mummy",1.4);attrs(mummy,{Kind="Chase",Radius=65,Speed=18,Duration=4,Period=26,WarningSeconds=3,Strength=6})
  prop("ShortcutDivider",V(32,23,150),4400,-15,3,t.land,"Sandstone",true)
  label(routes,frame(4260)*CFrame.new(0,20,0),"LEFT: TOMB EXPRESS / RIGHT: SAFE",t.accent)
  local z=part(currents,"TombShortcut",V(35,20,190),frame(4400)*CFrame.new(-59,0,0),t.water,nil,false);z.Transparency=1;z:SetAttribute("Velocity",frame(4400).LookVector*16)
 elseif t.id=="LostOcean" then
  for d=500,route.length-300,320 do
   for _,side in {-1,1} do prop("Reef",V(50,28,70),d,side*120,-10,C(78,99,105),"Rock",true,"Ball") end
  end
  for _,d in {150,400} do prop("HarbourPier",V(35,7,200),d,105,3,C(113,89,65),"WoodPlanks",false) end
  for i=1,5 do prop("MooringPost",V(8,26,8),i*90,85,5,C(74,62,49),"Wood",false,"Cylinder") end
  local wreck=frame(3300)*CFrame.new(110,0,0)*CFrame.Angles(0,.3,.2)
  part(scenery,"BrokenHull",V(48,25,150),wreck*CFrame.new(0,5,0),C(79,59,46),"WoodPlanks",false,"Wedge")
  part(scenery,"BrokenMast",V(5,100,5),wreck*CFrame.new(0,48,10)*CFrame.Angles(0,0,.4),C(100,81,62),"Wood",false)
  for n=-4,4 do part(scenery,"WreckRib",V(5,35,5),wreck*CFrame.new(20,12,n*16)*CFrame.Angles(0,0,.25),C(94,72,51),"Wood",false) end
  for d=4500,5600,160 do
   local f=frame(d)
   for _,side in {-1,1} do part(scenery,"CavePillar",V(55,95,175),f*CFrame.new(side*142,25,0),C(49,61,77),"Rock",false,"Ball") end
   part(scenery,"CaveRoof",V(330,35,180),f*CFrame.new(0,80,0),C(42,56,71),"Rock",false,"Ball")
  end
  local endf=frame(route.length-230)*CFrame.new(180,0,0)
  part(scenery,"LighthouseIsland",V(170,45,180),endf*CFrame.new(0,-10,0),C(87,106,97),"Rock",false,"Ball")
  for n=0,5 do part(scenery,"LighthouseBand",V(16,26-n,26-n),endf*CFrame.new(0,n*16+15,0)*CFrame.Angles(0,0,math.pi/2),n%2==0 and C(219,221,211) or C(154,65,54),"Concrete",false,"Cylinder") end
  local beacon=part(scenery,"Beacon",V(20,13,20),endf*CFrame.new(0,108,0),C(255,223,130),"Neon",false);light(beacon,C(255,227,163),60)
  for _,d in {1300,2700,4200,6100} do
   hazard("Swell","Wave",d,-30,-2,V(75,3,12),{Radius=43,Strength=6,Duration=6,Period=17})
   local drift=part(moving,"Wreckage",V(9,4,35),frame(d+180)*CFrame.new(45,-1,0),C(103,79,54),"WoodPlanks",true);attrs(drift,{Motion="Drift",Amplitude=20,Period=21})
  end
  local leviathan=creature(gimmicks,"DeepwaterLeviathan",frame(3900)*CFrame.new(-90,-4,0),C(32,56,66),"Creature",5)
  attrs(leviathan,{Kind="Chase",Radius=120,Speed=20,Period=30,Duration=6,WarningSeconds=4,Strength=9})
  local shadow=hazard("DeepShadow","Ghost",5900,-20,-7,V(65,2,130),{Radius=75,Period=24,Duration=8,Strength=3});shadow.Color=C(8,19,29);shadow.Transparency=.25
 end
 map.Parent=storage
 task.wait()
end
return "Five theme authoring finished"
