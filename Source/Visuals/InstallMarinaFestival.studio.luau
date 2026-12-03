-- Edit-mode installer. Stage the new model before swapping the old marina.
assert(not game:GetService("RunService"):IsRunning(),"Install the marina in Edit mode")
local lobby=workspace:WaitForChild("PaddleLobby")
local deck=lobby:WaitForChild("Deck")
local board=lobby:WaitForChild("RoundBoard")
local display=board:WaitForChild("Display")
local status=display:WaitForChild("Status")
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local shop=shared:WaitForChild("ShopAssets")
local boxes=shared:WaitForChild("DrawBoxModels")
local prior=lobby:FindFirstChild("MarinaFestival")
assert(not prior or prior:GetAttribute("Installer")=="MarinaFestival","MarinaFestival name belongs to another model")
local revision=3
if prior and prior:GetAttribute("Revision")==revision and display:FindFirstChild("DepartureClock") then return "Marina festival already installed" end
local root=Instance.new("Model")
root.Name="MarinaFestival"
root:SetAttribute("Installer","MarinaFestival")
root:SetAttribute("Revision",revision)
local V=Vector3.new
local C=Color3.fromRGB
local wooden=Enum.Material.WoodPlanks
local metal=Enum.Material.Metal
local smooth=Enum.Material.SmoothPlastic
local navy,deep,blue,teal,aqua=C(21,48,66),C(26,77,99),C(29,119,181),C(18,168,160),C(75,218,203)
local yellow,copper,coral,cream=C(255,205,65),C(179,104,47),C(255,112,66),C(255,246,211)
local timber,sand,leaf=C(176,119,72),C(239,200,135),C(37,159,99)
local floor=deck.CFrame*CFrame.new(0,deck.Size.Y*.5,0)
local function at(x,y,z) return floor*CFrame.new(x,y,z) end
local function group(parent,name)
 local m=Instance.new("Model");m.Name=name;m.Parent=parent;return m
end
local function part(parent,name,size,cf,color,material,kind)
 local p=Instance.new(kind or "Part")
 p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or smooth
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Parent=parent;return p
end
local function block(parent,name,x,y,z,sx,sy,sz,color,material)
 return part(parent,name,V(sx,sy,sz),at(x,y,z),color,material)
end
local function rod(parent,name,a,b,r,color,material)
 local p=part(parent,name,V((b-a).Magnitude,r*2,r*2),CFrame.lookAt((a+b)/2,b)*CFrame.Angles(0,math.pi/2,0),color,material)
 p.Shape=Enum.PartType.Cylinder;return p
end
local function pole(parent,name,x,z,y1,y2,r,color,material)
 return rod(parent,name,at(x,y1,z).Position,at(x,y2,z).Position,r,color,material)
end
local function bar(parent,name,x1,y1,z1,x2,y2,z2,r,color)
 return rod(parent,name,at(x1,y1,z1).Position,at(x2,y2,z2).Position,r,color)
end
local function disc(parent,name,x,y,z,sx,sy,sz,color,material)
 local p=part(parent,name,V(sy,sx,sz),at(x,y,z)*CFrame.Angles(0,0,math.pi/2),color,material)
 p.Shape=Enum.PartType.Cylinder;return p
end
local function label(parent,name,text,x,y,w,h,color,font)
 local t=Instance.new("TextLabel");t.Name=name;t.Text=text;t.Size=UDim2.fromScale(w,h);t.Position=UDim2.fromScale(x,y)
 t.BackgroundTransparency=1;t.Font=font or Enum.Font.GothamBlack;t.TextColor3=color;t.TextScaled=true;t.Parent=parent
 return t
end
local function surface(p,face,w,h)
 local gui=Instance.new("SurfaceGui");gui.Name="Lettering";gui.Face=face;gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 gui.CanvasSize=Vector2.new(w,h);gui.LightInfluence=.15;gui.MaxDistance=650;gui.Parent=p;return gui
end
local function sign(parent,name,x,y,z,w,h,text,background,ink)
 local face=block(parent,name,x,y,z,w,h,.42,background)
 local front=surface(face,Enum.NormalId.Back,w*28,h*28)
 label(front,"Title",text,.04,.08,.92,.84,ink)
 if name=="MarinaHeader" or name=="RaisedShopSign" or name=="GalleryHeader" then
  local reverse=front:Clone();reverse.Name="ReverseLettering";reverse.Face=Enum.NormalId.Front;reverse.Parent=face
 end
 return face
