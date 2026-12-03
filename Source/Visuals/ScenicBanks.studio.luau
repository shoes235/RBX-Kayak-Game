-- Edit-time scenery authoring. All additions are persistent and non-physical.
local V,C=Vector3.new,Color3.fromRGB
local palettes={
 TropicalIsland={C(239,211,146),C(42,144,82),C(84,193,91)},
 PirateBay={C(202,169,112),C(48,116,82),C(226,100,64)},
 RapidCanyon={C(164,101,64),C(201,142,85),C(62,128,74)},
 FrozenOcean={C(104,186,217),C(206,239,248),C(243,251,255)},
 VolcanicIsland={C(51,49,63),C(83,67,80),C(255,120,49)},
 StormySea={C(56,72,92),C(83,110,133),C(233,182,78)},
 FloodedCity={C(71,109,124),C(110,150,161),C(240,174,76)},
 WildRiver={C(75,104,83),C(45,115,68),C(96,160,74)},
 Sewer={C(80,102,91),C(118,91,61),C(213,185,67)},
 HauntedMansion={C(63,65,83),C(102,87,118),C(186,147,208)},
 EgyptianOasis={C(205,157,89),C(243,203,124),C(64,162,143)},
 LostOcean={C(62,117,134),C(101,163,170),C(225,140,111)},
}
local detailed={WildRiver=true,Sewer=true,HauntedMansion=true,EgyptianOasis=true,LostOcean=true}
local function part(parent,name,size,cf,color,material,wedge)
 local p=Instance.new(wedge and 'WedgePart' or 'Part')
 p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or Enum.Material.SmoothPlastic
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent
 return p
