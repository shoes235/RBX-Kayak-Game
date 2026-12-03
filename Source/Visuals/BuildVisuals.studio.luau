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
assert(not shared:FindFirstChild('VisualAssets'),'Visuals already authored')
local assets=folder(shared,'VisualAssets')
local boat=game.ServerStorage.PaddlePanicKayak
local baseline=boat:Clone();baseline.Name='KayakBeforeVisuals';baseline.Parent=game.ServerStorage.VisualReference
local body=folder(boat,'Visual','Model')
local hull=boat.Hull
local function boatPart(name,size,cf,color,class)
 local p=part(body,name,size,hull.CFrame*cf,color,nil,class)
 p.Anchored=false;p.Massless=true
 local w=Instance.new('WeldConstraint');w.Part0=hull;w.Part1=p;w.Parent=p
 if color==orange then p:SetAttribute('TeamTint',true) end
 return p
end
hull.Transparency=1
for _,p in boat:GetChildren() do if p.Name=='EndCap' then p.Transparency=1 end end
boatPart('Deck',V(4.5,1.15,7),CFrame.new(),orange)
for _,endSign in {-1,1} do
 for _,side in {-1,1} do
  boatPart('TaperedHull',V(1.15,2.25,3.8),CFrame.new(side*1.125,0,endSign*5.4)*CFrame.Angles(0,endSign==1 and math.pi or 0,side*endSign*math.pi/2),orange,'WedgePart')
 end
 boatPart('CarryHandle',V(.85,.18,.25),CFrame.new(0,.75,endSign*6.45),navy)
 boatPart('DeckStripe',V(.55,.035,1.2),CFrame.new(0,.6,endSign*4.4),cream)
end
for _,side in {-1,1} do boatPart('Gunwale',V(.22,.22,7.1),CFrame.new(side*2.16,.65,0),navy) end
for i=1,2 do
 local z=boat['Seat'..i].Position.Z-hull.Position.Z
 boat['Seat'..i].Transparency=1
 boatPart('Cockpit'..i,V(2.05,.14,2.6),CFrame.new(0,.66,z),navy)
 boatPart('Cushion'..i,V(1.65,.16,1.6),CFrame.new(0,.77,z),C(44,69,77))
 boatPart('Backrest'..i,V(1.85,.95,.22),CFrame.new(0,1.12,z+.85)*CFrame.Angles(math.rad(-10),0,0),navy)
 for _,side in {-1,1} do boatPart('CockpitRim',V(.13,.13,2.65),CFrame.new(side*1.09,.83,z),cream) end
end
local cover=boatPart('SoloCargoCover',V(2.1,.3,2.65),CFrame.new(0,.92,-1.8),orange);cover.Transparency=1
local paddle=folder(assets,'DoublePaddle','Model')
local shaft=part(paddle,'Shaft',V(7.6,.14,.14),CFrame.new(),navy);paddle.PrimaryPart=shaft
for _,side in {-1,1} do
 local blade=part(paddle,side==-1 and 'LeftBlade' or 'RightBlade',V(2.35,.18,.95),CFrame.new(side*4.1,0,0),teal)
 local mesh=Instance.new('SpecialMesh');mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=blade
 local collar=part(paddle,'Collar',V(.3,.23,.23),CFrame.new(side*2.9,0,0),cream)
 local grip=Instance.new('Attachment');grip.Name=side==-1 and 'LeftGrip' or 'RightGrip';grip.Position=V(side*.95,0,0);grip.Parent=shaft
 local tip=Instance.new('Attachment');tip.Name=side==-1 and 'LeftTip' or 'RightTip';tip.Position=V(side*4.3,0,0);tip.Parent=shaft
end
for _,p in paddle:GetChildren() do if p:IsA('BasePart') then p.Anchored=false;p.Massless=true;if p~=shaft then local w=Instance.new('WeldConstraint');w.Part0=shaft;w.Part1=p;w.Parent=p end end end
local animations=folder(assets,'Animations')
for name,id in {Idle='106730302269425',PaddleLeft='109629499396325',PaddleRight='99876104228448'} do local a=Instance.new('Animation');a.Name=name;a.AnimationId='rbxassetid://'..id;a.Parent=animations end
return 'Kayak and paddle visual assets authored'
