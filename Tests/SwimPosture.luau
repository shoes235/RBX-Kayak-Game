-- Studio integration test: call with the existing Physics instance and a seated player.
return function(physics,player)
 local r=assert(physics.players[player])
 local boat=assert(r.boat)
 local passed={}
 local function check(name,condition)
  assert(condition,name)
  table.insert(passed,name)
 end
 physics:eject(player,Vector3.new(20,22,0),Vector3.new(8,0,5),true)
 check("orientation disabled during ragdoll",not r.orientation.Enabled)
 task.wait(3)
 check("swimming after splash",r.state=="Swimming")
 for _=1,10 do
  check("swimmer remains upright",r.root.CFrame.UpVector.Y>.9)
  task.wait(.1)
 end
 r.character:PivotTo(CFrame.new(boat.hull.Position+Vector3.new(5,0,0)))
 r.root.AssemblyLinearVelocity=Vector3.zero
 check("boarding accepted",physics:interact(player,boat,1))
 check("orientation disabled during boarding",not r.orientation.Enabled)
 local deadline=os.clock()+4
 repeat task.wait(.1) until r.state=="Seated" or os.clock()>deadline
 check("boarding completed",r.state=="Seated")
 check("orientation disabled while seated",not r.orientation.Enabled)
 physics:clear(player)
 check("orientation disabled after cleanup",not r.orientation.Enabled)
 return passed
end
