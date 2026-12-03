local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local remote=shared:WaitForChild("PodiumRaceTest")
local player=game.Players.LocalPlayer
local fixed=true;local previous
game:GetService("RunService"):BindToRenderStep("PodiumRaceTestCamera",Enum.RenderPriority.Last.Value+100,function()
 if player:GetAttribute("ViewingVictory") and workspace.CurrentCamera.CameraType==Enum.CameraType.Scriptable then
  local cf=workspace.CurrentCamera.CFrame
  if previous then fixed=fixed and (cf.Position-previous.Position).Magnitude<.01 end
  previous=cf
 else previous=nil end
end)
remote.OnClientEvent:Connect(function(action)
 if action=="stroke" then shared.Action:FireServer("Left");remote:FireServer("stroke",true);return end
 local count,tracks=0,0
 for _,folder in workspace:GetChildren() do if folder.Name=="VictoryPresentation" then
  count+=1
  for _,m in folder:GetChildren() do if m:IsA("Model") then for _,track in m.Humanoid.Animator:GetPlayingAnimationTracks() do if track.Length>0 then tracks+=1 end end end end
 end end
 remote:FireServer("inspect",{count=count,tracks=tracks,fixed=fixed,viewing=player:GetAttribute("ViewingVictory"),hud=player.PlayerGui.SessionHUD.Enabled})
end)
remote:FireServer("ready",true)