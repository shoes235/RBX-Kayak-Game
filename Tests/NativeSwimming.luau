return function(c)
 local p=game.Players:GetPlayers()[1]
 c.round:set("Intermission",workspace:GetServerTimeNow()-1)
 local deadline=os.clock()+15
 repeat task.wait(.2) until c.physics.players[p] and c.physics.players[p].boat or os.clock()>deadline
 task.wait(4)
 local r=assert(c.physics.players[p])
 local boat=assert(r.boat)
 c.physics:eject(p,Vector3.new(18,20,0),Vector3.new(5,0,4),true)
 task.wait(3)
 local checks={}
 local function check(name,condition) assert(condition,name);table.insert(checks,name) end
 r.character:PivotTo(CFrame.new(boat.hull.Position+Vector3.new(5,0,0)))
 r.root.AssemblyLinearVelocity=Vector3.zero
 check("boarding accepted",c.physics:interact(p,boat,1))
 task.wait(1.5)
 check("boarding confirmed",r.state=="Seated")
 check("paddling restored",c.physics:canPaddle(p,boat))
 boat:stroke(p,"Left",workspace:GetServerTimeNow())
 check("paddle stroke applied",boat.strokes>0)
 c.physics:eject(p,Vector3.new(20,20,0),Vector3.new(5,0,5),true)
 check("ragdoll started",r.state=="Ragdoll")
 task.wait(4)
 check("splash recovered",r.state=="Swimming")
 check("native state machine enabled",r.humanoid.EvaluateStateMachine)
 check("native control owner",r.root:GetNetworkOwner()==p)
 check("custom posture removed",not r.root:FindFirstChild("SwimOrientation"))
 check("current has no buoyancy",r.force.Force.Y==0)
 check("health preserved",r.humanoid.Health==100)
 return checks
end