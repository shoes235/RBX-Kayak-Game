local shared=game.ReplicatedStorage.PaddlePanic
local Catalog=require(shared.ShopCatalog)
local assets=shared.ShopAssets
local Skins=require(shared.MemeKayakCatalog)
local Cosmetics={}

function Cosmetics.asset(id)
 local item=Catalog.ById[id]
 local asset=item and assets:FindFirstChild(item.Asset)
 return asset and asset:GetAttribute("Approved")==true and asset or nil
end

function Cosmetics.boat(boat)
 local owner=game:GetService("Players"):GetPlayerByUserId(tonumber(boat.Name) or 0)
 if not owner or not boat:FindFirstChild("Hull") then return end
 local id=owner:GetAttribute("EquippedKayak")
 local asset=Cosmetics.asset(id)
 local original=boat:FindFirstChild("Visual")
 if not original then return end
 local old=boat:FindFirstChild("ShopVisual")
 if old then old:Destroy() end
 local custom=asset and id~="kayak_classic"
 for _,part in original:GetDescendants() do
  if part:IsA("BasePart") then
   if part:GetAttribute("ShopOriginalTransparency")==nil then part:SetAttribute("ShopOriginalTransparency",part.Transparency) end
   local transparency=part:GetAttribute("ShopOriginalTransparency")
   if part.Name=="SoloCargoCover" then transparency=boat:GetAttribute("Mode")=="Solo" and 0 or 1
   elseif part.Name=="Cockpit2" or part.Name=="Cushion2" or part.Name=="Backrest2" then transparency=boat:GetAttribute("Mode")=="Solo" and 1 or 0 end
   part.Transparency=custom and 1 or transparency
  end
 end
 if custom then
  local visual=asset:Clone();visual.Name="ShopVisual"
  local skin=Skins.ById[id]
  local offset=skin and Skins.modelOffset(boat,skin) or asset:GetAttribute("HullOffset") or CFrame.identity
  visual:PivotTo(boat.Hull.CFrame*offset)
  for _,part in visual:GetDescendants() do
   if part:IsA("BasePart") then
    part.Anchored=false;part.Massless=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.RootPriority=-127
    if skin then part.EnableFluidForces=false end
    local motion=part:GetAttribute("CosmeticMotion")
    if motion and motion~="Flex" then
     local joint=Instance.new("Motor6D");joint.Name="CosmeticJoint"
     joint.Part0=boat.Hull;joint.Part1=part;joint.C0=boat.Hull.CFrame:ToObjectSpace(part.CFrame);joint.Parent=part
    else
     local weld=Instance.new("WeldConstraint");weld.Part0=boat.Hull;weld.Part1=part;weld.Parent=part
    end
    local mode=part:GetAttribute("SeatMode")
    if mode then part.Transparency=(mode=="Solo")== (boat:GetAttribute("Mode")=="Solo") and 0 or 1 end
   end
  end
  visual.Parent=boat
 end
 boat:SetAttribute("CosmeticKayak",custom and id or "kayak_classic")
 local impact=boat.Hull:FindFirstChild("CosmeticImpactSound")
 if impact then impact:Destroy() end
 local skin=custom and Skins.ById[id]
 if skin and skin.CosmeticEffect=="ToiletPlop" then
  impact=Instance.new("Sound");impact.Name="CosmeticImpactSound"
  for key,value in Skins.ImpactSound do impact[key]=value end
  impact.Parent=boat.Hull
 end
 local wake=boat.Hull:FindFirstChild("ShopWake")
 if wake then wake:Destroy() end
 local effect=Cosmetics.asset(owner:GetAttribute("EquippedEffect"))
 if effect and effect:IsA("ParticleEmitter") then
  local attachment=Instance.new("Attachment");attachment.Name="ShopWake";attachment.Position=Vector3.new(0,0,5.5)
  local emitter=effect:Clone();emitter.Enabled=false;emitter.Parent=attachment;attachment.Parent=boat.Hull
 end
end

function Cosmetics.paddle(player)
 local asset=Cosmetics.asset(player:GetAttribute("EquippedPaddle"))
 return asset and asset:IsA("Model") and asset or shared.VisualAssets.DoublePaddle
end
return Cosmetics
