-- Edit-only restoration from Source/Assets/MemeKayaks.json; mesh content remains hosted on Roblox.
return function(json,destination)
 assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
 assert(typeof(destination)=="Instance","Explicit destination required")
 local rows=game:GetService("HttpService"):JSONDecode(json)
 local service=game:GetService("AssetService")
 local restored={}
 for _,row in rows do
  assert(row.Attributes.Approved==true,"Unapproved model")
  assert(not destination:FindFirstChild(row.Name),"Preserve existing model: "..row.Name)
 end
 for _,row in rows do
  local model=Instance.new("Model");model.Name=row.Name
  local ok,message=xpcall(function()
   for _,data in row.Parts do
    local part
    if data.ClassName=="MeshPart" then
     part=service:CreateMeshPartAsync(Content.fromUri(data.MeshId),{CollisionFidelity=Enum.CollisionFidelity.Box})
     part.TextureID=data.TextureID
    else
     assert(data.ClassName=="Part","Unexpected part class")
     part=Instance.new("Part");part.Shape=Enum.PartType[data.Shape]
    end
    part.Name=data.Name;part.Size=Vector3.new(table.unpack(data.Size))
    part.CFrame=CFrame.new(table.unpack(data.CFrame));part.Color=Color3.new(table.unpack(data.Color))
    part.Material=Enum.Material[data.Material];part.Reflectance=data.Reflectance
    part.Transparency=data.Transparency;part.CastShadow=data.CastShadow
    part.Anchored=true;part.Massless=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.RootPriority=-127;part.EnableFluidForces=false
    for key,value in data.Attributes do part:SetAttribute(key,value) end
    if data.SurfaceAppearance then
     local appearance=Instance.new("SurfaceAppearance")
     for key,value in data.SurfaceAppearance do
      if key=="AlphaMode" then appearance.AlphaMode=Enum.AlphaMode[value] else appearance[key]=value end
     end
     appearance.Parent=part
    end
    part.Parent=model
   end
   model.WorldPivot=CFrame.identity
   -- Roblox-owned generation metadata is retained in JSON, not writable by game tools.
   for _,key in {"Approved","ApprovalDate","CosmeticId","CosmeticEffect"} do model:SetAttribute(key,row.Attributes[key]) end
   model:SetAttribute("PublishedModelAssetId",row.PublishedModelAssetId)
  end,debug.traceback)
  if not ok then model:Destroy();error(message) end
  model.Parent=destination;table.insert(restored,model.Name)
  task.wait()
 end
 return restored
end
