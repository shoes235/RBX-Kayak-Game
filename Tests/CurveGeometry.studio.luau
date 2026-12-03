local Route=require(game.ServerScriptService.PaddleRoute)
-- Edit-mode require caches survive source edits; compile a fresh copy for verification.
local fresh=game.ServerScriptService.PaddleRace:Clone()
fresh.Name="CurveRaceVerification";fresh.Parent=game.ServerScriptService
local Race=require(fresh)
fresh:Destroy()
local report={}
for _,map in game.ServerStorage.Maps:GetChildren() do
 local route=Route.new(map.RouteNodes)
 local hull=Instance.new("Part")
 hull.CFrame=map.Start.CFrame
 local race=Race.new(hull,map.Start.CFrame,map.Checkpoints)
 for distance=0,route.length,10 do
  hull.CFrame=route:sample(distance)
  race:update(distance/30)
 end
 hull.CFrame=route:sample(route.length)*CFrame.new(0,0,-5)
 race:update(route.length/30+1)
 assert(race.finished,map.Name.." missed oriented gate "..race.index)
 local turns=0;local reverse=false
 for i,segment in route.segments do
  if segment.direction.Z>.1 then reverse=true end
  if i>1 and route.segments[i-1].direction:Dot(segment.direction)<.999 then turns+=1 end
 end
 assert(turns>10,map.Name.." lacks turns")
 table.insert(report,{map=map.Name,length=route.length,gates=race.index,turnSegments=turns,positiveZLeg=reverse})
 hull:Destroy()
end
return report
