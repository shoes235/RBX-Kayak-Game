-- Temporary Studio multiplayer test client. Sends the same RemoteEvent as A/D.
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local player=game.Players.LocalPlayer
local toggle=false
while task.wait(.15) do
 if shared:GetAttribute("MapTestMode")~="Drive" then continue end
 local boat=workspace.PaddlePanic.Kayaks:FindFirstChild(player:GetAttribute("Boat") or "")
 if not boat or shared:GetAttribute("Phase")~="Playing" or boat:GetAttribute("FinishTime") then continue end
 local hull=boat.Hull
 local map=workspace.PaddlePanic:FindFirstChild("ActiveMap")
 if not map then continue end
 local scale=map:GetAttribute("RouteScale") or 1
 local depth=hull.Position.Z/scale
 local section=math.clamp(math.floor((-depth+140)/740)+1,1,7)
 local z=-section*740+380
 local side=section%2==1 and 1 or -1
 local lane=boat:GetAttribute("Mode")=="Solo" and 110 or 96
 local x=side*lane
 if depth<z-155 then x=-side*lane end
 local desired=(Vector3.new(x,hull.Position.Y,hull.Position.Z-100)-hull.Position).Unit
 local forward=hull.CFrame.LookVector
 local angle=math.atan2(forward:Cross(desired).Y,forward:Dot(desired))
 local control=angle*3-hull.AssemblyAngularVelocity.Y*.8
 toggle=not toggle
 local stroke=control>.08 and "Left" or control<-.08 and "Right" or toggle and "Left" or "Right"
 local state=player:GetAttribute("PaddleState")
 -- Rear crew also paddles; equal opposite synchronized inputs keep a straight heading.
 if boat.Seat2.Occupant==player.Character:FindFirstChildOfClass("Humanoid") then
  stroke=stroke=="Left" and "Right" or "Left"
  if math.abs(control)>.3 then continue end
 end
 if state=="Seated" or state=="Paddling" then shared.Action:FireServer(stroke) end
end
