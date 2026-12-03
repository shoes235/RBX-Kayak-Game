local config=require(game.ReplicatedStorage.PaddlePanic.LoadingConfig)
local Preview={}
function Preview.build(map,token)
 local model=Instance.new("Model");model.Name="IntroPreview"
 local water,edges,details={},{},{}
 for _,part in map:GetDescendants() do
  if not part:IsA("BasePart") then continue end
  if part.Name=="River" or part.Name=="WaterSegment" then table.insert(water,part)
  elseif part.Name=="Bank" then table.insert(edges,part)
  elseif part.Transparency<1 and part.Name~="Riverbed" and (part:IsDescendantOf(map:FindFirstChild("Scenery") or part)
   or part:IsDescendantOf(map:FindFirstChild("ScenicBanks") or part)) then table.insert(details,part) end
 end
 local waterSettings=map:FindFirstChild("WaterSettings")
 local waterColor=waterSettings and waterSettings:GetAttribute("WaterColor") or Color3.fromRGB(45,175,220)
 local function copy(part,isWater)
  local clone=part:Clone()
  if not clone then return end
  for _,child in clone:GetChildren() do
   if not child:IsA("DataModelMesh") and not child:IsA("Decal") and not child:IsA("Texture") then child:Destroy() end
  end
  clone.Anchored=true;clone.CanCollide=false;clone.CanTouch=false;clone.CanQuery=false;clone.CastShadow=false
  if isWater then
   clone.Transparency=.08;clone.Color=waterColor;clone.Material=Enum.Material.SmoothPlastic
   clone.Size=Vector3.new(clone.Size.X,2,clone.Size.Z)
   clone.CFrame=CFrame.new(clone.Position.X,(part:GetAttribute("WaterTop") or 8)-1,clone.Position.Z)*clone.CFrame.Rotation
  end
  clone.Parent=model
 end
 for _,p in water do copy(p,true) end
 for _,p in edges do copy(p,false) end
 local remaining=math.max(0,config.PreviewPartLimit-#water-#edges)
 local stride=math.max(1,math.ceil(#details/math.max(1,remaining)))
 for i=1,#details,stride do if remaining<=0 then break end;copy(details[i],false);remaining-=1 end
 if #model:GetChildren()>0 then
  local bounds=model:GetBoundingBox()
  model:PivotTo(model:GetPivot()-bounds.Position)
  model:ScaleTo(config.PreviewScale)
 end
 model:SetAttribute("LoadingToken",token)
 model:SetAttribute("PartCount",#model:GetChildren())
 return model
end
return Preview
