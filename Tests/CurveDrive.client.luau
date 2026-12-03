local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local Route=require(game.ReplicatedStorage:WaitForChild("CurveTestRoute"))
local diagnostics=game.ReplicatedStorage:WaitForChild("CurveDiagnostics")
local player=game.Players.LocalPlayer
local map,route
local toggle=false
while task.wait(.12) do
 if shared:GetAttribute("CurveDrive")~=true then continue end
 local current=workspace.PaddlePanic:FindFirstChild("ActiveMap")
 if not current then continue end
 if map~=current then
  local nodes=game.ReplicatedStorage:FindFirstChild("CurveTestNodes")
  if not nodes or #nodes:GetChildren()~=(nodes:GetAttribute("ExpectedCount") or -1) then continue end
  map=current
  route=Route.new(nodes)
  local streamed=Route.new(map.RouteNodes)
  diagnostics:FireServer({streamedNodes=#map.RouteNodes:GetChildren(),streamedLength=streamed.length,
   completeNodes=#nodes:GetChildren(),completeLength=route.length})
 end
 local boat=workspace.PaddlePanic.Kayaks:FindFirstChild(player:GetAttribute("Boat") or "")
 if not boat or boat:GetAttribute("FinishTime") or shared:GetAttribute("Phase")~="Playing" then continue end
 local state=player:GetAttribute("PaddleState")
 if state~="Seated" and state~="Paddling" then continue end
 local hull=boat.Hull
 if boat:GetAttribute("Mode")=="Solo" and workspace:GetServerTimeNow()-boat:GetAttribute("StartsAt")<4 then continue end
 local nearest=route:nearest(hull.Position)
 local chosen=0
 local target=route:sample(math.min(route.length,nearest.along+75))*CFrame.new(chosen,0,0)
 if nearest.along>route.length-10 then target=route:sample(route.length)*CFrame.new(chosen,0,-30) end
 local desired=(target.Position-hull.Position)*Vector3.new(1,0,1)
 if desired.Magnitude<1 then continue end
 desired=desired.Unit
 local forward=hull.CFrame.LookVector
 local error=math.atan2(forward:Cross(desired).Y,forward:Dot(desired))
 local control=error*3-hull.AssemblyAngularVelocity.Y*.85
 toggle=not toggle
 local side=control>.08 and "Left" or control<-.08 and "Right" or toggle and "Left" or "Right"
 if boat.Seat2.Occupant==player.Character:FindFirstChildOfClass("Humanoid") then
  if math.abs(control)>.2 then continue end
  side=side=="Left" and "Right" or "Left"
 end
 shared.Action:FireServer(side)
end
