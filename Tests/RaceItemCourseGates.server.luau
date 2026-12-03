-- Exercise the actual gate frames and order of every installed course.
local Race=require(game.ServerScriptService.PaddleRace)
local report={}
for _,map in game.ServerStorage.Maps:GetChildren() do
 if not map:IsA("Model") then continue end
 local hull=Instance.new("Part")
 hull.Anchored=true
 local race=Race.new(hull,map.Start.CFrame,map.Checkpoints)
 local function cross(gate,offset)
  hull.Position=gate.CFrame:PointToWorldSpace(Vector3.new(offset,0,1))
  race:resetSample(1)
  hull.Position=gate.CFrame:PointToWorldSpace(Vector3.new(offset,0,-1))
  race:update(1.1)
 end
 cross(race.route[#race.route],0)
 assert(race.index==0 and not race.finished,map.Name.." accepted finish before checkpoints")
 for i,g in race.route do
  cross(g,g.Size.X/2+2)
  assert(race.index==i-1,map.Name.." accepted a missed gate")
  cross(g,0)
  assert(race.index==i,map.Name.." rejected a valid gate "..i)
 end
 assert(race.finished and race.progress==1,map.Name)
 report[map.Name]=#race.route
 hull:Destroy()
end
return report
