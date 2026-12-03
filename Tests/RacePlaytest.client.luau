local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local player=game.Players.LocalPlayer
local sent=false
game:GetService("RunService"):BindToRenderStep("VerifySpectator",Enum.RenderPriority.Camera.Value+2,function()
 if sent or not player:GetAttribute("Spectating") then return end
 local gui=player.PlayerGui:FindFirstChild("PaddleHUD")
 local target=workspace.PaddlePanic.Kayaks:FindFirstChild(player:GetAttribute("SpectateBoat") or "")
 if gui and target and workspace.CurrentCamera.CameraSubject==target:FindFirstChild("Hull") and not gui.Item.Visible and not gui.Paddles.Visible then
  sent=true
  shared.RaceTestReport:FireServer()
 end
end)
