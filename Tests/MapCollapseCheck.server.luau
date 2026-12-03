local ts=game:GetService("StudioTestService")
if ts:GetTestArgs()~="MapCollapse" then return end
local function run()
 local Events=require(script.Parent.PaddleMapEvents)
 local Physics=require(script.Parent.PaddlePhysics)
 local course=workspace.PaddlePanic
 local physics=Physics.new(course)
 local result={}
 for _,name in {"FrozenOcean","FloodedCity"} do
  local map=game.ServerStorage.Maps[name]:Clone();map.Name="CollapseArena";map.Parent=workspace
  physics:setMap(map)
  local target
  for _,p in map.MovingObstacles:GetChildren() do if p:GetAttribute("Motion")=="Collapse" then target=p;break end end
  local model=game.ServerStorage.PaddlePanicKayak:Clone();model:PivotTo(CFrame.new(target.Position.X,9,target.Position.Z));model.Parent=course.Kayaks
  local boat={model=model,hull=model.Hull,members={},startsAt=workspace:GetServerTimeNow()-1,race={progress=0},capsizes=0}
  boat.hull.Anchored=false;physics:attachBoat(boat)
  local events=Events.new(map)
  local period=target:GetAttribute("Period");local phase=target:GetAttribute("Phase") or 0
  local original=target.CFrame
  events:update(period*.55-phase,{[boat]=true},physics)
  assert(target:GetAttribute("Warning")==true,name.." warning")
  events:update(period*.15,{[boat]=true},physics)
  assert(target.Transparency==1 and not target.CanCollide and target.Position.Y<original.Y,name.." collapse")
  task.wait(.05)
  if name=="FloodedCity" then assert(boat.hull.AssemblyLinearVelocity.Z<-1,"bridge impulse") end
  events:update(period*.4,{[boat]=true},physics)
  assert(not target:GetAttribute("Warning") and target.Transparency<1,name.." restoration")
  events:destroy();assert(target.CFrame==original,name.." reset")
  physics:removeBoat(boat);model:Destroy();physics:setMap(nil);map:Destroy()
  table.insert(result,name.." warning, collapse, restoration, cleanup passed")
 end
 return result
end
local ok,r=pcall(run);ts:EndTest({ok=ok,result=r})
