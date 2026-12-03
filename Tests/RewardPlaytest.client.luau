local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local remote=shared:WaitForChild("RewardTest")
local player=game.Players.LocalPlayer
remote.OnClientEvent:Connect(function(command,value,at)
 if at then repeat task.wait() until workspace:GetServerTimeNow()>=at end
 if command=="stroke" then shared.Action:FireServer(value)
 elseif command=="leave" then game:GetService("StudioTestService"):LeaveTest()
 elseif command=="ui" then
  task.wait(.2)
  local label=player.PlayerGui.PaddleHUD.RoundInfo.Results
  remote:FireServer("ui",{text=label.Text,visible=label.Visible,fits=label.TextFits,coins=player:GetAttribute("Coins")})
 end
end)
