-- Studio server integration test. Pass the temporary test context described in Docs/Development/PHYSICS.md.
-- Run only in a disposable Play session with one connected player.
return function(context)
 local physics=context.physics
 local player=game.Players:GetPlayers()[1]
 assert(player and physics.players[player],"A loaded player is required")
 context.round.mode="Solo"
 context.launch(player,nil,workspace:GetServerTimeNow()-1)
 context.setPhase("Racing",workspace:GetServerTimeNow()+300)
 context.disasters.nextAt=math.huge
 task.wait(.2)
 local record=physics.players[player]
 local boat=record.boat
 local passed={}
 local function check(name,condition)
  assert(condition,name)
  table.insert(passed,name)
 end
 check("initial seating",record.state=="Seated")
 physics:eject(player,Vector3.new(0,20,0),Vector3.new(4,0,2),true)
 check("ragdoll enabled",record.ragdoll.active and record.state=="Ragdoll")
 check("duplicate ejection rejected",not physics:eject(player,Vector3.zero,Vector3.zero,true))
 task.wait(4)
 physics:recover(record,true)
 check("swimming recovery",record.state=="Swimming" and not record.ragdoll.active)
 record.character:PivotTo(CFrame.new(boat.hull.Position+Vector3.new(5,0,0)))
 check("empty alternate seat accepted",physics:interact(player,boat,2))
 check("duplicate boarding rejected",not physics:interact(player,boat,2))
 local deadline=os.clock()+4
 repeat task.wait(.1) until record.state=="Seated" or os.clock()>deadline
 check("alternate seat confirmed",boat.model.Seat2.Occupant==record.humanoid and record.state=="Seated")
 check("crew assignment follows seat",boat.members[2]==player)
 check("boarding impact protection",boat.collisionUntil>workspace:GetServerTimeNow()
  and not physics:eject(player,Vector3.xAxis,Vector3.zero))
 physics:eject(player,Vector3.new(0,20,0),Vector3.zero,true)
 task.wait(4)
 physics:recover(record,true)
 record.character:PivotTo(CFrame.new(boat.hull.Position+Vector3.new(5,0,0)))
 check("boarding starts",physics:interact(player,boat,1))
 physics:recover(record,true)
 check("recovery clears reservations",next(boat.reservations)==nil)
 boat.model:SetAttribute("Item","Rocket")
 boat.model:Destroy()
 task.wait(.3)
 check("lost boat restored",boat.model.Parent==workspace.PaddlePanic.Kayaks)
 check("item retained",boat.model:GetAttribute("Item")=="Rocket")
 check("crew retained",record.boat==boat and player:GetAttribute("Boat")==boat.model.Name)
 context.finishRound(workspace:GetServerTimeNow())
 check("round cleanup",record.state=="OnLand" and not record.force.Enabled and not record.ragdoll.active
  and next(physics.boats)==nil and player:GetAttribute("Boat")==nil)
 for _,connection in boat.connections do check("boat event disconnected",not connection.Connected) end
 return passed
end
