local config = require(game.ReplicatedStorage.PaddlePanic.RaceConfig)
local Race = {}
Race.__index = Race

function Race.new(hull, start, gates)
 local route=gates:GetChildren()
 for _,gate in route do
  assert(gate:IsA("BasePart") and typeof(gate:GetAttribute("Order"))=="number","Invalid checkpoint: "..gate.Name)
 end
 table.sort(route,function(a,b) return a:GetAttribute("Order")<b:GetAttribute("Order") end)
 assert(#route>0,"Race requires checkpoints and a finish gate")
 for i,gate in route do
  assert(gate:GetAttribute("Order")==i,"Checkpoint Order must be unique and consecutive")
  local origin=i==1 and start.Position or route[i-1].Position
  assert(((gate.Position-origin)*Vector3.new(1,0,1)).Magnitude>.01,"Route segment is empty")
 end
 return setmetatable({route=route,hull=hull,previous=hull.Position,start=start,respawn=start,index=0,progress=0},Race)
end

function Race:resetSample(now)
 self.previous=self.hull.Position
 self.previousAt=now
end

function Race:update(now)
 if self.finished or self.dnf then return end
 local position,previous=self.hull.Position,self.previous
 local previousAt=self.previousAt or now
 self.previous,self.previousAt=position,now
 if (position-previous).Magnitude>config.MaxSampleDistance then return end
 -- Only the next gate advances the team; local -Z is its forward direction.
 while self.index<#self.route do
  local gate=self.route[self.index+1]
  local a,b=gate.CFrame:PointToObjectSpace(previous),gate.CFrame:PointToObjectSpace(position)
  if a.Z<=0 or b.Z>0 then break end
  local fraction=a.Z/(a.Z-b.Z)
  local crossing=a:Lerp(b,fraction)
  if math.abs(crossing.X)>gate.Size.X/2 or math.abs(crossing.Y)>gate.Size.Y/2 then break end
  self.index+=1
  if self.index==#self.route then
   self.finished=previousAt+(now-previousAt)*fraction
   self.progress=1
   return
  end
  local point=gate.CFrame:PointToWorldSpace(Vector3.new(0,0,-config.RespawnOffset))
  point=Vector3.new(point.X,gate:GetAttribute("RespawnHeight") or self.start.Y,point.Z)
  local forward=gate.CFrame.LookVector*Vector3.new(1,0,1)
  self.respawn=CFrame.lookAt(point,point+forward.Unit)
 end
 local origin=self.index==0 and self.start.Position or self.route[self.index].Position
 local segment=(self.route[self.index+1].Position-origin)*Vector3.new(1,0,1)
 local along=math.clamp((position-origin):Dot(segment)/segment:Dot(segment),0,.999)
 self.progress=(self.index+along)/#self.route
end

function Race.sort(boats)
 table.sort(boats,function(a,b)
  local x,y=a.race,b.race
  if x.finishRank and y.finishRank then return x.finishRank<y.finishRank end
  if x.finished and y.finished then
   if x.finished~=y.finished then return x.finished<y.finished end
  elseif x.finished or y.finished then return x.finished~=nil end
  if x.progress~=y.progress then return x.progress>y.progress end
  return a.model.Name<b.model.Name
 end)
end
return Race

