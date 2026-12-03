local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local remote=shared:WaitForChild("MemeKayakTest")
local impactCount=0
local impactConnection
remote.OnClientEvent:Connect(function(id,action,args)
 local result
 if action=="shop" then result=shared.ShopRequest:InvokeServer(table.unpack(args))
 elseif action=="stroke" then shared.Action:FireServer(args);result=true
 elseif action=="watchImpact" then
  if impactConnection then impactConnection:Disconnect() end
  impactCount=0
  local hull=workspace.PaddlePanic.Kayaks[tostring(game.Players.LocalPlayer.UserId)].Hull
  workspace.CurrentCamera.CameraType=Enum.CameraType.Scriptable
  workspace.CurrentCamera.CFrame=CFrame.lookAt(hull.Position+Vector3.new(0,8,12),hull.Position)
  local sound=hull.CosmeticImpactSound
  game:GetService("ContentProvider"):PreloadAsync({sound})
  impactConnection=sound.Played:Connect(function() impactCount+=1 end)
  result={loaded=sound.IsLoaded}
 elseif action=="impactCount" then
  local hull=workspace.PaddlePanic.Kayaks[tostring(game.Players.LocalPlayer.UserId)].Hull
  result={count=impactCount,distance=(hull.Position-workspace.CurrentCamera.CFrame.Position).Magnitude,phase=shared:GetAttribute("Phase"),impactAt=hull.Parent:GetAttribute("LastImpactAt")}
 elseif action=="measure" then
  local total,frames,worst=0,0,0
  while total<2 do local dt=game:GetService("RunService").RenderStepped:Wait();total+=dt;frames+=1;worst=math.max(worst,dt) end
  local boats=workspace.PaddlePanic.Kayaks:GetChildren();local parts=0
  for _,boat in boats do local visual=boat:FindFirstChild("ShopVisual");if visual then for _,part in visual:GetDescendants() do if part:IsA("BasePart") then parts+=1 end end end end
  result={boats=#boats,cosmeticParts=parts,fps=frames/total,maxFrameSeconds=worst,totalClientMemoryMb=game:GetService("Stats"):GetTotalMemoryUsageMb()}
 elseif action=="inspect" then
  local p=game.Players.LocalPlayer
  local shop=p.PlayerGui.SessionHUD.ShopPopup
  local preview=false
  for _,v in shop:GetDescendants() do
   if v:IsA("Model") and v.Name==args then preview=true;break end
  end
  local gear=p.Character and p.Character:FindFirstChild("EquippedPaddle")
  local motion=0
  for _,v in workspace.PaddlePanic.Kayaks:GetDescendants() do
   if v:IsA("Motor6D") and v.Name=="CosmeticJoint" and v.Transform~=CFrame.identity then motion+=1 end
  end
  local visual={}
  local boat=workspace.PaddlePanic.Kayaks:FindFirstChild(tostring(p.UserId))
  if boat then
   for slot=1,2 do
    local occupant=boat["Seat"..slot].Occupant
    if occupant then
     local character=occupant.Parent;local parts={}
     for _,part in character:GetDescendants() do
      if part:IsA("BasePart") and part.Transparency<1 then
       local path=part.Name;local parent=part.Parent
       while parent and parent~=character do path=parent.Name.."/"..path;parent=parent.Parent end
       table.insert(parts,{path=path,size={part.Size.X,part.Size.Y,part.Size.Z},cf={boat.Hull.CFrame:ToObjectSpace(part.CFrame):GetComponents()},color={part.Color.R,part.Color.G,part.Color.B}})
      end
     end
     table.insert(visual,{slot=slot,parts=parts})
    end
   end
  end
  result={preview=preview,gear=gear~=nil,motion=motion,visual=visual,inventory=p:GetAttribute("ShopInventory")}
 end
 remote:FireServer(id,result)
end)
remote:FireServer("ready",true)
