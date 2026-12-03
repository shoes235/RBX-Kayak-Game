local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Debris=game:GetService("Debris")
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local assets=shared:WaitForChild("ShopAssets")
local Catalog=require(shared:WaitForChild("ShopCatalog"))
local config=require(shared.EnvironmentConfig)
local boats=workspace:WaitForChild("PaddlePanic"):WaitForChild("Kayaks")
local records={}
local function title(player)
 local c=player.Character;local head=c and c:FindFirstChild("Head")
 if not head then return end
 local old=head:FindFirstChild("ShopTitle");if old then old:Destroy() end
 local item=Catalog.ById[player:GetAttribute("EquippedTitle")]
 if not item or item.Category~="Title" then return end
 local ui=assets.TitleTemplate:Clone();ui.Name="ShopTitle";ui.Label.Text=item.Name;ui.Label.TextColor3=Catalog.Rarities[item.Rarity];ui.Parent=head
end
local function add(player)
 local connections={}
 records[player]=connections
 table.insert(connections,player:GetAttributeChangedSignal("EquippedTitle"):Connect(function() title(player) end))
 table.insert(connections,player.CharacterAdded:Connect(function(c) c:WaitForChild("Head");if player.Character==c then title(player) end end))
 title(player)
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(p) for _,c in records[p] or {} do c:Disconnect() end;records[p]=nil end)
for _,p in Players:GetPlayers() do add(p) end
local elapsed=0
RunService.Heartbeat:Connect(function(dt)
 elapsed+=dt;if elapsed<config.EffectUpdateInterval then return end;elapsed=0
 for _,boat in boats:GetChildren() do
  local hull=boat:FindFirstChild("Hull")
  local attachment=hull and hull:FindFirstChild("ShopWake")
  local effect=attachment and attachment:FindFirstChildOfClass("ParticleEmitter")
  if effect then
   local camera=workspace.CurrentCamera
   effect.Enabled=shared:GetAttribute("Phase")=="Playing" and boat:GetAttribute("RaceStatus")=="Racing" and not boat:GetAttribute("Capsized") and hull.AssemblyLinearVelocity.Magnitude>config.WakeMinSpeed and camera~=nil and (camera.CFrame.Position-hull.Position).Magnitude<config.EffectDistance
  end
 end
end)
