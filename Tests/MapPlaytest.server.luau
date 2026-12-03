-- Install temporarily in ServerScriptService; invoke ExecuteMultiplayerTestAsync(3,"MapsIntegration").
local test=game:GetService("StudioTestService")
if test:GetTestArgs()~="MapsIntegration" then return end
local shared=game.ReplicatedStorage.PaddlePanic
local Physics=require(script.Parent.PaddlePhysics)
local Maps=require(script.Parent.PaddleMaps)
local Disaster=require(script.Parent.PaddleDisasters)
local Events=require(script.Parent.PaddleMapEvents)
local originalCurrent=Physics.current
local physics
Physics.current=function(self,p) physics=self;return originalCurrent(self,p) end
local report={checks={},naturalFinishes={}}
local function check(name,condition)
 assert(condition,name)
 table.insert(report.checks,name)
end
local function waitFor(f,seconds,label)
 local deadline=os.clock()+seconds
 repeat task.wait(.1) until f() or os.clock()>deadline
 assert(f(),"Timeout: "..label)
end
local function run()
 waitFor(function() return shared:GetAttribute("Phase")=="Playing" and physics end,65,"first round")
 local firstMap=shared:GetAttribute("MapId")
 local solo,duo
 for boat in physics.boats do
  if boat.model:GetAttribute("Mode")=="Solo" then solo=boat else duo=boat end
 end
 check("three clients assigned solo and duo",solo and duo and duo.model.Seat1.Occupant and duo.model.Seat2.Occupant)
 shared:SetAttribute("MapTestMode","Drive")
 waitFor(function() return solo.race.finished and duo.race.finished end,295,"natural solo and duo finish")
 for _,boat in {solo,duo} do
  local elapsed=boat.race.finished-boat.startsAt
  table.insert(report.naturalFinishes,{map=firstMap,mode=boat.model:GetAttribute("Mode"),seconds=elapsed,strokes=boat.strokes})
  check(boat.model:GetAttribute("Mode").." natural finish in 180-300 seconds",elapsed>=180 and elapsed<=300)
 end
 shared:SetAttribute("MapTestMode","Pause")
 waitFor(function() return shared:GetAttribute("Phase")=="Intermission" end,25,"map cleanup")
 check("map removed after results",not workspace.PaddlePanic:FindFirstChild("ActiveMap"))
 check("no old boats",#workspace.PaddlePanic.Kayaks:GetChildren()==0)
 waitFor(function() return shared:GetAttribute("Phase")=="Playing" end,40,"second round")
 check("no consecutive map repeat",shared:GetAttribute("MapId")~=firstMap)
 local boat=next(physics.boats)
 local player=boat.members[1]
 local record=physics.players[player]
 local checkpoint=boat.race.respawn
 boat.model:PivotTo(CFrame.new(500,-40,-400))
 waitFor(function() return (boat.hull.Position-checkpoint.Position).Magnitude<20 end,5,"out of bounds boat recovery")
 check("boat returned to checkpoint",true)
 waitFor(function() return record.state=="Swimming" end,5,"swim recovery")
 record.character:PivotTo(boat.model.Seat1.CFrame+Vector3.new(5,0,0))
 check("reboarding accepted",physics:interact(player,boat,1))
 waitFor(function() return record.state=="Seated" end,5,"reboarding")
 check("reboarding confirmed",boat.model.Seat1.Occupant==record.humanoid)
 physics:capsize(boat)
 waitFor(function() return record.state=="Swimming" end,7,"capsize swimming")
 record.character:PivotTo(CFrame.new(boat.hull.Position+Vector3.new(5,0,0)))
 check("solo can right kayak",physics:interact(player,boat,nil))
 record.character:PivotTo(boat.model.Seat1.CFrame+Vector3.new(5,0,0))
 check("reboard after righting",physics:interact(player,boat,1))
 waitFor(function() return record.state=="Seated" end,5,"righted boarding")
 -- Actual map instances and moving objects run in the server physics world.
 local originalMap=physics.map
 local originalRespawn=boat.race.respawn
 local temp=Instance.new("Folder");temp.Name="MapTestArena";temp.Parent=workspace
 local isolatedShared=Instance.new("Folder")
 for _,template in game.ServerStorage.Maps:GetChildren() do
  local map=template:Clone();map.Parent=temp
  physics:setMap(map)
  local d=Disaster.new(map,map.Checkpoints,isolatedShared,map)
  local events=Events.new(map)
  for _,eventType in string.split(map:GetAttribute("DisasterTypes"),",") do
   local site
   for _,p in map.HazardSites:GetChildren() do if p:GetAttribute("EventType")==eventType then site=p;break end end
   d.sites={site}
   -- A tsunami travels +70-age*17 from its warning center.
   local offset=eventType=="TSUNAMI" and 70-.1*17 or 10
   boat.race.respawn=CFrame.new(site.Position+Vector3.new(0,0,offset))
   physics:recoverBoat(boat)
   boat.collisionUntil=math.huge
   boat.shieldUntil=0
   local now=workspace:GetServerTimeNow()
   d:warn(boat,now)
   check(template.Name.." "..eventType.." warning",d.current and isolatedShared:GetAttribute("Disaster")==eventType)
   local state=d.current
   local before=boat.hull.AssemblyLinearVelocity
   d:update(state.startsAt+.1,.1,{[boat]=true})
   task.wait(.05)
   check(template.Name.." "..eventType.." physical response",(boat.hull.AssemblyLinearVelocity-before).Magnitude>.1)
   d:update(state.startsAt+state.definition.duration+.1,.1,{[boat]=true})
   check(template.Name.." "..eventType.." cleanup",not d.current and #d.parent:GetChildren()==0 and not isolatedShared:GetAttribute("Disaster"))
  end
  local moving=map.MovingObstacles:GetChildren()
  if #moving>0 then
   local initial=moving[1].CFrame
   events:update(2,{[boat]=true},physics)
   if moving[1]:GetAttribute("Motion")=="Drift" then check(template.Name.." obstacle moves",moving[1].CFrame~=initial) end
   for _,part in moving do
    if part:GetAttribute("Motion")=="Collapse" then
     local period=part:GetAttribute("Period")
     local phase=part:GetAttribute("Phase") or 0
     events:update((period*.7-phase-events.time)%period,{[boat]=true},physics)
     check(template.Name.." collapse opens water",not part.CanCollide and part.Transparency==1)
     break
    end
   end
   events:destroy()
   check(template.Name.." obstacle reset",moving[1].CFrame==initial)
  else events:destroy() end
  d:destroy()
  physics:setMap(originalMap)
  map:Destroy()
 end
 temp:Destroy();isolatedShared:Destroy()
 boat.race.respawn=originalRespawn;boat.collisionUntil=0
 physics:recoverBoat(boat)
 check("map test arena cleaned",not workspace:FindFirstChild("MapTestArena"))
 return report
end
local ok,result=pcall(run)
test:EndTest({ok=ok,result=ok and result or tostring(result),report=report})
