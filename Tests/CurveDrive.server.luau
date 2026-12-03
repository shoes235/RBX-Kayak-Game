local ts=game:GetService("StudioTestService")
if ts:GetTestArgs()~="CurvedCourse" then return end
local Maps=require(script.Parent.PaddleMaps)
local Physics=require(script.Parent.PaddlePhysics)
local Route=require(script.Parent.PaddleRoute)
local shared=game.ReplicatedStorage.PaddlePanic
local physics
local report={finishes={},diagnostics={},impacts={}}
local collide=Physics.collision
Physics.collision=function(self,boat,other)
 local before=boat.model:GetAttribute("LastImpact")
 collide(self,boat,other)
 local after=boat.model:GetAttribute("LastImpact")
 if after and before~=after then
  local item={mode=boat.model:GetAttribute("Mode"),part=other:GetFullName(),strength=after,position=tostring(boat.hull.Position)}
  table.insert(report.impacts,item)
  print("CURVE_IMPACT",game:GetService("HttpService"):JSONEncode(item))
 end
end
local current=Physics.current
Physics.current=function(self,p) physics=self;return current(self,p) end
local loadMap=Maps.load
Maps.load=function(self)
 if not self.previous then
  local enabled={}
  for _,m in self.storage:GetChildren() do enabled[m]=m:GetAttribute("Enabled");m:SetAttribute("Enabled",m.Name=="PirateBay") end
  local map=loadMap(self)
  for m,value in enabled do m:SetAttribute("Enabled",value) end
  -- Separate steering/geometry measurement from random blast recovery.
  map:SetAttribute("DisasterMinInterval",10000)
  map:SetAttribute("DisasterMaxInterval",10000)
  return map
 end
 return loadMap(self)
end
local function waitFor(f,seconds,label)
 local untilTime=os.clock()+seconds
 repeat task.wait(.1) until f() or os.clock()>untilTime
 assert(f(),"Timeout: "..label)
end
game.ReplicatedStorage.CurveDiagnostics.OnServerEvent:Connect(function(player,data)
 report.diagnostics[player.Name]=data
 print("CURVE_ROUTE_DIAGNOSTICS",player.Name,game:GetService("HttpService"):JSONEncode(data))
end)
local function run()
 waitFor(function()return physics and shared:GetAttribute("Phase")=="Playing" end,90,"launch")
 local boats={}
 for boat in physics.boats do table.insert(boats,boat) end
 assert(#boats==2,"Expected solo and duo")
 local nodes=physics.map.RouteNodes:Clone()
 nodes.Name="CurveTestNodes"
 nodes:SetAttribute("ExpectedCount",#nodes:GetChildren())
 nodes.Parent=game.ReplicatedStorage
 shared:SetAttribute("CurveDrive",true)
 waitFor(function()
  for _,boat in boats do if not boat.race.finished then return false end end
  return true
 end,299,"curved natural finish")
 for _,boat in boats do table.insert(report.finishes,{mode=boat.model:GetAttribute("Mode"),seconds=boat.race.finished-boat.startsAt,index=boat.race.index,strokes=boat.strokes}) end
 shared:SetAttribute("CurveDrive",false)
 waitFor(function()return shared:GetAttribute("Phase")=="Intermission" end,35,"cleanup")
 assert(not workspace.PaddlePanic:FindFirstChild("ActiveMap"),"Old map remains")
 waitFor(function()return shared:GetAttribute("Phase")=="Playing" end,60,"next round")
 assert(shared:GetAttribute("MapId")~="PirateBay","Map repeated")
 local boat=next(physics.boats)
 local route=Route.new(physics.map.RouteNodes)
 local gate=physics.map.Checkpoints:FindFirstChild("Gate5")
 boat.race.respawn=CFrame.new(gate.Position.X,9,gate.Position.Z)*gate.CFrame.Rotation*CFrame.new(0,0,-7)
 boat.model:PivotTo(CFrame.new(10000,-50,10000))
 waitFor(function()return (boat.hull.Position-boat.race.respawn.Position).Magnitude<25 end,5,"rotated recovery")
 assert(boat.hull.CFrame.LookVector:Dot(gate.CFrame.LookVector)>.95,"Recovery heading")
 report.recovery=true;report.mapCleanup=true
 return report
end
local ok,result=pcall(run)
ts:EndTest({ok=ok,result=result,report=report})
