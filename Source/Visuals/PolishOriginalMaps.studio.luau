-- Edit-mode authoring only. Persistent models remain editable in Studio.
local shared=game.ReplicatedStorage.PaddlePanic
local V=Vector3.new
local C=Color3.fromRGB
local navy=C(19,43,57)
local cream=C(255,244,208)
local teal=C(24,201,173)
local orange=C(255,126,62)
local function part(parent,name,size,cf,color,material,class)
 local p=Instance.new(class or 'Part')
 p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or Enum.Material.SmoothPlastic
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=true
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent
 return p
end
local function folder(parent,name,class)
 local f=Instance.new(class or 'Folder');f.Name=name;f.Parent=parent;return f
end
local function sign(parent,name,cf,size,text,color)
 local p=part(parent,name,size,cf,color or navy)
 local g=Instance.new('SurfaceGui');g.Name='Display';g.Face=Enum.NormalId.Front;g.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;g.PixelsPerStud=28;g.Parent=p
 local t=Instance.new('TextLabel');t.Name='Label';t.Size=UDim2.fromScale(.92,.88);t.Position=UDim2.fromScale(.04,.06);t.BackgroundTransparency=1;t.Font=Enum.Font.GothamBold;t.TextScaled=true;t.TextWrapped=true;t.TextColor3=cream;t.Text=text;t.Parent=g
 return p
end

