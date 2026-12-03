local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local remote=shared:WaitForChild("ShopIntegration")
remote.OnClientEvent:Connect(function(id,action,args)
 local result
 if action=="shop" then result=shared.ShopRequest:InvokeServer(table.unpack(args))
 elseif action=="stroke" then shared.Action:FireServer(args);result=true
 elseif action=="inspect" then
  local p=game.Players.LocalPlayer
  local shop=p.PlayerGui.SessionHUD.ShopPopup
  local gear=p.Character and p.Character:FindFirstChild("EquippedPaddle")
  result={coins=p:GetAttribute("Coins"),inventory=p:GetAttribute("ShopInventory"),rows=#shop.Products:GetChildren(),gear=gear~=nil}
 end
 remote:FireServer(id,result)
end)
remote:FireServer("ready",true)
