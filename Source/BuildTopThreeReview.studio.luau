assert(not game:GetService("RunService"):IsRunning(),"Edit review only")
local review=workspace.VictorySystemReview
assert(not review:FindFirstChild("TopThreeStage"),"Keep existing review")
local stage=Instance.new("Model");stage.Name="TopThreeStage";stage:SetAttribute("Approved",false)
local function part(name,size,cf,color)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=Enum.Material.SmoothPlastic
 p.Anchored=true;p.CanCollide=true;p.CanTouch=false;p.CanQuery=false;p.CollisionGroup="VictoryPresentation";p.Parent=stage;return p
end
part("LandingFloor",Vector3.new(220,1,220),CFrame.new(0,-.5,0),Color3.fromRGB(39,65,77))
for rank,spec in {{0,4.5,Color3.fromRGB(236,184,54)},{12,3,Color3.fromRGB(174,191,203)},{-12,1.8,Color3.fromRGB(183,117,70)}} do
 local p=part("Podium"..rank,Vector3.new(11,spec[2],8),CFrame.new(spec[1],spec[2]/2,0),spec[3])
 local gui=Instance.new("BillboardGui");gui.Name="RankLabel";gui.Size=UDim2.fromOffset(64,44);gui.StudsOffset=Vector3.new(0,0,-4.1);gui.AlwaysOnTop=true;gui.Parent=p
 local text=Instance.new("TextLabel");text.Name="Rank";text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1;text.Text=tostring(rank);text.Font=Enum.Font.GothamBlack;text.TextColor3=Color3.fromRGB(255,255,245);text.TextScaled=true;text.Parent=gui
end
stage.WorldPivot=CFrame.identity;stage:PivotTo(CFrame.new(14000,1510,-120));stage.Parent=review
return stage:GetFullName()