end
local function model(parent,src,name,cf,maxSize)
 assert(src and src:IsA("Model"),"Missing display model: "..name)
 local m=src:Clone();m.Name=name
 for _,o in m:GetDescendants() do
  if o:IsA("BasePart") then o.Anchored=true;o.CanCollide=false;o.CanTouch=false;o.CanQuery=false
  elseif o:IsA("BaseScript") or o:IsA("ProximityPrompt") then o.Enabled=false end
 end
 local _,size=m:GetBoundingBox();m:ScaleTo(m:GetScale()*maxSize/math.max(size.X,size.Y,size.Z))
 local bounds=m:GetBoundingBox()
 m:PivotTo(cf*bounds:ToObjectSpace(m:GetPivot()));m.Parent=parent;return m
end
local function lamp(parent,name,x,y,z,color,range,brightness)
 local glass=block(parent,name,x,y,z,1.3,.75,1.3,cream,Enum.Material.Neon)
 local l=Instance.new("PointLight");l.Name="LocalLight";l.Color=color;l.Range=range;l.Brightness=brightness;l.Shadows=false;l.Parent=glass
end
local function triangle(parent,name,x,y,z,width,height,color,flip)
 return part(parent,name,V(.19,height,width),at(x,y,z)*CFrame.Angles(0,math.rad(flip and -90 or 90),0),color,nil,"WedgePart")
end

-- Stored outside Lighting. Only the lobby player's active camera receives these
-- presets, while racing, spectating, and map preview keep their map-authored lighting.
local look=Instance.new("Folder");look.Name="CameraLook";look.Parent=root
local color=Instance.new("ColorCorrectionEffect");color.Name="MarinaDaylight"
color.TintColor=C(255,250,239);color.Brightness=.018;color.Saturation=.12;color.Contrast=.045;color.Parent=look
local rays=Instance.new("SunRaysEffect");rays.Name="MarinaSunrays"
rays.Intensity=.035;rays.Spread=.62;rays.Parent=look

local plaza=group(root,"StartPlaza")
block(plaza,"PaintedDeck",0,.045,4,71,.075,61,C(206,157,98),wooden)
for _,side in {-1,1} do
 block(plaza,"RacingLane",side*35,.10,1,.32,.06,73,cream)
 block(plaza,"LaneAccent",side*34.4,.10,2,.20,.06,58,side<0 and teal or coral)
 -- Each pair points from the spawn lane toward the race gate.
 for _,z in {-21,24,35} do
  for _,d in {-1,1} do
   part(plaza,"DepartureChevron",V(4.2,.08,.68),at(side*17+d*1.6,.15,z)*CFrame.Angles(0,math.rad(-d*31),0),side<0 and teal or coral)
  end
 end
end
disc(plaza,"LogoShadow",0,.12,1,44,.10,29,deep)
disc(plaza,"LogoRim",0,.18,1,43,.09,28,cream)
disc(plaza,"LogoEnamel",0,.235,1,41.9,.08,27,teal)
local logo=block(plaza,"MarinaFloorLogo",0,.34,1,43,.06,27,teal)
logo.CFrame=logo.CFrame*CFrame.Angles(0,math.pi,0)
logo.Transparency=1
local emblem=Instance.new("Decal")
emblem.Name="PaddlePanicWordmark"
emblem.Face=Enum.NormalId.Top
emblem.Texture="rbxassetid://84233770275628"
emblem.Parent=logo
for _,side in {-1,1} do
 for w=0,2 do
  for n=0,3 do
   local x1=side*(23+n*2.6);local x2=side*(25.6+n*2.6)
   local z1=1+w*1.9+(n%2==0 and 0 or 1.4);local z2=1+w*1.9+(n%2==0 and 1.4 or 0)
   bar(plaza,"WaveInlay",x1,.14,z1,x2,.14,z2,.18,w==1 and cream or teal)
  end
 end
end
for i=0,15 do
 for lane=0,1 do block(plaza,"StartChecker",-19+i*2.5,.16,-36+lane*2.1,2.5,.10,2.1,(i+lane)%2==0 and cream or navy) end
