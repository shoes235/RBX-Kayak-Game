assert(not game:GetService("RunService"):IsRunning(),"Edit review generation only")
assert(not workspace:FindFirstChild("VictorySystemReview"),"Review already exists; preserve it")
local review=Instance.new("Folder");review.Name="VictorySystemReview";review:SetAttribute("Approved",false);review.Parent=workspace
local assets=Instance.new("Folder");assets.Name="VictoryAssets";assets:SetAttribute("Approved",false);assets.Parent=review
local desc=Instance.new("HumanoidDescription")
desc.HeadColor=Color3.fromRGB(255,208,82);desc.LeftArmColor=desc.HeadColor;desc.RightArmColor=desc.HeadColor
desc.TorsoColor=Color3.fromRGB(39,151,222);desc.LeftLegColor=Color3.fromRGB(32,49,69);desc.RightLegColor=desc.LeftLegColor
local rig=game.Players:CreateHumanoidModelFromDescriptionAsync(desc,Enum.HumanoidRigType.R6);desc:Destroy();rig.Name="RigR6";rig.Parent=assets
local shared=game.ReplicatedStorage.PaddlePanic
local paddle=shared.VisualAssets.DoublePaddle:Clone();paddle.Name="Paddle";paddle.Parent=assets
local kayak=shared.ShopAssets.ClassicKayak:Clone();kayak.Name="Kayak";kayak.Parent=assets
local function part(parent,name,size,cf,color)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Material=Enum.Material.SmoothPlastic;p.Parent=parent;return p
end
local stage=Instance.new("Model");stage.Name="Stage";stage.Parent=assets
local floor=part(stage,"LandingFloor",Vector3.new(220,1,220),CFrame.new(0,-.5,0),Color3.fromRGB(39,65,77));floor.CanCollide=true
stage.PrimaryPart=nil
local base=part(stage,"Podium",Vector3.new(12,3,7),CFrame.new(0,1.5,0),Color3.fromRGB(236,184,54));base.CanCollide=true
part(stage,"Rim",Vector3.new(12.3,.2,7.3),CFrame.new(0,3.1,0),Color3.fromRGB(255,218,94)).CanCollide=true
stage.WorldPivot=CFrame.identity
local water=Instance.new("Model");water.Name="Water";water.Parent=assets
for i=1,8 do local a=i*math.pi/4;part(water,"Ripple"..i,Vector3.new(2,.12,.4),CFrame.new(math.cos(a)*3,0,math.sin(a)*3)*CFrame.Angles(0,-a,0),Color3.fromRGB(77,206,244)).Transparency=.35 end
local thumb=Instance.new("Model");thumb.Name="Thumb";thumb.Parent=assets
part(thumb,"Fist",Vector3.new(.85,.7,.75),CFrame.identity,Color3.fromRGB(255,208,82))
part(thumb,"RaisedThumb",Vector3.new(.3,.85,.35),CFrame.new(.35,.55,0),Color3.fromRGB(255,208,82))
local burst=Instance.new("Model");burst.Name="Burst";burst.Parent=assets
local anchor=part(burst,"Origin",Vector3.new(.1,.1,.1),CFrame.identity,Color3.new(1,1,1));anchor.Transparency=1
local splash=shared.VisualAssets.Effects.Splash:Clone();splash.Enabled=false;splash:SetAttribute("Count",24);splash.Parent=anchor
for _,m in {water,thumb,burst} do m.WorldPivot=CFrame.identity end
for _,v in assets:GetDescendants() do if v:IsA("LuaSourceContainer") then v:Destroy() elseif v:IsA("BasePart") then v.Anchored=true end end
-- Keep authored review objects far from the live map; templates retain local pivots when cloned.
for _,m in assets:GetChildren() do if m:IsA("Model") then m:PivotTo(CFrame.new(12000,1500,0)) end end
return "Unapproved R6 rigs and original props created only under Workspace.VictorySystemReview"
