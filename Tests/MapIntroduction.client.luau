local p=game.Players.LocalPlayer
local s=game.ReplicatedStorage:WaitForChild("PaddlePanic")
s:GetAttributeChangedSignal("Phase"):Connect(function()
 if s:GetAttribute("Phase")=="Loading" then s.LoadingReady:FireServer("stale-token","Ready") end
 if s:GetAttribute("Phase")=="Playing" then
  task.delay(.5,function()
   s.IntroTest:FireServer({phase=s:GetAttribute("Phase"),camera=workspace.CurrentCamera.CameraType.Name,visible=p.PlayerGui.MapIntroHUD.Enabled})
  end)
 end
end)
