-- Review-only art. This does not populate ShopAssets or enable sales.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
assert(not workspace:FindFirstChild("ShopReview"),"Preserve existing review models")
local V,C,CF=Vector3.new,Color3.fromRGB,CFrame.new
local review=Instance.new("Folder");review.Name="ShopReview";review.Parent=workspace
local origin=V(0,350,0)
local navy=C(24,46,64)
local function part(model,name,size,position,color,kind,rotation,material)
 local p=Instance.new(kind or "Part");p.Name=name;p.Size=size;p.CFrame=CF(position)*(rotation or CFrame.identity)
 p.Color=color;p.Material=material or Enum.Material.SmoothPlastic
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true;p.RootPriority=-127
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=model
 return p
end
local function model(name)
 local m=Instance.new("Model");m.Name=name;m.WorldPivot=CFrame.identity;m:SetAttribute("Approved",false);return m
end
local function finish(m,index,category)
 m:SetAttribute("Category",category);m:SetAttribute("ReviewIndex",index)
 m:PivotTo(CF(origin+V((index%5)*19,math.floor(index/5)*0,math.floor(index/5)*23)))
 m.Parent=review
 return m
end
local function seats(m)
 local source=game.ServerStorage.PaddlePanicKayak
 for _,name in {"Cockpit1","Cushion1","Backrest1","Cockpit2","Cushion2","Backrest2","SoloCargoCover"} do
  local p=source.Visual[name]:Clone()
  for _,d in p:GetChildren() do if d:IsA("WeldConstraint") then d:Destroy() end end
  p.CFrame=source.Hull.CFrame:ToObjectSpace(p.CFrame);p.Anchored=true;p.CanCollide=false
  if name=="SoloCargoCover" then p:SetAttribute("SeatMode","Solo");p.Transparency=1
  elseif string.sub(name,-1)=="2" then p:SetAttribute("SeatMode","Duo") end
  p.Parent=m
 end
end
local function tapered(m,color,width,length)
 part(m,"Deck",V(width,1,7),V(0,0,0),color)
 for _,sign in {-1,1} do
  for _,side in {-1,1} do
   part(m,"PointedHull",V(1,width/2,length),V(side*width/4,0,sign*(3.5+length/2)),color,"WedgePart",CFrame.Angles(0,sign==1 and math.pi or 0,side*math.pi/2))
  end
 end
end
local m=model("RacingKayak")
tapered(m,C(231,76,45),4.3,3.6)
for _,side in {-1,1} do
 part(m,"RaisedRail",V(.22,.38,8.3),V(side*2,.6,0),navy)
 part(m,"SternFin",V(.12,.8,1.7),V(side*1.4,.7,5.1),navy,"WedgePart")
 part(m,"RacingStripe",V(.32,.035,3),V(side*.65,.55,-4.6),C(250,231,184))
end
seats(m);finish(m,0,"Kayak")
m=model("LogKayak")
for _,side in {-1,1} do
 local p=part(m,"CarvedLog",V(12.9,1.45,1.45),V(side*1.5,.05,0),C(125,77,41),"Part",CFrame.Angles(0,math.pi/2,0),Enum.Material.Wood);p.Shape=Enum.PartType.Cylinder
 for _,z in {-4,4} do
  local band=part(m,"RopeBand",V(.22,1.52,1.52),V(side*1.5,.05,z),C(211,180,114),"Part",CFrame.Angles(0,math.pi/2,0));band.Shape=Enum.PartType.Cylinder
 end
end
for i=-3,3 do part(m,"CrossPlank",V(3.15,.25,.85),V(0,.2,i),C(158+i*3,107,61),nil,nil,Enum.Material.Wood) end
seats(m);finish(m,1,"Kayak")
m=model("DuckKayak")
for i=0,11 do
 local a=i*math.pi/6;local pos=V(math.cos(a)*1.55,.2,math.sin(a)*5.3)
 local p=part(m,"TubeSegment",V(1.4,1.15,2.35),pos,C(255,210,46),"Part",CFrame.Angles(0,-a,0));p.Shape=Enum.PartType.Ball