end

local gate=group(root,"DepartureArch")
for _,side in {-1,1} do
 local x=side*22
 block(gate,"Foot",x,.65,-49,6,1.3,5,deep)
 block(gate,"Tower",x,11,-49,2.6,22,2.8,navy,metal)
 block(gate,"SignalStripe",x,12,-47.5,1.5,18,.3,side<0 and teal or yellow)
 bar(gate,"GateBrace",x,18,-49,side*15,24,-49,.48,cream)
 pole(gate,"Mast",x,-49,22,33,.32,cream)
 triangle(gate,"SignalPennant",x+side*3.0,31,-49,6,3.4,side<0 and coral or teal,side>0)
 lamp(gate,"GateLamp",x,23,-46.7,yellow,16,.65)
end
block(gate,"TopBeam",0,24,-49,47,2.4,3,navy,metal)
sign(gate,"MarinaHeader",0,24.3,-47.2,37,3.2,"PADDLE PANIC  /  MARINA",teal,cream)
for i=0,8 do
 local x=-17+i*4.25;local drop=1.3*(1-(x/17)^2)
 bar(gate,"BuntingLine",x-2.1,22.9-drop,-47.1,x+2.1,22.9-drop,-47.1,.075,navy)
 triangle(gate,"SignalFlag",x,21.95-drop,-47.1,2.7,1.85,({cream,coral,yellow,aqua})[i%4+1],i%2==0)
end

local shack=group(root,"SurfSupplyShop")
block(shack,"Boardwalk",-59,.12,-17,36,.24,35,teal)
block(shack,"BackWall",-59,6.5,-32,32,13,1.4,C(225,191,134),wooden)
for _,x in {-75,-43} do
 block(shack,"FacadePost",x,8,-3,1.3,16,1.3,deep,metal)
 block(shack,"SidePanel",x,3,-21,1.0,6,22,C(215,169,109),wooden)
end
block(shack,"RoofTrim",-59,16,-18,36,1.5,31,navy)
for i=0,8 do
 local tint=i%2==0 and yellow or cream
 part(shack,"StripedAwning",V(4,.7,14),at(-75+i*4,15.1,-1.5)*CFrame.Angles(math.rad(10),0,0),tint)
 block(shack,"AwningValance",-75+i*4,13.8,5.1,3.97,1.5,.45,tint)
end
sign(shack,"RaisedShopSign",-59,20,-7.1,30,6.2,"SURF SUPPLY",deep,cream)
block(shack,"SignAccent",-59,16.65,-6.9,26,.65,.65,coral)
block(shack,"Counter",-58,2.1,-4,26,4,4.3,C(176,108,59),wooden)
block(shack,"CounterTop",-58,4.35,-4,27,.55,4.9,cream)
for i,id in {"BOX_NORMAL","BOX_PREMIUM","BOX_LEGENDARY"} do
 local x=-65+(i-1)*6.5
 disc(shack,"BoxPlinth",x,4.92,-3.7,4.35,.52,4.35,navy)
 model(shack,boxes:FindFirstChild(id),id,at(x,7.05,-3.7)*CFrame.Angles(0,math.rad(-18),0),4.45)
end
model(shack,shop.RacingKayak,"RentalKayak",at(-68,6.8,-24)*CFrame.Angles(0,math.pi/2,0),15)
model(shack,shop.WoodPaddle,"ShopPaddle",at(-65,10.7,-29)*CFrame.Angles(0,0,math.rad(16)),10)
for i=0,2 do
 local x=-56+i*4.2;local g=group(shack,"LifeJacket")
 bar(g,"Hanger",x-1,11,-29.8,x+1,11,-29.8,.12,navy)
 for _,d in {-1,1} do block(g,"FoamPanel",x+d*.7,8.65,-28.9,1.25,3.8,1,i%2==0 and coral or yellow) end
 block(g,"WaistBelt",x,8.25,-28.32,2.65,.45,.18,navy)
 block(g,"Reflector",x-.7,9.6,-28.34,1,.45,.16,cream)
end
lamp(shack,"ShopLight",-59,13.3,-9,cream,21,.8)

