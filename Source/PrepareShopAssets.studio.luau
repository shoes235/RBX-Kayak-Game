-- Reuse existing approved art. New product art must be reviewed separately.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local shared=game.ReplicatedStorage.PaddlePanic
local assets=shared:FindFirstChild("ShopAssets")
if not assets then assets=Instance.new("Folder");assets.Name="ShopAssets";assets.Parent=shared end
if not shared:FindFirstChild("ShopRequest") then
 local remote=Instance.new("RemoteFunction");remote.Name="ShopRequest";remote.Parent=shared
end
if not assets:FindFirstChild("ClassicKayak") then
 local kayak=game.ServerStorage.PaddlePanicKayak
 local visual=kayak.Visual:Clone();visual.Name="ClassicKayak"
 for _,p in visual:GetDescendants() do
  if p:IsA("WeldConstraint") then p:Destroy()
  elseif p:IsA("BasePart") then p.CFrame=kayak.Hull.CFrame:ToObjectSpace(p.CFrame);p.Anchored=true end
 end
 visual.WorldPivot=CFrame.new();visual:SetAttribute("Approved",true);visual.Parent=assets
end
if not assets:FindFirstChild("DefaultPaddle") then
 local paddle=shared.VisualAssets.DoublePaddle:Clone();paddle.Name="DefaultPaddle"
 paddle:SetAttribute("Approved",true);paddle.Parent=assets
end
if not assets:FindFirstChild("TitleTemplate") then
 local title=Instance.new("BillboardGui");title.Name="TitleTemplate"
 title.Size=UDim2.fromOffset(180,32);title.StudsOffset=Vector3.new(0,3,0);title.MaxDistance=80;title.AlwaysOnTop=false
 local label=game.StarterGui.SessionHUD.ShopPopup.Empty:Clone()
 label.Name="Label";label.Position=UDim2.new();label.Size=UDim2.fromScale(1,1)
 label.TextScaled=true;label.Visible=true;label.BackgroundTransparency=1;label.Parent=title;title.Parent=assets
end
return "Existing visuals prepared"
