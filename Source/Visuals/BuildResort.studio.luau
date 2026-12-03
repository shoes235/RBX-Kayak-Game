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

local boat=game.ServerStorage.PaddlePanicKayak
local lobby=workspace.PaddleLobby
local decor=folder(lobby,'ResortVisuals','Model')
lobby.Deck.Color=C(168,110,64);lobby.Deck.Material=Enum.Material.WoodPlanks
for _,p in lobby:GetChildren() do if p:IsA('BasePart') and (p.Name=='SideRail' or p.Name=='EndRail') then p.Color=cream;p.Material=Enum.Material.Wood end end
lobby.LobbySpawn.Transparency=1
for _,x in {-31,31} do for _,z in {154,175,196} do
 part(decor,'DockPiling',V(2.6,34,2.6),CFrame.new(x,20,z),C(104,67,45),Enum.Material.Wood)
 part(decor,'PilingCap',V(3,1,3),CFrame.new(x,39,z),teal)
end end
sign(decor,'ResortTitle',CFrame.new(0,57,153)*CFrame.Angles(0,math.pi,0),V(33,5,1),'PADDLE PANIC!  /  RACE RESORT',teal)
for _,x in {-17,17} do part(decor,'BoardPillar',V(1,18,1),CFrame.new(x,44,153),navy) end
for _,x in {-25,25} do
 part(decor,'CanopyPost',V(.7,10,.7),CFrame.new(x,40.5,166),navy)
 local roof=part(decor,'Sunshade',V(13,1,10),CFrame.new(x,46,166),x<0 and orange or teal)
 part(decor,'Bench',V(10,.6,2.4),CFrame.new(x,37,174),C(198,137,73),Enum.Material.WoodPlanks)
 part(decor,'BenchBack',V(10,2,.5),CFrame.new(x,38,175),cream)
end
sign(decor,'Controls',CFrame.new(-26,41,169)*CFrame.Angles(0,math.pi,0),V(12,6,.5),'HOW TO PADDLE\nA / D · LEFT / RIGHT\nBOTH · BALANCE\nR · RESCUE  |  E · BOARD',navy)
sign(decor,'ShopDisplay',CFrame.new(26,41,169)*CFrame.Angles(0,math.pi,0),V(12,6,.5),'GEAR SHACK\nSKINS & PADDLES\nVISIT SHOP MENU',navy)
sign(decor,'RecordDisplay',CFrame.new(-26,41,190)*CFrame.Angles(0,math.pi/2,0),V(12,6,.5),'RACE RECORDS\nRESULTS AFTER EACH ROUND\nBEST CREW · NEXT UP!',navy)
for i,x in {-18,18} do
 local display=boat:Clone();display.Name='DisplayKayak';for _,p in display:GetDescendants() do if p:IsA('BasePart') then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false elseif p:IsA('ProximityPrompt') then p.Enabled=false end end
 display:PivotTo(CFrame.new(x,37,187)*CFrame.Angles(0,math.rad(55),math.rad(12)));display.Parent=decor
end
for _,x in {-31,31} do
 part(decor,'FlagPole',V(.3,15,.3),CFrame.new(x,45,193),navy)
 part(decor,'ResortFlag',V(5,2.6,.15),CFrame.new(x+2.5,51,193),x<0 and teal or orange)
end
local water=part(decor,'ResortWater',V(250,.25,160),CFrame.new(0,7,210),C(20,164,175),Enum.Material.Glass);water.Transparency=.25


return 'Resort lobby decoration authored; existing collision boundaries retained'
