local Players=game:GetService('Players')
local p=Players.LocalPlayer
local shared=game.ReplicatedStorage:WaitForChild('PaddlePanic')
local remote=shared:WaitForChild('EnvironmentTest')
local originalFov=workspace.CurrentCamera.FieldOfView
remote.OnClientEvent:Connect(function(stage)
 local data={baseFov=originalFov,maxFov=originalFov}
 if stage=='drive' then
  for i=1,22 do
   shared.Action:FireServer(i%2==0 and 'Left' or 'Right');task.wait(.24)
   data.maxFov=math.max(data.maxFov,workspace.CurrentCamera.FieldOfView)
   local g=p.Character and p.Character:FindFirstChild('EquippedPaddle')
   if g and g:GetAttribute('LastSplashPosition') then data.splash=true end
   for _,a in workspace.Terrain:GetChildren() do
    if a.Name=='LocalWakeLeft' and a:FindFirstChildOfClass('ParticleEmitter').Enabled then data.wake=true end
   end
  end
  data.state=p:GetAttribute('PaddleState');data.boat=p:GetAttribute('Boat');data.phase=shared:GetAttribute('Phase');data.spectating=p:GetAttribute('Spectating');data.ad=p.PlayerGui.PaddleHUD.Left.Text=='A' and p.PlayerGui.PaddleHUD.Right.Text=='D'
 elseif stage=='idle' then
  task.wait(8)
  data.stoppedWake=true
  for _,b in workspace.PaddlePanic.Kayaks:GetChildren() do
   if b.Hull.AssemblyLinearVelocity.Magnitude<3 then
    for _,a in workspace.Terrain:GetChildren() do if a.Name=='LocalWakeLeft' and (a.WorldPosition-b.Hull.Position).Magnitude<12 and a:FindFirstChildOfClass('ParticleEmitter').Enabled then data.stoppedWake=false end end
   end
  end
 elseif stage=='spectator' then task.wait(.5);data.restored=math.abs(workspace.CurrentCamera.FieldOfView-originalFov)<.1
 elseif stage=='reset' then
  data.boatEffects=0
  for _,a in workspace.Terrain:GetChildren() do if a.Name=='LocalWakeLeft' or a.Name=='LocalWakeRight' then data.boatEffects+=1 end end
 end
 remote:FireServer(stage,data)
end)