local gallery=group(root,"KayakGallery")
block(gallery,"GalleryDeck",59,.13,-17,37,.24,36,deep)
block(gallery,"GalleryBacking",59,6,-33.4,35,12,.85,blue)
sign(gallery,"GalleryHeader",59,13.7,-32.8,34,4.5,"KAYAK GALLERY",navy,cream)
for i,row in {{"RacingKayak","RACING"},{"DuckKayak","RUBBER DUCK"}} do
 local x=50+(i-1)*17.2
 block(gallery,"ExhibitBase",x,.9,-15.5,14,1.7,25,navy)
 block(gallery,"ExhibitInlay",x,1.86,-15.5,13.3,.32,24.2,i==1 and aqua or yellow)
 local asset=shop[row[1]]
 local _,size=asset:GetBoundingBox()
 local span=18;local h=size.Y*span/math.max(size.X,size.Y,size.Z)
 model(gallery,asset,row[1],at(x,2.1+h*.5,-15.5)*CFrame.Angles(0,math.rad(-15),0),span)
 sign(gallery,row[1].."Plate",x,2.5,-2.45,12.3,2.3,row[2],navy,cream)
 pole(gallery,"ExhibitLightStand",x+5,-27,0,11,.21,navy)
 lamp(gallery,"ExhibitLamp",x+5,11,-27,cream,16,.72)
end
for _,x in {48,55} do pole(gallery,"RackLeg",x,-30,0,7,.24,timber) end
bar(gallery,"PaddleRack",47,6.9,-30,57,6.9,-30,.24,cream)
for i,id in {"WoodPaddle","GoldPaddle"} do model(gallery,shop[id],id,at(48+i*2.3,6.4,-29)*CFrame.Angles(0,0,math.rad(68)),7.8) end
local cup=group(gallery,"RegattaTrophy")
block(cup,"Plinth",68,1.5,-28.7,5,3,4,navy)
pole(cup,"Base",68,-28.7,3,3.55,1.8,yellow,metal)
pole(cup,"Stem",68,-28.7,3.55,5,.42,yellow,metal)
pole(cup,"CupBowl",68,-28.7,5,6.9,1.4,yellow,metal)
pole(cup,"Rim",68,-28.7,6.85,7.2,1.65,cream,metal)
for _,d in {-1,1} do
 bar(cup,"Handle",68+d*1.2,6.7,-28.7,68+d*2.2,6.8,-28.7,.18,yellow)
 bar(cup,"Handle",68+d*2.2,6.8,-28.7,68+d*2.2,5.55,-28.7,.18,yellow)
 bar(cup,"Handle",68+d*2.2,5.55,-28.7,68+d*1.3,5.35,-28.7,.18,yellow)
end

local waterfront=group(root,"Waterfront")
block(waterfront,"Lagoon",0,-28.35,13,310,.18,238,C(29,164,177),Enum.Material.Glass).Transparency=.19
local function palm(parent,x,y,z,h,lean)
 local m=group(parent,"Palm")
 bar(m,"Trunk",x,y,z,x+lean*.4,y+h*.55,z,.52,timber)
 bar(m,"CrownTrunk",x+lean*.4,y+h*.55,z,x+lean,y+h,z+.35,.42,timber)
 for i=1,7 do
  local cf=at(x+lean,y+h,z+.35)*CFrame.Angles(0,i*math.pi*2/7,0)
  part(m,"FanLeaf",V(2.65,.72,h*.41),cf*CFrame.Angles(-.18,0,0)*CFrame.new(0,0,-h*.17),i%2==0 and leaf or C(65,185,111),nil,"WedgePart")
  part(m,"LeafTip",V(2,.45,h*.29),cf*CFrame.new(0,-.5,-h*.31)*CFrame.Angles(-.40,0,0)*CFrame.new(0,0,-h*.10),C(34,143,86),nil,"WedgePart")
 end
end
local function planter(parent,x,z)
 disc(parent,"Planter",x,.8,z,5.2,1.6,5.2,cream)
 disc(parent,"PotRim",x,1.65,z,5.45,.44,5.45,teal)
 disc(parent,"Soil",x,1.91,z,4.35,.13,4.35,timber)
 for i=1,4 do
  local a=i*math.pi/2
  part(parent,"PlantLeaf",V(1.1,.55,2.4),at(x+math.sin(a),2.7,z+math.cos(a))*CFrame.Angles(0,a,0)*CFrame.Angles(-.5,0,0),leaf,nil,"WedgePart")
 end