end
part(m,"Floor",V(3.3,.35,8.5),V(0,-.2,0),C(247,181,35))
local head=part(m,"DuckHead",V(2,2,1.9),V(0,1.45,-5.3),C(255,218,52));head.Shape=Enum.PartType.Ball
part(m,"Beak",V(1.5,.4,1.1),V(0,1.15,-6.3),C(246,119,39),"WedgePart",CFrame.Angles(0,math.pi,0))
for _,side in {-1,1} do
 local eye=part(m,"Eye",V(.18,.28,.28),V(side*.93,1.7,-5.7),navy);eye.Shape=Enum.PartType.Ball
 part(m,"Wing",V(.45,.75,2.8),V(side*1.95,.8,.7),C(244,166,34),"WedgePart")
end
seats(m);finish(m,2,"Kayak")
m=model("GhostKayak")
tapered(m,C(60,112,112),4.25,3.1)
for _,side in {-1,1} do
 for _,z in {-4.2,-2,0,2,4.2} do part(m,"SpectralRib",V(.2,1.4,.24),V(side*2,.55,z),C(163,236,211),nil,CFrame.Angles(0,0,-side*.25)) end
 part(m,"GhostRail",V(.18,.18,10.6),V(side*2,1.2,0),C(135,227,209))
 part(m,"SplitProw",V(.25,1.5,2),V(side*.7,.85,-5.6),C(103,189,177),"WedgePart")
end
part(m,"SpectralMast",V(.18,3,.18),V(0,1.6,4.8),C(87,128,132))
for i=-1,1 do part(m,"TatteredPennant",V(.09,1.5-i*.15,.7),V(0,2.5,4.5+i*.7),C(161,236,207),"WedgePart",CFrame.Angles(0,math.pi/2,0)) end
seats(m);finish(m,3,"Kayak")
m=model("PirateKayak")
tapered(m,C(110,66,38),4.3,3.2)
for _,side in {-1,1} do
 part(m,"Bulwark",V(.3,1,9.5),V(side*2,.55,0),C(137,86,45),nil,nil,Enum.Material.Wood)
 part(m,"GoldRail",V(.34,.16,9.8),V(side*2,1.08,0),C(228,174,60))
 for _,z in {-3,0,3} do
  local port=part(m,"Porthole",V(.12,.47,.47),V(side*2.17,.65,z),navy);port.Shape=Enum.PartType.Cylinder
 end
end
part(m,"Mast",V(.25,4.4,.25),V(0,2.4,4.5),C(80,49,30),nil,nil,Enum.Material.Wood)
part(m,"SailYard",V(3.2,.17,.17),V(0,4,4.5),C(80,49,30))
part(m,"Sail",V(2.8,2.1,.12),V(0,3.1,4.5),C(244,224,177),nil,nil,Enum.Material.Fabric)
part(m,"SailMark",V(.55,.8,.04),V(0,3.2,4.42),navy)
part(m,"Bowsprit",V(.23,.23,1.9),V(0,.8,-6),C(228,174,60))
seats(m);finish(m,4,"Kayak")
task.wait()
for index,name in {"WoodPaddle","GlowPaddle","GoldPaddle"} do
 m=model(name)
 local shaft=game.ReplicatedStorage.PaddlePanic.VisualAssets.DoublePaddle.Shaft:Clone()
 shaft.CFrame=CFrame.identity;shaft.Anchored=true;shaft.Parent=m;m.PrimaryPart=shaft
 shaft.Color=index==1 and C(115,72,39) or navy
 for _,side in {-1,1} do
  if index==1 then
   part(m,"WoodBlade",V(2.4,.2,1.15),V(side*4.1,0,0),C(171,119,65),nil,nil,Enum.Material.Wood)
   for z=-1,1 do part(m,"BladeRidge",V(2,.05,.07),V(side*4.1,.13,z*.35),C(113,73,41)) end
  elseif index==2 then
   part(m,"BladeFrame",V(2.3,.16,1),V(side*4.1,0,0),navy)
   for _,z in {-.33,.33} do part(m,"LightProng",V(2.5,.22,.25),V(side*4.1,0,z),C(64,244,209),nil,nil,Enum.Material.Neon) end
  else
   part(m,"RoyalBlade",V(.22,1.4,2.6),V(side*4.1,0,0),C(239,188,61),"WedgePart",CFrame.Angles(0,math.pi/2,math.pi/2))
   local gem=part(m,"Gem",V(.48,.3,.48),V(side*3.25,.12,0),C(35,151,165));gem.Shape=Enum.PartType.Ball
   part(m,"GoldCollar",V(.4,.32,.38),V(side*2.8,0,0),C(239,188,61))
  end
 end
 for _,p in m:GetChildren() do if p:IsA("BasePart") and p~=shaft then local w=Instance.new("WeldConstraint");w.Part0=shaft;w.Part1=p;w.Parent=p end end
 finish(m,index+4,"Paddle")
