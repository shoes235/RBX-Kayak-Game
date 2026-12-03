local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local remote=shared:WaitForChild("SpectatorTest")
local player=game.Players.LocalPlayer
remote.OnClientEvent:Connect(function(kind,value)
 if kind=="action" then
  shared.Action:FireServer(value.action)
  task.wait(.3)
  remote:FireServer(value.id,{sent=true})
 elseif kind=="leave" then game:GetService("StudioTestService"):LeaveTest()
 elseif kind=="inspect" then
  local limit=os.clock()+8
  repeat
   task.wait(.1)
   local hud=player.PlayerGui:FindFirstChild("PaddleHUD")
   local phase=shared:GetAttribute("Phase")
   local expected=player:GetAttribute("Spectating")==true and phase~="Results" and phase~="Resetting" and phase~="Preparing"
   if hud and hud.Spectator.Visible==expected and (not expected or workspace.CurrentCamera.CameraType==Enum.CameraType.Scriptable) then break end
  until os.clock()>limit
  local gui=player.PlayerGui:FindFirstChild("PaddleHUD")
  local cam=workspace.CurrentCamera
  local panel=gui and gui:FindFirstChild("Spectator")
  remote:FireServer(value,{
   visible=panel and panel.Visible, camera=tostring(cam.CameraType),
   target=player:GetAttribute("SpectateBoat"),spectating=player:GetAttribute("Spectating")==true,
   paddles=gui and gui.Paddles.Visible,item=gui and gui.Item.Visible,
   team=panel and panel.Team.Text,progress=panel and panel.Progress.Text,
   up=cam.CFrame.UpVector.Y,results=gui and gui.RoundInfo.Results.Visible,
   finite=cam.CFrame.Position.X==cam.CFrame.Position.X,
  })
 end
end)
player.PlayerGui:WaitForChild("PaddleHUD"):WaitForChild("Spectator")
task.wait(3)
remote:FireServer("ready",{})