end
local function bench(parent,x,z,yaw)
 local cf=at(x,0,z)*CFrame.Angles(0,yaw,0)
 for j=-1,1 do part(parent,"TimberSlat",V(12,.42,.65),cf*CFrame.new(0,2,j*.78),timber,wooden) end
 for _,dx in {-4.6,4.6} do
  part(parent,"BenchFrame",V(.45,2.5,2.2),cf*CFrame.new(dx,1.25,0),deep,metal)
  part(parent,"BackSupport",V(.45,3.5,.45),cf*CFrame.new(dx,2.4,-1.15),deep,metal)
 end
 part(parent,"SeatBack",V(12,1.4,.52),cf*CFrame.new(0,3.6,-1.2),cream,wooden)
end
for _,side in {-1,1} do
 local rest=group(root,side<0 and "SunDeck" or "RegattaLounge")
 local x=side*59
 disc(rest,"TerraceInlay",x,.09,30,34,.12,28,side<0 and C(76,180,171) or C(226,160,86))
 bench(rest,x,23,0);bench(rest,x,37,math.pi)
 disc(rest,"Table",x,3,30,6,.5,6,cream);pole(rest,"TablePost",x,30,0,2.8,.55,navy)
 pole(rest,"ParasolPole",x,30,0,12,.24,navy)
 -- Eight bright sailcloth panels meet at a single mast head.
 for i=0,7 do
  local a=i*math.pi/4
  part(rest,"ParasolPanel",V(3.8,2.4,5.6),at(x,11.1,30)*CFrame.Angles(0,a,0)*CFrame.new(0,0,2.4),i%2==0 and cream or (side<0 and yellow or teal),nil,"WedgePart")
 end
 pole(rest,"Finial",x,30,12,13,.28,coral,metal)
 planter(rest,x-side*15,17);planter(rest,x+side*13,42)
 for _,z in {-40,5,46} do
  local px=side*77
  disc(rest,"TreeBox",px,1,z,7,2,7,deep)
  palm(rest,px,2,z,z==5 and 18 or 15,side*1.5)
 end
 for _,z in {-46,-14,20,49} do
  local px=side*80
  pole(waterfront,"DockPiling",px,z,-27.8,3.3,1.15,timber,Enum.Material.Wood)
  pole(waterfront,"PaintedCap",px,z,3.3,4.0,1.28,cream)
 end
 for _,z in {-37,-7,24} do
  local px=side*80
  bar(waterfront,"MooringRope",px,3.1,z,px,2.15,z+6,.105,sand)
  bar(waterfront,"MooringRope",px,2.15,z+6,px,3.1,z+12,.105,sand)
  pole(waterfront,"Bollard",side*76,z,0,2.2,.48,navy,metal)
  pole(waterfront,"BollardHead",side*76,z,2.2,2.55,.75,cream,metal)
 end
 for i=1,4 do
  local bx=side*(91+i*2.1);local bz=-35+i*14.5
  disc(waterfront,"BuoyFloat",bx,-27.7,bz,3,1.7,3,coral)
  pole(waterfront,"BuoyStripe",bx,bz,-27,-26.4,.86,cream)
  pole(waterfront,"BuoyCap",bx,bz,-26.4,-25.9,.52,coral)
 end
end
local horizon=group(root,"MarinaHorizon")
local function island(x,z,w)
 disc(horizon,"Reef",x,-28.15,z,w*1.22,.85,w*.68,C(88,201,184))
 disc(horizon,"Sandbar",x,-26.2,z,w,3.6,w*.54,sand)
 disc(horizon,"Grass",x+2,-24.2,z,w*.80,1.48,w*.43,C(96,177,100))
 for i=-1,1 do
  part(horizon,"Headland",V(w*.28,6+i*1.1,w*.23),at(x+i*w*.23,-23,z-3)*CFrame.Angles(0,i*.6,0),i%2==0 and C(100,135,127) or C(133,158,132),nil,"WedgePart")
 end