end
local function build(map)
 assert(not map:FindFirstChild('ScenicBanks'),'ScenicBanks already authored: '..map.Name)
 local palette=palettes[map.Name];local model=Instance.new('Model');model.Name='ScenicBanks'
 local banks={}
 for _,p in map.Scenery:GetChildren() do
  if p:IsA('BasePart') and (p.Name=='Shore' or p.Name=='Bank' or (map.Name=='LostOcean' and p.Name=='Reef')) then table.insert(banks,p) end
 end
 local step=detailed[map.Name] and 16 or 10
 local clusters=0
 for index=1,#banks-1,2*step do
  local a,b=banks[index],banks[index+1]
  local across=b.Position-a.Position
  if across.Magnitude<1 then continue end
  for side,bank in {a,b} do
   clusters+=1
   local outward=across.Unit*(side==1 and -1 or 1)
   local pos=bank.Position+outward*(detailed[map.Name] and 3 or 24)
   pos=V(pos.X,bank.Position.Y+bank.Size.Y/2,pos.Z)
   local cf=CFrame.lookAt(pos,pos+bank.CFrame.LookVector)
   local function p(name,size,offset,color,mat,wedge)
    return part(model,name,size,cf*offset,color,mat,wedge)
   end
   local variety=clusters%3
   if not detailed[map.Name] then
    p('ShoreTerrace',V(58,12,74),CFrame.new(0,-7,0),palette[1],Enum.Material.Sand)
   end
   if map.Name=='TropicalIsland' or map.Name=='PirateBay' or map.Name=='WildRiver' then
    local h=22+variety*6
    p('LeaningTrunk',V(3,h,3),CFrame.new(4,h/2,0)*CFrame.Angles(0,0,.13),C(120,87,51),Enum.Material.Wood)
    if map.Name=='WildRiver' then
     for j=1,3 do p('LayeredCanopy',V(22-j*3,11,22-j*3),CFrame.new(4,h-7+j*4,0)*CFrame.Angles(0,j*.7,0),palette[2]:Lerp(palette[3],j/4),nil,true) end
    else
     for j=1,5 do p('PalmCrown',V(6,2,24),CFrame.new(1,h,0)*CFrame.Angles(-.23,j*math.pi*2/5,0)*CFrame.new(0,0,-8),palette[2]:Lerp(C(110,194,88),j/8),nil,true) end
    end
    for j=1,2 do p('ShoreBoulder',V(12,8+j*3,16),CFrame.new(j*12-19,4,j*15-22)*CFrame.Angles(0,j,0),palette[1]:Lerp(C(110,119,111),.3),Enum.Material.Slate,true) end
   elseif map.Name=='RapidCanyon' then
    for j=1,3 do
     local h=30+j*12+variety*8
     p('CanyonButtress',V(24,h,28),CFrame.new(j*13-26,h/2-6,j*17-34)*CFrame.Angles(0,j*.5,0),palette[1]:Lerp(palette[2],j/4),Enum.Material.Sandstone,true)
     p('SedimentLedge',V(26,4,30),CFrame.new(j*13-26,h*.45,j*17-34),palette[2],Enum.Material.Sandstone)
    end
   elseif map.Name=='FrozenOcean' then
    for j=1,3 do
     local h=24+j*12+variety*6
     p('GlacierFacet',V(17,h,24),CFrame.new(j*14-28,h/2-6,j*10-20)*CFrame.Angles(0,j*.7,0),palette[1]:Lerp(palette[2],j/4),Enum.Material.Ice,true)
    end
    p('SnowShelf',V(52,5,50),CFrame.new(0,1,0),palette[3],Enum.Material.Snow)
   elseif map.Name=='VolcanicIsland' or map.Name=='StormySea' then
    for j=1,3 do
     local h=24+j*12+variety*7
     p('BasaltPinnacle',V(18,h,25),CFrame.new(j*14-28,h/2-6,j*12-24)*CFrame.Angles(0,j*.8,0),palette[1]:Lerp(palette[2],j/4),Enum.Material.Slate,true)
    end
    if map.Name=='VolcanicIsland' then p('HotFissure',V(2,.4,35),CFrame.new(0,1,0)*CFrame.Angles(0,.4,0),palette[3],Enum.Material.Neon)
    else
     p('WarningBeacon',V(2,15,2),CFrame.new(-9,8,-12),palette[3],Enum.Material.Metal)
     p('BeaconLens',V(3,2,3),CFrame.new(-9,16,-12),palette[3],Enum.Material.Neon)
    end
   elseif map.Name=='FloodedCity' then
    local h=28+variety*17
    p('WaterfrontBuilding',V(30,h,34),CFrame.new(0,h/2,0),palette[1]:Lerp(palette[2],variety/3),Enum.Material.Concrete)
    p('RoofCornice',V(34,3,38),CFrame.new(0,h,0),palette[2],Enum.Material.Concrete)
    for j=1,3 do p('WindowRibbon',V(30.2,3,34.2),CFrame.new(0,j*h/4,0),palette[3],Enum.Material.Glass) end
    p('RoofTank',V(10,9,10),CFrame.new(4,h+6,3),C(67,81,89),Enum.Material.Metal)
   elseif map.Name=='EgyptianOasis' then
    p('CarvedObelisk',V(5,20,5),CFrame.new(0,10,0),palette[1],Enum.Material.Sandstone)
    p('ObeliskCrown',V(5,5,5),CFrame.new(0,22,0),palette[2],Enum.Material.Sandstone,true)
    for j=1,3 do p('TurquoiseInlay',V(5.1,1,5.1),CFrame.new(0,j*4,0),palette[3]) end
   elseif map.Name=='Sewer' then
    p('ServiceCrate',V(7,5,7),CFrame.new(0,2.5,0),palette[2],Enum.Material.Metal)
    p('HazardStripe',V(7.1,1.2,7.1),CFrame.new(0,3,0),palette[3])
   elseif map.Name=='HauntedMansion' then
    p('GravePlinth',V(8,2,8),CFrame.new(0,1,0),palette[1],Enum.Material.Slate)
    p('Memorial',V(4,9,3),CFrame.new(0,6,0),palette[2],Enum.Material.Slate)
    p('MemorialCross',V(8,1.5,3),CFrame.new(0,8,0),palette[2],Enum.Material.Slate)
   elseif map.Name=='LostOcean' then
    for j=1,3 do p('CoralSpire',V(4,8+j*3,5),CFrame.new(j*6-12,4+j,-j*4)*CFrame.Angles(0,j,.15),palette[3]:Lerp(palette[2],j/5),nil,true) end
   end
  end
 end
 model:SetAttribute('AuthoringVersion',1);model.Parent=map
 return {clusters=clusters,parts=#model:GetChildren()}
end
local result={}
for _,map in game.ServerStorage.Maps:GetChildren() do
 if palettes[map.Name] then result[map.Name]=build(map);task.wait() end
end
return result
