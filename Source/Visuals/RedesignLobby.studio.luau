-- Persistent Edit-mode authoring. Fixed-size dock, no population-based resizing.
local lobby=workspace.PaddleLobby
local V=Vector3.new
local C=Color3.fromRGB
local navy,cream,teal,orange=C(19,43,57),C(255,244,208),C(24,201,173),C(255,126,62)
assert(not lobby:FindFirstChild('MarinaVisuals'),'Marina already authored')
local old=lobby:FindFirstChild('ResortVisuals')
if old then old.Parent=game.ServerStorage.BeforeLobbyRedesign end
local decor=Instance.new('Model');decor.Name='MarinaVisuals';decor.Parent=lobby
local function part(name,size,cf,color,material,class)
 local p=Instance.new(class or 'Part');p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 p.Material=material or Enum.Material.SmoothPlastic;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=decor;return p
end
local function sign(name,pos,size,text,color)
 local p=part(name,size,CFrame.new(pos)*CFrame.Angles(0,math.pi,0),color or navy)
 local g=Instance.new('SurfaceGui');g.Name='Display';g.Face=Enum.NormalId.Front;g.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;g.PixelsPerStud=32;g.Parent=p
 local t=Instance.new('TextLabel');t.Name='Label';t.Size=UDim2.fromScale(.9,.84);t.Position=UDim2.fromScale(.05,.08);t.BackgroundTransparency=1;t.Font=Enum.Font.GothamBold;t.TextColor3=cream;t.TextScaled=true;t.TextWrapped=true;t.Text=text;t.Parent=g
 return p
end
lobby.Deck.Size=V(164,3,112);lobby.Deck.Material=Enum.Material.WoodPlanks;lobby.Deck.Color=C(169,119,77)
for _,p in lobby:GetChildren() do
 if p.Name=='SideRail' then p.Size=V(2,4,112);p.Position=V(p.Position.X<0 and -82 or 82,38,175);p.Color=cream
 elseif p.Name=='EndRail' then p.Size=V(164,4,2);p.Position=V(0,38,p.Position.Z<175 and 119 or 231);p.Color=cream end
end
-- Keep the invisible safety walls aligned with the resized outer rails.
for _,wall in lobby.BoundaryWalls:GetChildren() do
 if wall:IsA('BasePart') then
  local side=wall.Name=='SideRailWall'
  local railName=side and 'SideRail' or 'EndRail'
  for _,rail in lobby:GetChildren() do
   if rail.Name==railName and ((side and rail.Position.X*wall.Position.X>0) or (not side and (rail.Position.Z-lobby.Deck.Position.Z)*(wall.Position.Z-lobby.Deck.Position.Z)>0)) then
    wall.Size=V(rail.Size.X,wall.Size.Y,rail.Size.Z)
    wall.Position=V(rail.Position.X,lobby.Deck.Position.Y+lobby.Deck.Size.Y/2+wall.Size.Y/2,rail.Position.Z)
    break
   end
  end
 end
end
lobby.LobbySpawn.CFrame=CFrame.new(0,35.7,205);lobby.LobbySpawn.Transparency=1
lobby.RoundBoard.CFrame=CFrame.new(0,47,123)*lobby.RoundBoard.CFrame.Rotation
lobby.RoundBoard.Size=V(36,12,1)
for _,x in {-20,20} do part('RoundBoardPillar',V(1.3,25,1.3),CFrame.new(x,47.5,123),navy) end
sign('MarinaTitle',V(0,59,123),V(44,6,1),'PADDLE PANIC!\nMARINA',teal)
sign('Controls',V(0,42,126),V(30,4,.5),'A / D · PADDLE    A + D · BALANCE\nE · BOARD    R · RESCUE    F · ITEM',navy)
-- The central 80 x 68 area stays clear; all facilities sit along its sides.
part('PlazaInset',V(78,.08,66),CFrame.new(0,35.55,175),C(192,145,93),Enum.Material.WoodPlanks)
for _,x in {-40,40} do part('WalkwayEdge',V(.25,.1,78),CFrame.new(x,35.6,175),cream) end
part('ArrivalStripe',V(56,.1,1),CFrame.new(0,35.6,211),teal)
for _,x in {-79,79} do for _,z in {122,157,195,228} do
 part('DockPiling',V(3,32,3),CFrame.new(x,19,z),C(101,70,49),Enum.Material.Wood)
 part('PilingCap',V(3.6,1,3.6),CFrame.new(x,40,z),teal)
