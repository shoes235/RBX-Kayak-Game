assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local shared=game.ReplicatedStorage.PaddlePanic
local skins=require(shared.MemeKayakCatalog)
local review=assert(workspace:FindFirstChild("MemeKayakReview"),"Approved review models are required")
local assets=shared.ShopAssets
local installed={}
for _,skin in skins.Items do
 assert(not assets:FindFirstChild(skin.ModelReference),"Preserve existing asset: "..skin.ModelReference)
 local source=assert(review:FindFirstChild(skin.ModelReference),"Missing approved model")
 local model=source:Clone();model.Name=skin.ModelReference;model.PrimaryPart=nil;model:PivotTo(CFrame.identity)
 model:SetAttribute("Approved",true);model:SetAttribute("ApprovalDate","2026-12-03")
 model:SetAttribute("CosmeticId",skin.Id);model:SetAttribute("CosmeticEffect",skin.CosmeticEffect)
 for _,tag in model:GetTags() do model:RemoveTag(tag) end
 for _,part in model:GetDescendants() do
  assert(not part:IsA("LuaSourceContainer"),"Unexpected asset script")
  for _,tag in part:GetTags() do part:RemoveTag(tag) end
  if part:IsA("BasePart") then
   part.Anchored=true;part.Massless=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.RootPriority=-127;part.EnableFluidForces=false
   local name=string.lower(part.Name)
   if skin.CosmeticEffect=="BananaFlex" and (name:find("hull") or name:find("banana") or name:find("body")) then
    part:SetAttribute("CosmeticMotion","Flex")
   elseif skin.CosmeticEffect=="CrocodileTail" and name:find("tail") then part:SetAttribute("CosmeticMotion","Tail")
   elseif skin.CosmeticEffect=="CardboardFlaps" and (name:find("flap") or name:find("tape")) then part:SetAttribute("CosmeticMotion","Flap")
   elseif skin.CosmeticEffect=="UfoLights" and name:find("main disc") then part:SetAttribute("CosmeticMotion","Spin") end
  end
 end
 if skin.CosmeticEffect=="BananaFlex" then
  local largest
  for _,p in model:GetDescendants() do if p:IsA("MeshPart") and (not largest or p.Size.Magnitude>largest.Size.Magnitude) then largest=p end end
  assert(largest,"Banana mesh missing"):SetAttribute("CosmeticMotion","Flex")
 elseif skin.CosmeticEffect=="BathBubbles" then
  for i=1,3 do
   local bubble=Instance.new("Part");bubble.Name="SoapBubble"..i;bubble.Shape=Enum.PartType.Ball
   bubble.Size=Vector3.one*(.16+i*.035);bubble.Color=Color3.fromRGB(195,239,255);bubble.Material=Enum.Material.Glass
   bubble.Transparency=.65;bubble.CastShadow=false;bubble.Anchored=true;bubble.Massless=true
   bubble.CanCollide=false;bubble.CanTouch=false;bubble.CanQuery=false;bubble.RootPriority=-127;bubble.EnableFluidForces=false
   bubble.CFrame=CFrame.new((i-2)*.5,.1,2.8);bubble:SetAttribute("CosmeticMotion","Bubble");bubble:SetAttribute("MotionPhase",i/3)
   bubble.Parent=model
  end
 end
 model.Parent=assets;source:SetAttribute("Approved",true)
 table.insert(installed,skin.Id)
end
game:GetService("ChangeHistoryService"):SetWaypoint("Install 14 user-approved meme kayaks")
return installed
