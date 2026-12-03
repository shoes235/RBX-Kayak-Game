-- Run in Studio with this chunk; all test instances are unparented and destroyed.
local module=game.ServerScriptService.PaddleRace:Clone()
module.Parent=game.ServerScriptService
local Race=require(module)
module:Destroy()
local checks={}
local function check(name,value) assert(value,name);table.insert(checks,name) end
local hull=Instance.new("Part")
local function sample(race,gate,x)
 local before=gate.CFrame:PointToWorldSpace(Vector3.new(x or 0,-8,2))
 hull.Position=before
 race:resetSample(10)
 hull.Position=before+gate.CFrame.LookVector*4
 race:update(12)
end
for _,map in game.ServerStorage.Maps:GetChildren() do
 hull.Position=map.Start.Position
 local race=Race.new(hull,map.Start.CFrame,map.Checkpoints)
 sample(race,race.route[#race.route])
 check(map.Name.." rejects skipped finish",not race.finished and race.index==0)
 sample(race,race.route[1],race.route[1].Size.X)
 check(map.Name.." rejects outside gate",race.index==0)
 for _,gate in race.route do sample(race,gate) end
 check(map.Name.." sequential finish",race.index==#race.route and race.finished and math.abs(race.finished-11)<0.001)
end
local gates=Instance.new("Folder")
for i=1,2 do
 local g=Instance.new("Part")
 g.Size=Vector3.new(20,30,2)
 g.CFrame=CFrame.new(i*20,10,0)*CFrame.Angles(0,-math.pi/2,0)
 g:SetAttribute("Order",i)
 g.Parent=gates
end
hull.Position=Vector3.new(0,2,0)
local race=Race.new(hull,CFrame.new(hull.Position),gates)
hull.Position=Vector3.new(10,2,0)
race:update(1)
check("rotated route projected progress",math.abs(race.progress-.25)<.001)
sample(race,race.route[1])
check("rotated gate crosses forward",race.index==1)
hull.Position=Vector3.new(50,2,0)
race:resetSample(12)
hull.Position=Vector3.new(30,2,0)
race:update(13)
check("reverse finish rejected",not race.finished)
hull.Position=Vector3.new(-20,2,0)
race:resetSample(14)
hull.Position=Vector3.new(50,2,0)
race:update(15)
check("large teleport rejected",not race.finished)
sample(race,race.route[2])
check("rotated finish timestamp interpolated",race.finished and math.abs(race.finished-11)<0.001)
local boats={
 {model={Name="A"},race={finished=12,progress=1}},
 {model={Name="Z"},race={finished=11,progress=1}},
 {model={Name="B"},race={progress=.9}},
}
Race.sort(boats)
check("finish time beats iteration and name order",boats[1].model.Name=="Z" and boats[2].model.Name=="A")
boats[1].race.finishRank=1
boats[2].race.finishRank=2
boats[1].race.finished=99
Race.sort(boats)
check("final rank remains locked",boats[1].model.Name=="Z")
gates:GetChildren()[2]:SetAttribute("Order",1)
check("duplicate checkpoint order rejected",not pcall(Race.new,hull,CFrame.new(),gates))
gates:Destroy()
hull:Destroy()
return checks