end
m=model("Trophy")
part(m,"Base",V(1.7,.3,1.2),V(0,.15,0),navy)
part(m,"Stem",V(.3,1,.3),V(0,.7,0),C(233,175,44))
part(m,"Cup",V(1.4,.8,1.1),V(0,1.45,0),C(249,202,65))
for _,side in {-1,1} do
 part(m,"Handle",V(.18,.7,.18),V(side*.95,1.45,0),C(249,202,65))
 for _,y in {1.1,1.8} do part(m,"HandleJoint",V(.4,.14,.18),V(side*.77,y,0),C(249,202,65)) end
end
finish(m,8,"Victory")
local effects=Instance.new("Folder");effects.Name="Effects";effects.Parent=review
for index,name in {"Bubbles","Rainbow","GhostMist","Confetti"} do
 local source=game.ReplicatedStorage.PaddlePanic.VisualAssets.Effects[name=="Confetti" and "Confetti" or "Wake"]
 local e=source:Clone();e.Name=name;e.Enabled=false;e.Rate=12;e.Lifetime=NumberRange.new(1,1.8);e.Speed=NumberRange.new(1,2);e:SetAttribute("Approved",false)
 if name=="Bubbles" then e.Texture="rbxasset://textures/particles/sparkles_main.dds";e.Color=ColorSequence.new(C(174,232,250));e.Size=NumberSequence.new(.25);e.Acceleration=V(0,1,0)
 elseif name=="Rainbow" then e.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,C(255,95,100)),ColorSequenceKeypoint.new(.25,C(255,213,74)),ColorSequenceKeypoint.new(.5,C(71,220,155)),ColorSequenceKeypoint.new(.75,C(79,165,250)),ColorSequenceKeypoint.new(1,C(180,104,238))});e.Size=NumberSequence.new(.6)
 elseif name=="GhostMist" then e.Texture="rbxasset://textures/particles/smoke_main.dds";e.Color=ColorSequence.new(C(143,222,197));e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.3),NumberSequenceKeypoint.new(1,1.5)});e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.6),NumberSequenceKeypoint.new(1,1)})
 end
 e.Parent=effects
 m=model(name.."Preview")
 for i=1,7 do
  local color=name=="Rainbow" and Color3.fromHSV((i-1)/7,.7,1) or name=="GhostMist" and C(143,222,197) or name=="Confetti" and Color3.fromHSV(i/7,.7,1) or C(174,232,250)
  local p=part(m,"Sample",name=="Confetti" and V(.4,.08,.25) or V(.6,.6,.6),V((i-4)*.55,math.sin(i)*.7,math.cos(i)*.7),color)
  if name~="Confetti" then p.Shape=Enum.PartType.Ball;p.Transparency=name=="GhostMist" and .45 or .2 end
 end
 local a=Instance.new("Attachment");a.Parent=m:GetChildren()[1]
 local display=e:Clone();display.Enabled=true;display.Parent=a
 finish(m,index+8,"EffectPreview")
end
return "Review only: 5 kayaks, 3 paddles, trophy, 4 effect samples; no sales enabled"
