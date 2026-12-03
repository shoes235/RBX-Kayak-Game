-- Temporary LocalScript. Observes the normal HUD stream and uses real paddle inputs.
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local remote=shared:WaitForChild("FiveThemesDriveTest",10)
if not remote then return end
local Route=require(game.ReplicatedStorage:WaitForChild("FiveThemesDriveRoute"))
local player=game.Players.LocalPlayer
local status={coursePoints=0,courseGates=0,sawStandings=false,sawSpectator=false,paddleInputs=0,swimmingSamples=0}
shared:WaitForChild("RaceHUDSnapshot").OnClientEvent:Connect(function(packet)
 if packet.course then
  status.coursePoints=#packet.course.points;status.courseGates=#packet.course.gates
  status.courseMapName=packet.course.name;status.sawStandings=false
 end
 if packet.teams and #packet.teams>0 then status.sawStandings=true end
end)
player.PlayerGui:WaitForChild("PaddleHUD")
remote:FireServer("ready")
local route,routeMapId,toggle,nextStatus,nextBoard=nil,nil,false,0,0
while task.wait(.12) do
 local mapId=shared:GetAttribute("MapId")
 if mapId~=routeMapId then
  route=nil;routeMapId=mapId;status.mapId=mapId
  status.paddleInputs=0;status.swimmingSamples=0;status.sawSpectator=false
  status.routeNodes=nil;status.routeLength=nil
 end
 if os.clock()>=nextStatus then
  nextStatus=os.clock()+2
  status.sawSpectator=status.sawSpectator or player:GetAttribute("Spectating")==true
  remote:FireServer("status",status)
 end
 if shared:GetAttribute("FiveThemesDriving")~=true then continue end
 if not route then
  local nodes=game.ReplicatedStorage:FindFirstChild("FiveThemesDriveNodes")
  if not nodes or nodes:GetAttribute("MapId")~=mapId or #nodes:GetChildren()~=nodes:GetAttribute("ExpectedCount") then continue end
  route=Route.new(nodes)
  status.routeNodes=#nodes:GetChildren();status.routeLength=route.length
  shared.RaceHUDSnapshot:FireServer()
 end
 local boat=workspace.PaddlePanic.Kayaks:FindFirstChild(player:GetAttribute("Boat") or "")
 if not boat or not boat:FindFirstChild("Hull") or boat:GetAttribute("FinishTime") or shared:GetAttribute("Phase")~="Playing" then continue end
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if not humanoid then continue end
 local state=player:GetAttribute("PaddleState")
 if state=="Swimming" or state=="OnLand" then
  status.swimmingSamples+=1
  humanoid:MoveTo(boat.Hull.Position)
  if os.clock()>=nextBoard then nextBoard=os.clock()+.5;remote:FireServer("reboard") end
  continue
 end
 if state~="Seated" and state~="Paddling" then continue end
 if boat:GetAttribute("Mode")=="Solo" and workspace:GetServerTimeNow()-boat:GetAttribute("StartsAt")<4 then continue end
 local hull=boat.Hull
 local nearest=route:nearest(hull.Position)
 local target=route:sample(math.min(route.length,nearest.along+75))
 if nearest.along>route.length-10 then target=route:sample(route.length)*CFrame.new(0,0,-30) end
 local desired=(target.Position-hull.Position)*Vector3.new(1,0,1)
 if desired.Magnitude<1 then continue end
 desired=desired.Unit
 local forward=hull.CFrame.LookVector
 local error=math.atan2(forward:Cross(desired).Y,forward:Dot(desired))
 local control=error*3-hull.AssemblyAngularVelocity.Y*.85
 toggle=not toggle
 local side=control>.08 and "Left" or control<-.08 and "Right" or toggle and "Left" or "Right"
 if boat:GetAttribute("ControlMode")=="Duo" then
  local seat1=boat:FindFirstChild("Seat1")
  local seat2=boat:FindFirstChild("Seat2")
  if not seat1 or not seat2 then continue end
  if seat1.Occupant==humanoid and side~="Left" or seat2.Occupant==humanoid and side~="Right" then continue end
 end
 shared.Action:FireServer(side);status.paddleInputs+=1
end