end end
-- Shop kiosk with an open front and a clear approach from the plaza.
part('ShopFloor',V(30,.12,27),CFrame.new(-60,35.65,149),teal)
part('ShopBack',V(28,15,1),CFrame.new(-60,43,136),C(228,204,157),Enum.Material.WoodPlanks)
for _,x in {-74,-46} do part('ShopPost',V(1,19,1),CFrame.new(x,45,158),navy) end
part('ShopRoof',V(34,1.3,30),CFrame.new(-60,55,149),orange)
part('ShopCounter',V(24,4,3),CFrame.new(-60,38,155),C(121,85,59),Enum.Material.WoodPlanks)
sign('ShopSign',V(-60,51,161),V(25,5,.5),'GEAR SHACK\nOPEN THE SHOP MENU',navy)
-- Kayak gallery reuses the finished kayak and paddle assets.
part('GalleryFloor',V(34,.12,33),CFrame.new(60,35.65,150),navy)
sign('GallerySign',V(60,47,134),V(31,5,.5),'KAYAK GALLERY',teal)
for i,z in {146,159} do
 local boat=game.ServerStorage.PaddlePanicKayak:Clone();boat.Name='GalleryKayak'
 for _,p in boat:GetDescendants() do
  if p:IsA('BasePart') then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  elseif p:IsA('ProximityPrompt') then p.Enabled=false end
 end
 boat:PivotTo(CFrame.new(60,38,z)*CFrame.Angles(0,math.rad(90),0));boat.Parent=decor
 part('GalleryStand',V(15,1.5,6),CFrame.new(60,36.4,z),cream)
end
for _,x in {-69,-51,48,72} do
 local paddle=game.ReplicatedStorage.PaddlePanic.VisualAssets.DoublePaddle:Clone();paddle.Name='DisplayPaddle'
 for _,p in paddle:GetDescendants() do if p:IsA('BasePart') then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false end end
 paddle:PivotTo(CFrame.new(x,43,x<0 and 139 or 136)*CFrame.Angles(0,0,math.rad(72)));paddle.Parent=decor
end
-- Shaded resting areas at the rear corners, outside the main circulation lanes.
for _,x in {-60,60} do
 part('RestRug',V(30,.1,27),CFrame.new(x,35.6,204),teal)
 for _,z in {194,214} do
  part('BenchSeat',V(23,.7,3),CFrame.new(x,38,z),C(191,132,76),Enum.Material.WoodPlanks)
  part('BenchBack',V(23,3,.6),CFrame.new(x,39.2,z+(z<204 and -1.5 or 1.5)),cream)
  for _,dx in {-9,9} do part('BenchLeg',V(1,2.5,2),CFrame.new(x+dx,36.6,z),navy) end
 end
 part('Table',V(9,.6,5),CFrame.new(x,38.7,204),cream)
 part('TableBase',V(2,3,2),CFrame.new(x,37,204),navy)
 part('ShadePole',V(.7,18,.7),CFrame.new(x+12,44,204),navy)
 part('ShadeSail',V(29,.7,25),CFrame.new(x,53,204)*CFrame.Angles(0,0,x<0 and .05 or -.05),x<0 and teal or orange)
end
for _,x in {-75,75} do for _,z in {129,179,224} do
 part('Planter',V(8,3,8),CFrame.new(x,37,z),cream)
 local trunk=CFrame.new(x,47,z)*CFrame.Angles(0,0,x<0 and -.12 or .12)
 part('PalmTrunk',V(1.8,20,1.8),trunk,C(128,87,48),Enum.Material.Wood)
 for j=1,5 do part('PalmLeaf',V(3,.7,13),trunk*CFrame.new(0,10,0)*CFrame.Angles(.2,j*math.pi*2/5,0)*CFrame.new(0,0,-5),C(38,159,100),nil,'WedgePart') end
end end
for _,x in {-79,79} do
 part('FlagPole',V(.4,19,.4),CFrame.new(x,48,171),navy)
 part('Flag',V(6,3,.15),CFrame.new(x+3,55,171),x<0 and teal or orange)
 for i=0,7 do local a=i*math.pi/4;part('LifeRing',V(1,1.7,1),CFrame.new(x,40+math.sin(a)*2,184-math.cos(a)*2)*CFrame.Angles(a,0,0),i%2==0 and orange or cream) end
end
sign('LobbyGuide',V(0,40,225),V(27,5,.5),'WELCOME ABOARD\nSHOP · SERVERS · PARTY\nUSE THE LOBBY MENU',navy)
part('HarborWater',V(310,.25,240),CFrame.new(0,7,185),C(20,164,175),Enum.Material.Glass).Transparency=.25
return {deck=tostring(lobby.Deck.Size),decorParts=#decor:GetDescendants()}
