local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local remote=shared:WaitForChild("VictoryIntegration")
local player=game.Players.LocalPlayer
shared.VictoryEvent.OnClientEvent:Connect(function(action,packet) if action=="Invite" then shared.VictoryRequest:FireServer("Accept",packet.Token) end end)
remote.OnClientEvent:Connect(function(id,action,args)
 local result
 if action=="shop" then result=shared.ShopRequest:InvokeServer(table.unpack(args))
 elseif action=="stroke" then shared.Action:FireServer(args);result=true
 elseif action=="inspect" then
  local camera=workspace.CurrentCamera;local cf=camera.CFrame;task.wait(.12)
  local actors=workspace:FindFirstChild("VictoryPresentation")
  local packet=shared:GetAttribute("VictoryPresentation");packet=packet and game.HttpService:JSONDecode(packet)
  result={actors=actors and #actors:GetChildren() or 0,caption=player.PlayerGui.VictoryHUD.Caption.Visible,skip=player.PlayerGui.VictoryHUD.Skip.Visible,fixed=cf==camera.CFrame,token=packet and packet.Token,startAt=packet and packet.StartAt}
 elseif action=="leave" then remote:FireServer(id,true);task.defer(function() game:GetService("StudioTestService"):LeaveTest() end);return end
 remote:FireServer(id,result)
end)
remote:FireServer("ready",true)
