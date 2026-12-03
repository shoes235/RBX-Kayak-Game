assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local assets=game.ReplicatedStorage.PaddlePanic.ShopAssets
local review=workspace.ShopReviewV2
-- User approved these five models on 2026-12-03. Preserve review originals.
local offsets={
 RacingKayak=Vector3.new(0,.25,0),
 LogKayak=Vector3.new(0,-.08,0),
 DuckKayak=Vector3.new(0,1.1,-1),
 GhostKayak=Vector3.new(0,3.4,3.4),
 PirateKayak=Vector3.new(0,3,2),
}
local report={}
for name,offset in offsets do
 assert(not assets:FindFirstChild(name),"Preserve existing asset: "..name)
 local source=assert(review:FindFirstChild(name),"Missing approved model")
 local m=source:Clone();m.Name=name;m.PrimaryPart=nil;m:PivotTo(CFrame.identity)
 m:SetAttribute("Approved",true);m:SetAttribute("HullOffset",CFrame.new(offset))
 for _,d in m:GetDescendants() do
  if d:IsA("LuaSourceContainer") then error("Unexpected script in asset") end
  for _,tag in d:GetTags() do d:RemoveTag(tag) end
  if d:IsA("BasePart") then d.Anchored=true;d.Massless=true;d.CanCollide=false;d.CanTouch=false;d.CanQuery=false;d.RootPriority=-127 end
 end
 for _,tag in m:GetTags() do m:RemoveTag(tag) end
 m.Parent=assets
 table.insert(report,name)
end
return report