end
island(-105,-58,49);island(111,-58,57)
for _,row in {{-117,-58,18},{-99,-56,15},{103,-60,16},{121,-55,19}} do palm(horizon,row[1],-23.5,row[2],row[3],2) end
local lighthouse=group(horizon,"HarbourLight")
pole(lighthouse,"Footing",107,-55,-24,-21,5.5,cream)
for i=0,3 do pole(lighthouse,"StripedTower",107,-55,-21+i*5,-16+i*5,3.6-i*.26,i%2==0 and cream or coral) end
pole(lighthouse,"LanternDeck",107,-55,-1,0,4.0,navy)
pole(lighthouse,"Lantern",107,-55,0,3.6,2,cream,Enum.Material.Neon)
for _,dx in {-1.7,1.7} do for _,dz in {-1.7,1.7} do pole(lighthouse,"LanternFrame",107+dx,-55+dz,0,3.9,.16,navy) end end
pole(lighthouse,"Roof",107,-55,3.65,4.8,3.3,coral)
pole(lighthouse,"Finial",107,-55,4.7,6.4,.24,yellow)
for i,row in {{-91,-17,cream,teal},{93,20,cream,coral}} do
 local x,z=row[1],row[2];local yacht=group(horizon,"SailingYacht"..i)
 disc(yacht,"Hull",x,-27.2,z,8,2.4,21,deep)
 disc(yacht,"Gunwale",x,-25.9,z,7.9,.65,20.7,cream)
 block(yacht,"Cabin",x,-24.35,z+1,4,2.55,7,teal)
 pole(yacht,"Mast",x,z,-25.8,-6,.17,navy,metal)
 local cf=at(x,-15.9,z)*CFrame.Angles(0,math.rad(15*i),0)
 part(yacht,"Mainsail",V(.20,17,9),cf*CFrame.new(0,0,4.8),row[3],nil,"WedgePart")
 part(yacht,"Jib",V(.20,11,6),cf*CFrame.new(0,-3,-3.5)*CFrame.Angles(0,math.pi,0),row[4],nil,"WedgePart")
end

-- Keep the original physical deck, boundary walls, spawn, and game-owned status label.
-- An earlier editable art pass is archived once, with its original descendants intact.
local former=lobby:FindFirstChild("MarinaVisuals") or lobby:FindFirstChild("ResortVisuals")
if former then
 local archive=game.ServerStorage:FindFirstChild("BeforeMarinaFestival")
 if not archive then archive=Instance.new("Folder");archive.Name="BeforeMarinaFestival";archive.Parent=game.ServerStorage end
 assert(not archive:FindFirstChild(former.Name),"Archived marina already exists; inspect duplicate legacy model")
 former.Parent=archive
end
deck.Color=C(189,140,91);deck.Material=wooden
for _,p in lobby:GetChildren() do
 if p:IsA("BasePart") and (p.Name=="SideRail" or p.Name=="EndRail") then p.Color=cream end
end
board.Color=navy;board.Material=smooth
board.Size=V(39,12.0,1.05);board.CFrame=at(0,13,-49)
display.Face=Enum.NormalId.Back;display.CanvasSize=Vector2.new(1170,360)
display.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize;display.LightInfluence=.10;display.MaxDistance=650
for _,n in {"DepartureTitle","CrewTitle","DepartureClock","RacerCount","Divider"} do
 local old=display:FindFirstChild(n);if old then old:Destroy() end
end
status.Position=UDim2.fromScale(.04,.72);status.Size=UDim2.fromScale(.92,.22)
status.BackgroundTransparency=1;status.TextScaled=true;status.TextColor3=cream;status.Font=Enum.Font.GothamBold
status.Text="WAITING FOR RACERS"
label(display,"DepartureTitle","NEXT RACE",.025,.065,.56,.17,aqua)
label(display,"CrewTitle","RACERS",.64,.065,.32,.17,aqua)
label(display,"DepartureClock","--:--",.025,.23,.56,.45,yellow)
label(display,"RacerCount","0",.64,.23,.32,.45,cream)
local divider=Instance.new("Frame");divider.Name="Divider";divider.BorderSizePixel=0;divider.BackgroundColor3=teal;divider.Position=UDim2.fromScale(.61,.10);divider.Size=UDim2.fromScale(.006,.52);divider.Parent=display
if prior then prior:Destroy() end
root.Parent=lobby
return {installed=root:GetFullName(),revision=revision,descendants=#root:GetDescendants()}
