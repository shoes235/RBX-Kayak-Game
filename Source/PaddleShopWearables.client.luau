local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local Catalog=require(shared:WaitForChild("ShopCatalog"))
local victoryConfig=require(shared:WaitForChild("VictoryConfig"))
local config=require(shared:WaitForChild("EnvironmentConfig"))
local assets=shared:WaitForChild("ShopAssets")
local boats=workspace:WaitForChild("PaddlePanic"):WaitForChild("Kayaks")
local records={}
local function asset(id,category)
 local item=Catalog.ById[id]
 local template=item and item.Category==category and assets:FindFirstChild(item.Asset)
 return template and template:GetAttribute("Approved")==true and template or nil
end
local function clear(record,key)
 local entry=record[key]
 if entry then entry.model:Destroy();record[key]=nil end
end
local function update(record,key,root,id,cf,enabled)
 local template=asset(id,key)
 if not root or not template or not template:IsA("Model") then clear(record,key);return end
 local entry=record[key]
 if entry and (entry.id~=id or entry.root~=root) then clear(record,key);entry=nil end
 if not entry then
  local model=template:Clone();model.Name="Shop"..key
  for _,part in model:GetDescendants() do if part:IsA("BasePart") then part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false end end
  model:PivotTo(cf);model.Parent=workspace
  entry={model=model,id=id,root=root};record[key]=entry
 end
 entry.model:PivotTo(cf)
 for _,effect in entry.model:GetDescendants() do
  if effect:IsA("Trail") or effect:IsA("ParticleEmitter") then effect.Enabled=enabled
  elseif effect:IsA("BasePart") then effect.LocalTransparencyModifier=enabled and 0 or 1 end
 end
end
local function remove(player)
 local r=records[player];if not r then return end
 clear(r,"Trail");clear(r,"Aura")
 if r.track then r.track:Stop(.1);r.track:Destroy() end
 records[player]=nil
end
Players.PlayerRemoving:Connect(remove)
local elapsed=0
RunService.Heartbeat:Connect(function(dt)
 elapsed+=dt;if elapsed<config.EffectUpdateInterval then return end;elapsed=0
 local phase=shared:GetAttribute("Phase")
 local camera=workspace.CurrentCamera
 for _,player in Players:GetPlayers() do
  local r=records[player] or {};records[player]=r
  local character=player.Character
  local root=character and character:FindFirstChild("HumanoidRootPart")
  local humanoid=character and character:FindFirstChildOfClass("Humanoid")
  local near=root and camera and (root.Position-camera.CFrame.Position).Magnitude<config.EffectDistance
  update(r,"Aura",root,player:GetAttribute("EquippedAura"),root and root.CFrame or CFrame.identity,near and humanoid and humanoid.Health>0 or false)
  local boat=boats:FindFirstChild(player:GetAttribute("Boat") or tostring(player.UserId))
  local hull=boat and boat:FindFirstChild("Hull")
  local moving=hull and near and phase=="Playing" and boat:GetAttribute("RaceStatus")=="Racing" and not boat:GetAttribute("Capsized") and hull.AssemblyLinearVelocity.Magnitude>config.WakeMinSpeed
  update(r,"Trail",hull,player:GetAttribute("EquippedTrail"),hull and hull.CFrame*CFrame.new(0,-.4,5.5) or CFrame.identity,moving==true)
  if phase~="Results" or r.character~=character then
   if r.track then r.track:Stop(.15);r.track:Destroy();r.track=nil end
   r.played=false
  end
  r.character=character
  if not victoryConfig.Enabled and phase=="Results" and not r.played and player:GetAttribute("FinishRank")==1 and humanoid and humanoid.Health>0 then
   local animation=asset(player:GetAttribute("EquippedVictory"),"Victory")
   local animator=humanoid:FindFirstChildOfClass("Animator")
   if animation and animation:IsA("Animation") and animator then
    r.played=true
    local ok,track=pcall(function()return animator:LoadAnimation(animation)end)
    if ok then r.track=track;track.Looped=false;track.Priority=Enum.AnimationPriority.Action4;track:Play(.15)
    else warn("Victory emote failed: "..tostring(track)) end
   end
  end
 end
end)
