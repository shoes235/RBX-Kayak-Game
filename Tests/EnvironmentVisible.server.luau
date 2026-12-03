return function(c)
 local f=Instance.new('BindableFunction')
 f.Name='EnvironmentBridge';f.Parent=game.ServerStorage
 f.OnInvoke=function(action,id)
  if action=='prepare' then
   c.voting.map=id;c.voting.mode='Classic';c.modes:choose('Classic');c.round:set('Preparing')
   if not c.round.events.prepare(c.round.events.candidates(),workspace:GetServerTimeNow()+2) then return false end
   c.round:set('Starting',workspace:GetServerTimeNow()+2);task.wait(2)
   local now=workspace:GetServerTimeNow();c.round.events.start(now);c.round:set('Playing',now+600)
   return true
  elseif action=='reset' then
   c.round:set('Results');c.round.events.results();c.round:set('Resetting');c.round.events.reset();return true
  elseif action=='preview' then
   local map=c.maps:load(id)
   local low,high=Vector3.new(math.huge,math.huge,math.huge),Vector3.new(-math.huge,-math.huge,-math.huge)
   for _,p in map:GetDescendants() do
    if p:IsA('BasePart') and p.Transparency<.95 then
     local a,b=p.Position-p.Size/2,p.Position+p.Size/2
     low=Vector3.new(math.min(low.X,a.X),math.min(low.Y,a.Y),math.min(low.Z,a.Z))
     high=Vector3.new(math.max(high.X,b.X),math.max(high.Y,b.Y),math.max(high.Z,b.Z))
    end
   end
   local center,size=(low+high)/2,high-low
   return {center={center.X,center.Y,center.Z},size={size.X,size.Y,size.Z}}
  elseif action=='finish' then
   local b=next(c.physics.boats)
   for _,gate in b.race.route do
    b.model:PivotTo(gate.CFrame*CFrame.new(0,-7,5));b.hull.AssemblyLinearVelocity=Vector3.zero
    b.race:resetSample(workspace:GetServerTimeNow());task.wait(.08)
    b.model:PivotTo(gate.CFrame*CFrame.new(0,-7,-5));b.hull.AssemblyLinearVelocity=Vector3.zero;task.wait(.18)
   end
   return b.race.finished~=nil
  end
 end
end
