local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local remote=shared:WaitForChild("CoopTest")
local player=game.Players.LocalPlayer
local shown={}
game:GetService("ProximityPromptService").PromptShown:Connect(function(p) shown[p]=true end)
game:GetService("ProximityPromptService").PromptHidden:Connect(function(p) shown[p]=nil end)
remote.OnClientEvent:Connect(function(command,value,at)
 if command=="leave" then game:GetService("StudioTestService"):LeaveTest();return end
 if at then repeat task.wait() until workspace:GetServerTimeNow()>=at end
 if command=="stroke" then shared.Action:FireServer(value)
 elseif command=="prompt" then
  local boat=workspace.PaddlePanic.Kayaks:WaitForChild(player:GetAttribute("Boat"))
  local prompt=value=="rescue" and boat.Hull.RescuePrompt or value=="flip" and boat.Hull.FlipPrompt or boat[value].BoardPrompt
  local camera=workspace.CurrentCamera
  camera.CameraType=Enum.CameraType.Scriptable
  camera.CFrame=CFrame.lookAt(boat.Hull.Position+Vector3.new(0,16,20),boat.Hull.Position)
  task.wait(.5)
  remote:FireServer("promptDiagnostic",{enabled=prompt.Enabled,shown=shown[prompt]==true,state=player:GetAttribute("PaddleState"),distance=(player.Character.HumanoidRootPart.Position-boat.Hull.Position).Magnitude})
  prompt:InputHoldBegin()
  task.wait(prompt.HoldDuration+.15)
  prompt:InputHoldEnd()
 end
 remote:FireServer(command)
end)
remote:FireServer("ready")
