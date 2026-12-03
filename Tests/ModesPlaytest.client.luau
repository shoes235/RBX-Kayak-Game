local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local remote=shared:WaitForChild("ModesTest")
local p=game.Players.LocalPlayer
remote.OnClientEvent:Connect(function(id,action,value)
 if action=="stroke" then shared.Action:FireServer(value);task.wait(.2)
 elseif action=="session" then shared.SessionAction:FireServer(value[1],value[2]);task.wait(.2)
 elseif action=="leave" then game:GetService("StudioTestService"):LeaveTest();return end
 task.wait(.35)
 local hud=p.PlayerGui:WaitForChild("SessionHUD")
 local paddle=p.PlayerGui:WaitForChild("PaddleHUD")
 remote:FireServer(id,{lobby=hud.Lobby.Visible,vote=hud.Vote.Visible,status=hud.Status.Visible,item=paddle.ItemSlot.Visible,left=paddle.Left.Visible,right=paddle.Right.Visible,server=shared:GetAttribute("ServerType")})
end)
task.wait(2)
remote:FireServer("ready",true)
