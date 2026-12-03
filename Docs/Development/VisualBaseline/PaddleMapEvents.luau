local Events={}
Events.__index=Events

function Events.new(map)
 local self=setmetatable({map=map,objects={},time=0},Events)
 for _,part in map.MovingObstacles:GetChildren() do
  table.insert(self.objects,{part=part,origin=part.CFrame,solid=part.CanCollide,alpha=part.Transparency})
 end
 return self
end

function Events:update(dt,boats,physics)
 self.time+=dt
 for _,entry in self.objects do
  local part=entry.part
  local period=part:GetAttribute("Period") or 14
  local phase=(self.time+(part:GetAttribute("Phase") or 0))%period
  if part:GetAttribute("Motion")=="Drift" then
   part.CFrame=entry.origin+entry.origin.RightVector*math.sin(phase/period*math.pi*2)*(part:GetAttribute("Amplitude") or 12)
  else
   local warning=period*.5
   local falling=period*.65
   local collapsed=phase>=falling
   if collapsed and not entry.collapsed and part.Name=="CollapsingBridge" then
    for boat in boats do
     local p=entry.origin:PointToObjectSpace(boat.hull.Position)
     if math.abs(p.X)<part.Size.X/2 and math.abs(p.Z)<part.Size.Z/2 and not boat.race.finished then
      physics:apply(boat,{velocity=entry.origin:VectorToWorldSpace(Vector3.new(0,12,-7)),spin=Vector3.new(1,0,1),eject=true,single=true})
     end
    end
   end
   entry.collapsed=collapsed
   part:SetAttribute("Warning",phase>=warning and phase<falling)
   part.CanCollide=entry.solid and phase<falling
   part.Transparency=phase>=falling and 1 or phase>=warning and .55 or entry.alpha
   part.CFrame=entry.origin-Vector3.yAxis*(phase>=falling and math.min(25,(phase-falling)*18) or 0)
  end
 end
end

function Events:destroy()
 for _,entry in self.objects do
  entry.part.CFrame=entry.origin
  entry.part.CanCollide=entry.solid
  entry.part.Transparency=entry.alpha
  entry.part:SetAttribute("Warning",nil)
 end
 table.clear(self.objects)
end
return Events