local splash=shared.VisualAssets.Effects.Splash
local palettes={TropicalIsland={C(244,209,132),C(40,159,95),teal},RapidCanyon={C(176,105,64),C(44,110,69),C(81,200,221)},FrozenOcean={C(220,246,255),C(101,182,219),C(135,236,255)},FloodedCity={C(88,113,130),C(71,167,159),C(255,185,76)},PirateBay={C(214,177,113),C(68,131,95),C(239,103,67)},StormySea={C(66,82,110),C(95,121,152),C(125,220,255)},VolcanicIsland={C(54,52,65),C(85,65,72),C(255,112,43)}}
for _,map in game.ServerStorage.Maps:GetChildren() do
 local palette=palettes[map.Name]
 if not palette then continue end
 local d=folder(map,'Visuals','Model')
 for _,p in map.Scenery:GetChildren() do
  if p:IsA('BasePart') then
   if p.Name=='Shore' or p.Name=='RouteIsland' or p.Name=='IslandTip' then p.Color=palette[1] end
   if p.Name=='PalmLeaf' then p.Color=palette[2] end
  end
 end
 -- Mark the actual race gates; old cosmetic arches are preserved as scenery.
 for _,gate in map.Checkpoints:GetChildren() do
  local finish=gate.Name=='Finish'
  local cf=gate.CFrame
  for _,side in {-1,1} do
   part(d,'GateBuoy',V(5,6,5),cf*CFrame.new(side*112,-5,0),finish and orange or teal)
   part(d,'GatePole',V(.8,27,.8),cf*CFrame.new(side*112,8,0),cream)
   part(d,'GatePennant',V(7,4,.2),cf*CFrame.new(side*109,20,0),finish and orange or teal)
  end
  if finish then
   sign(d,'FinishBanner',cf*CFrame.new(0,24,0)*CFrame.Angles(0,math.pi,0),V(224,8,1),'F I N I S H',navy)
   for i=-6,6 do part(d,'FinishCheck',V(8,3,1.1),cf*CFrame.new(i*16,19,0),i%2==0 and cream or navy) end
  else
   sign(d,'CheckpointNumber',cf*CFrame.new(-111,15,-.6)*CFrame.Angles(0,math.pi,0),V(9,5,.3),string.match(gate.Name,'%d+') or 'CP',navy)
  end
 end
 local start=map.Start.CFrame
 sign(d,'StartBanner',start*CFrame.new(0,32,0)*CFrame.Angles(0,math.pi,0),V(224,8,1),'PADDLE PANIC!   /   START',teal)
 for _,side in {-1,1} do part(d,'StartTower',V(4,37,4),start*CFrame.new(side*114,14,0),cream) end
 local islandIndex=0
 for _,island in map.Scenery:GetChildren() do
  if island.Name=='RouteIsland' then
   islandIndex+=1
   local cf=island.CFrame
   local scale=1+(islandIndex%3)*.22
   for j=1,3 do
    local p=part(d,'FacetedShoreRock',V(19,12+j*5,22)*scale,cf*CFrame.new((j%2==0 and -1 or 1)*10,6,-65+j*35)*CFrame.Angles(.12*j,.7*j,.1*j),palette[1]:Lerp(palette[2],.18*j),nil,'WedgePart')
   end
   if map.Name=='TropicalIsland' or map.Name=='RapidCanyon' or map.Name=='PirateBay' then
    for j=1,2 do
     local trunk=cf*CFrame.new((j==1 and -1 or 1)*12,19,j*43-65)*CFrame.Angles(0,.8*j,.15)
     part(d,'PalmStem',V(2,28,2),trunk,C(125,85,48),Enum.Material.Wood)
     for k=1,5 do part(d,'PalmFrond',V(4,1,17),trunk*CFrame.new(0,14,0)*CFrame.Angles(.22,k*math.pi*2/5,0)*CFrame.new(0,0,-6),palette[2],nil,'WedgePart') end
    end
   elseif map.Name=='FrozenOcean' then
    part(d,'IceSpire',V(16,55,24),cf*CFrame.new(0,25,0)*CFrame.Angles(0,.4,0),palette[3],Enum.Material.Ice,'WedgePart')
    part(d,'SnowCap',V(24,8,27),cf*CFrame.new(0,5,-34),cream,Enum.Material.Snow)
   elseif map.Name=='FloodedCity' then
    part(d,'RoofGarden',V(21,2,18),cf*CFrame.new(0,50,0),palette[2],Enum.Material.Grass)
    sign(d,'CityBillboard',cf*CFrame.new(0,62,0),V(24,10,1),'PADDLE\nDISTRICT 07',palette[3])
   elseif map.Name=='StormySea' then
    part(d,'StormSpire',V(22,70,23),cf*CFrame.new(0,30,0)*CFrame.Angles(.1,.3,.1),palette[1],Enum.Material.Slate,'WedgePart')
   elseif map.Name=='VolcanicIsland' then
    part(d,'LavaGlow',V(3,1,55),cf*CFrame.new(0,8,0),palette[3],Enum.Material.Neon)
    local vent=part(d,'SmokeVent',V(4,2,4),cf*CFrame.new(0,10,-12),palette[1])
    local e=splash:Clone();e.Name='VentSmoke';e.Texture='rbxasset://textures/particles/smoke_main.dds';e.Color=ColorSequence.new(palette[1]);e.Rate=2;e.Lifetime=NumberRange.new(2,3);e.Speed=NumberRange.new(4,7);e.Acceleration=V(0,2,0);e.Size=NumberSequence.new(4,12);e.Parent=vent
   end
  end
 end
 for _,current in map.Currents:GetChildren() do
  for j=-1,1 do
   local cf=current.CFrame*CFrame.new(0,0,j*45)
   cf=CFrame.new(cf.Position.X,8.15,cf.Position.Z)*cf.Rotation
   for _,s in {-1,1} do local p=part(d,'FlowArrow',V(.7,.06,8),cf*CFrame.new(s*2,0,0)*CFrame.Angles(0,s*-.55,0),cream);p.Transparency=.4 end
  end
 end
 -- A unique landmark next to the starting shoreline, safely outside the course.
 local landmark=start*CFrame.new(180,0,-130)
 part(d,'LandmarkBase',V(60,9,60),landmark, palette[1])
 if map.Name=='TropicalIsland' or map.Name=='PirateBay' then
  part(d,'Lighthouse',V(16,65,16),landmark*CFrame.new(0,34,0),cream)
  part(d,'LighthouseBand',V(17,10,17),landmark*CFrame.new(0,43,0),palette[3])
  part(d,'Lantern',V(20,8,20),landmark*CFrame.new(0,71,0),palette[3],Enum.Material.Neon)
 elseif map.Name=='RapidCanyon' then
  for _,s in {-1,1} do part(d,'CanyonArchPillar',V(18,90,24),landmark*CFrame.new(s*22,45,0),palette[1],Enum.Material.Rock) end
  part(d,'CanyonArchCrown',V(62,15,25),landmark*CFrame.new(0,91,0),palette[1],Enum.Material.Rock)
 elseif map.Name=='FrozenOcean' then
  for j=1,3 do part(d,'GlacierLandmark',V(25,65+j*18,42),landmark*CFrame.new(j*18-36,36,0)*CFrame.Angles(0,j*.8,0),palette[3],Enum.Material.Glacier,'WedgePart') end
 elseif map.Name=='FloodedCity' then
  part(d,'ClockTower',V(22,100,22),landmark*CFrame.new(0,50,0),palette[1])
  sign(d,'TowerClock',landmark*CFrame.new(0,89,12)*CFrame.Angles(0,math.pi,0),V(18,18,1),'07\nRACE CITY',palette[3])
 elseif map.Name=='StormySea' then
  part(d,'BeaconTower',V(12,95,12),landmark*CFrame.new(0,48,0),cream)
  part(d,'StormBeacon',V(24,6,24),landmark*CFrame.new(0,99,0),palette[3],Enum.Material.Neon)
 else
  for _,s in {-1,1} do part(d,'VolcanoLandmark',V(40,100,65),landmark*CFrame.new(s*18,43,0)*CFrame.Angles(0,s*.5,0),palette[1],Enum.Material.Basalt,'WedgePart') end
  part(d,'CraterGlow',V(26,2,30),landmark*CFrame.new(0,78,0),palette[3],Enum.Material.Neon)
 end
 task.wait()
end
