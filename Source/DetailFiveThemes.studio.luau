-- Edit-only supplementary scenery. No physics, checkpoints, scripts or existing objects are changed.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode required")
local Route=require(game.ServerScriptService.PaddleRoute)
local C,V=Color3.fromRGB,Vector3.new
local themes={WildRiver={width=180,land=C(68,104,60),material="Grass"},
 Sewer={width=108,land=C(64,72,67),material="Concrete"},
 HauntedMansion={width=140,land=C(57,48,58),material="Ground"},
 EgyptianOasis={width=170,land=C(212,169,99),material="Sand"},
 LostOcean={width=300,land=C(71,88,95),material="Rock"}}
local requested=script:GetAttribute("ThemeId")
local results={}
for _,id in {"WildRiver","Sewer","HauntedMansion","EgyptianOasis","LostOcean"} do
 if requested and requested~=id then continue end
 local map=game.ServerStorage.Maps:FindFirstChild(id)
 assert(map,"Missing map: "..id)
 if map.Scenery:FindFirstChild("ThemeDetail") then
  table.insert(results,id..": existing ThemeDetail preserved")
  continue
 end
 local t=themes[id]
 local route=Route.new(map.RouteNodes)
 local detail=Instance.new("Folder");detail.Name="ThemeDetail";detail:SetAttribute("Version",1);detail.Parent=map.Scenery
 local count=0;local batchNumber=0;local batch
 local function flush()
  if batch then batch.Parent=detail;batch=nil;task.wait() end
 end
 local function part(name,size,cf,color,material,shape)
  assert(count<700,id.." exceeded scenery budget")
  if not batch then batchNumber+=1;batch=Instance.new("Folder");batch.Name=string.format("DetailBatch%02d",batchNumber) end
  local p=Instance.new(shape=="Wedge" and "WedgePart" or "Part")
  p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=Enum.Material[material or "SmoothPlastic"]
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=true
  if shape=="Ball" then p.Shape=Enum.PartType.Ball elseif shape=="Cylinder" then p.Shape=Enum.PartType.Cylinder end
  p.Parent=batch;count+=1
  if count%100==0 then flush() end
  return p
 end
 local function frame(d)
  local f=route:sample(d);local y=f.Position.Y
  for i,s in route.segments do
   if d<=s.start+s.length or i==#route.segments then
    local pool=map.WaterLevels:FindFirstChild("Pool"..i)
    if pool then y=pool:GetAttribute("SurfaceHeight") end
    break
   end
  end
  return CFrame.new(f.Position.X,y,f.Position.Z)*f.Rotation
 end
 local function beam(name,a,b,width,color,material)
  return part(name,V(width,width,(b-a).Magnitude),CFrame.lookAt((a+b)/2,b),color,material)
 end
 local function line(name,f,a,b,width,color,material)
  return beam(name,f:PointToWorldSpace(a),f:PointToWorldSpace(b),width,color,material)
 end
 local function upright(name,f,height,radius,color,material)
  return part(name,V(height,radius*2,radius*2),f*CFrame.Angles(0,0,math.pi/2),color,material,"Cylinder")
 end
 local function tree(f,height,palm)
  upright("RootedTrunk",f*CFrame.new(0,height/2,0),height,2.5,C(88,64,43),"Wood")
  if palm then
   for i=1,5 do
    part("PalmCrownFrond",V(7,2,26),f*CFrame.new(0,height,0)*CFrame.Angles(.2,i*math.pi*.4,0)*CFrame.new(0,0,10),C(66,116,63),"Grass","Wedge")
   end
  else
   part("ForestCanopy",V(height*.9,height*.75,height*.9),f*CFrame.new(0,height,0),C(45,91,53),"Grass","Ball")
   part("SunlitCanopy",V(height*.65,height*.7,height*.65),f*CFrame.new(5,height*1.25,1),C(69,116,61),"Grass","Ball")
  end
 end
 local function arch(name,f,rx,ry,color,material,segments)
  for n=0,segments-1 do
   local a,b=n*math.pi/segments,(n+1)*math.pi/segments
   line(name,f,V(math.cos(a)*rx,math.sin(a)*ry,0),V(math.cos(b)*rx,math.sin(b)*ry,0),4,color,material)
  end
 end
 -- Broad exterior ground supports foliage and architecture while leaving the full existing waterway clear.
 if id=="WildRiver" or id=="HauntedMansion" or id=="EgyptianOasis" then
  for _,s in route.segments do
   local f=frame(s.start+s.length/2)
   for _,side in {-1,1} do
    part("ContinuousOuterGround",V(150,24,s.length+18),f*CFrame.new(side*(t.width/2+78),-5,0),t.land,t.material)
   end
  end
 end
 if id=="WildRiver" then
  for d=130,route.length-100,170 do
   for _,side in {-1,1} do
    local f=frame(d)*CFrame.new(side*(125+(math.floor(d/170)%3)*17),7,0)
    tree(f,29+(math.floor(d/170)%4)*6,false)
   end
  end
  for d=330,route.length-150,330 do
   for _,side in {-1,1} do
    local f=frame(d)*CFrame.new(side*181,0,0)
    part("WoodlandOutcrop",V(72,45,80),f*CFrame.new(0,11,0)*CFrame.Angles(0,.3,side*.1),C(91,108,96),"Rock","Wedge")
    part("MossyRockCrown",V(57,20,66),f*CFrame.new(-side*10,28,0),C(81,111,71),"Grass","Ball")
   end
  end
  local falls=map.Scenery:FindFirstChild("WaterfallCurtain")
  if falls then
   for n=-6,6 do
    local f=falls.CFrame*CFrame.new(n*12,-14,-10+(n%3)*4)
    local foam=part("FallsFoam",V(18,2,16),f,C(204,236,227),"Glass","Ball");foam.Transparency=.25
   end
  end
 elseif id=="Sewer" then
  local rust=C(130,81,49);local steel=C(95,109,101)
  for d=250,route.length-100,420 do
   local f=frame(d)
   arch("ConnectedVaultRib",f*CFrame.new(0,5,0),58,43,steel,"CorrodedMetal",8)
   for _,side in {-1,1} do
    line("CatwalkHandrail",f,V(side*42,16,-85),V(side*42,16,85),1.2,rust,"Metal")
    for _,z in {-75,75} do line("HandrailPost",f,V(side*42,8,z),V(side*42,16,z),1.2,rust,"Metal") end
    part("WallDampPatch",V(.3,17,42),f*CFrame.new(side*44.8,1,15),C(48,75,46),"Grass")
   end
  end
  for d=650,route.length-150,850 do
   local f=frame(d)*CFrame.new(41,11,0)
   for _,z in {-5,5} do line("LadderRail",f,V(0,0,z),V(0,28,z),1.3,rust,"Metal") end
   for y=2,26,4 do line("LadderRung",f,V(0,y,-5),V(0,y,5),1,rust,"Metal") end
  end
  for _,d in {1200,3400,5500} do
   local f=frame(d)*CFrame.new(-25,13,0)
   for n=0,11 do
    local a,b=n*math.pi/6,(n+1)*math.pi/6
    line("FanGuardRim",f,V(math.cos(a)*26,math.sin(a)*26,1),V(math.cos(b)*26,math.sin(b)*26,1),2,steel,"Metal")
   end
   part("FanMotor",V(8,8,6),f*CFrame.new(0,0,2),rust,"Metal","Ball")
   for n=0,3 do
    part("FanStatorVane",V(8,21,2),f*CFrame.new(0,0,4)*CFrame.Angles(0,0,n*math.pi/2+.35)*CFrame.new(0,12,0),steel,"CorrodedMetal","Wedge")
   end
  end
  local out=frame(route.length-90)
  arch("GiantOutfallArch",out*CFrame.new(0,-2,0),70,67,C(98,111,104),"Concrete",12)
  for _,side in {-1,1} do
   part("OutfallButtress",V(25,65,45),out*CFrame.new(side*73,22,0),C(72,81,77),"Concrete","Wedge")
  end
  for _,d in {2550,2750,2950} do
   local f=frame(d)*CFrame.new(98,0,0)
   upright("TreatmentTankBase",f*CFrame.new(0,12,0),40,30,C(72,87,81),"Metal")
   upright("TankRim",f*CFrame.new(0,33,0),3,32,rust,"CorrodedMetal")
   part("SludgeSurface",V(55,1,55),f*CFrame.new(0,35,0),C(81,116,49),"Glass","Ball")
  end
 elseif id=="HauntedMansion" then
  local wood=C(80,47,38);local brass=C(157,116,51)
  for d=1750,route.length-650,600 do
   local f=frame(d)
   for _,side in {-1,1} do
    local room=f*CFrame.new(side*57,7,0)*CFrame.Angles(0,side*math.pi/2,0)
    part("AntiqueTableTop",V(16,2,10),room*CFrame.new(0,4,0),wood,"WoodPlanks")
    for _,x in {-6,6} do for _,z in {-3,3} do
     part("CarvedTableLeg",V(1.5,9,1.5),room*CFrame.new(x,-1,z),wood,"Wood")
    end end
    local chair=room*CFrame.new(0,-1,11)
    part("ChairSeat",V(8,2,8),chair,wood,"Wood")
    part("ChairBack",V(8,14,2),chair*CFrame.new(0,6,3),wood,"Wood")
    for _,x in {-3,3} do part("ChairLeg",V(1.5,7,7),chair*CFrame.new(x,-4,0),wood,"Wood") end
    upright("CandleHolder",room*CFrame.new(0,6,0),2,2,brass,"Metal")
    upright("WaxCandle",room*CFrame.new(0,9,0),5,.7,C(217,201,164),"SmoothPlastic")
    part("CandleFlame",V(1.1,2.2,1.1),room*CFrame.new(0,12,0),C(255,195,100),"Neon","Ball")
    part("CurtainPelmet",V(3,3,35),f*CFrame.new(side*68,40,45),brass,"Wood")
    part("TornVelvetCurtain",V(3,26,13),f*CFrame.new(side*67,27,36)*CFrame.Angles(.08,0,.05),C(76,28,43),"Fabric","Wedge")
    for n=1,2 do
     line("WebCrossThread",f,V(side*65,40,70),V(side*(65-n*11),37-n*6,53),.22,C(185,183,184),"Fabric")
    end
   end
  end
  for d=1650,route.length-550,340 do
   local f=frame(d)
   part("CeilingCrossbeam",V(144,4,6),f*CFrame.new(0,47,0),C(48,31,39),"Wood")
   part("ChandelierChain",V(.6,9,.6),f*CFrame.new(0,40,0),brass,"Metal")
   part("ChandelierRing",V(2,15,15),f*CFrame.new(0,34,0)*CFrame.Angles(0,0,math.pi/2),brass,"Metal","Cylinder")
  end
  for d=200,1400,180 do
   for _,side in {-1,1} do
    local f=frame(d)*CFrame.new(side*111,8,0)
    part("GraveSoilMound",V(22,4,35),f*CFrame.new(0,-2,0),C(48,44,44),"Ground","Ball")
    line("GraveCrossVertical",f,V(0,0,0),V(0,14,0),2,C(99,92,98),"Slate")
    line("GraveCrossHorizontal",f,V(-5,10,0),V(5,10,0),2,C(99,92,98),"Slate")
   end
  end
 elseif id=="EgyptianOasis" then
  for d=400,route.length-200,520 do
   for _,side in {-1,1} do
    local f=frame(d)*CFrame.new(side*195,8,0)
    part("WindCarvedDune",V(170,48,210),f*CFrame.Angles(0,side*.35,0),C(226,187,117),"Sand","Wedge")
   end
  end
  for _,d in {350,750,1150,1500} do
   for _,side in {-1,1} do tree(frame(d)*CFrame.new(side*145,8,0),38,true) end
  end
  for _,d in {1950,3520,5680,6900} do
   local f=frame(d)
   for _,side in {-1,1} do
    part("MonumentPylon",V(45,95,40),f*CFrame.new(side*109,39,0),C(197,150,78),"Sandstone","Wedge")
    part("GatewayCornice",V(53,9,46),f*CFrame.new(side*109,88,0),C(234,197,123),"Sandstone")
    part("GoldInlay",V(18,48,1),f*CFrame.new(side*109,43,-21),C(174,125,54),"Metal")
   end
   part("MonumentLintel",V(220,16,45),f*CFrame.new(0,86,0),C(215,175,101),"Sandstone")
  end
  -- Terraced pyramid wings surround the water entrance; the navigable centre remains open.
  local entrance=frame(3610)
  for n=0,6 do
   local half=112-n*12
   for _,side in {-1,1} do
    part("PyramidEntranceWing",V(half,18,210-n*20),entrance*CFrame.new(side*(89+half/2),n*18+4,55),C(207+n*3,161+n*3,89+n*3),"Sandstone")
   end
   if n>=4 then part("PyramidUpperCap",V(178,18,210-n*20),entrance*CFrame.new(0,n*18+4,55),C(217,176,104),"Sandstone") end
  end
  local sphinx=frame(1900)*CFrame.new(-155,0,0)
  for _,side in {-1,1} do
   part("SphinxHeaddress",V(10,33,27),sphinx*CFrame.new(side*16,37,-25),C(184,138,72),"Sandstone","Wedge")
   part("SphinxEye",V(5,2,1),sphinx*CFrame.new(side*6,43,-40.5),C(65,54,38),"Slate")
  end
  part("SphinxNose",V(5,9,7),sphinx*CFrame.new(0,37,-43),C(214,169,94),"Sandstone","Wedge")
  for d=5900,7200,420 do
   local f=frame(d)
   for _,side in {-1,1} do
    local cf=f*CFrame.new(side*119,7,0)
    part("TemplePlinth",V(29,8,29),cf,C(218,178,109),"Sandstone")
    upright("TempleFlutedColumn",cf*CFrame.new(0,32,0),58,9,C(209,168,95),"Sandstone")
    part("LotusCapital",V(28,10,28),cf*CFrame.new(0,63,0),C(231,195,129),"Sandstone","Ball")
   end
  end
 elseif id=="LostOcean" then
  for d=600,route.length-300,560 do
   local side=math.floor(d/560)%2==0 and 1 or -1
   local f=frame(d)*CFrame.new(side*235,-5,0)
   part("OffshoreIslandRock",V(150,55,170),f,C(77,94,94),"Rock","Ball")
   part("IslandGrassCap",V(112,12,130),f*CFrame.new(0,25,0),C(75,111,73),"Grass","Ball")
   tree(f*CFrame.new(0,29,0),28,true)
  end
  for d=700,route.length-200,300 do
   local side=math.floor(d/300)%2==0 and 1 or -1
   local f=frame(d)*CFrame.new(side*128,-7,0)
   local coral=C(151,91+math.floor(d/300)%3*18,79)
   for n=-1,1 do
    line("CoralBranch",f,V(0,0,0),V(n*7,8+math.abs(n)*3,n*4),1.6,coral,"Limestone")
    part("CoralTip",V(4,4,4),f*CFrame.new(n*7,8+math.abs(n)*3,n*4),coral,"Limestone","Ball")
   end
  end
  local wreck=frame(3300)*CFrame.new(110,0,0)*CFrame.Angles(0,.3,.2)
  for n=-4,4 do
   for _,side in {-1,1} do
    part("WreckHullPlanking",V(3,6,125),wreck*CFrame.new(side*(19+math.abs(n)*.5),n*2,0),C(72+n*3,54+n*2,39),"WoodPlanks")
   end
  end
  for _,z in {-45,0,40} do
   line("WreckCrossRib",wreck,V(-21,15,z),V(21,15,z),3,C(98,74,51),"Wood")
  end
  line("SaggingRigging",wreck,V(-22,18,-55),V(15,80,10),.7,C(70,64,55),"Fabric")
  line("SaggingRigging",wreck,V(15,80,10),V(21,15,65),.7,C(70,64,55),"Fabric")
  local sail=part("TornSail",V(35,42,1),wreck*CFrame.new(5,51,8)*CFrame.Angles(0,.2,-.2),C(164,155,124),"Fabric","Wedge");sail.Transparency=.12
  for d=4550,5500,250 do
   local f=frame(d)
   for _,side in {-1,1} do
    part("CaveStalactite",V(18,42,20),f*CFrame.new(side*105,51,0)*CFrame.Angles(0,0,math.pi),C(51,67,80),"Slate","Wedge")
    part("CaveLedge",V(35,18,95),f*CFrame.new(side*140,7,0),C(63,80,91),"Rock","Wedge")
   end
  end
  local beacon=frame(route.length-230)*CFrame.new(180,0,0)
  for n=0,11 do
   local a,b=n*math.pi/6,(n+1)*math.pi/6
   local pa,pb=V(math.cos(a)*19,105,math.sin(a)*19),V(math.cos(b)*19,105,math.sin(b)*19)
   line("LighthouseBalconyRail",beacon,pa,pb,1.3,C(69,73,75),"Metal")
   line("LighthouseBalconyPost",beacon,pa-V(0,6,0),pa,1,C(69,73,75),"Metal")
  end
  part("BeaconRoof",V(30,10,30),beacon*CFrame.new(0,123,0),C(107,54,49),"Slate","Wedge")
  for d=40,450,80 do
   local f=frame(d)*CFrame.new(105,6,0)
   for _,side in {-1,1} do
    upright("DockBollard",f*CFrame.new(side*12,3,0),9,2,C(62,60,49),"Wood")
   end
   part("DockCrate",V(11,11,11),f*CFrame.new(0,6,0),C(124,93,57),"WoodPlanks")
  end
 end
 flush()
 detail:SetAttribute("PartCount",count);detail:SetAttribute("Completed",true)
 table.insert(results,id..": "..count.." decorative parts")
end
return table.concat(results,"\n")
