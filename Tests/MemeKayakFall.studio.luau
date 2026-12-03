-- Call from the live two-client test after a skin has been equipped.
-- Controlled avatar placement uses existing Terrain water; no map or production data is edited.
return function(c,boat,skinId)
 assert(game:GetService("RunService"):IsStudio(),"Studio integration test only")
 assert(c.data.store==nil,"Never write actual player profiles")
 local physics=c.physics
 local config=require(game.ReplicatedStorage.PaddlePanic.PhysicsConfig)
 local report={skin=skinId,mode=boat.model:GetAttribute("Mode"),checks={}}
 local members=table.clone(boat.members)
 local model=boat.model
 local hull=boat.hull
 local size=hull.Size
 local checkpoints=boat.race.index
 local records={}
 local function check(name,value)
  assert(value,skinId..": "..name)
  table.insert(report.checks,name)
 end
 local function waitFor(predicate,label,seconds)
  local deadline=os.clock()+seconds
  repeat task.wait(.05) until predicate() or os.clock()>=deadline
  if not predicate() then
   local details={"capsized="..tostring(boat.capsized),"up="..tostring(hull.CFrame.UpVector.Y)}
   for slot,record in records do
    local seat=model["Seat"..slot]
    table.insert(details,string.format("slot%d state=%s humanoid=%s sit=%s seat=%s occupant=%s distance=%.2f ragdoll=%s",
     slot,tostring(record.state),record.humanoid:GetState().Name,tostring(record.humanoid.Sit),
     tostring(record.humanoid.SeatPart),tostring(seat.Occupant),(record.root.Position-seat.Position).Magnitude,
     tostring(record.ragdoll.active)))
   end
   error(skinId..": "..label.."; "..table.concat(details,"; "))
  end
  check(label,true)
 end
 for slot,player in members do
  records[slot]=assert(physics.players[player],"Missing physics player")
  check("initial seat "..slot,model["Seat"..slot].Occupant==records[slot].humanoid)
 end
 check("active race",physics:activeBoat(boat))
 check("expected cosmetic",model:GetAttribute("CosmeticKayak")==skinId and model:FindFirstChild("ShopVisual")~=nil)

 local waterParams=RaycastParams.new()
 waterParams.FilterType=Enum.RaycastFilterType.Include
 waterParams.FilterDescendantsInstances={workspace.Terrain}
 waterParams.IgnoreWater=false
 local excluded={model}
 for _,record in records do table.insert(excluded,record.character) end
 local clearance=OverlapParams.new()
 clearance.FilterType=Enum.RaycastFilterType.Exclude
 clearance.FilterDescendantsInstances=excluded
 clearance.RespectCanCollide=true
 local function clearWater(position,halfWidth)
  local overlaps=workspace:GetPartBoundsInBox(CFrame.new(position),Vector3.new(halfWidth*2,12,halfWidth*2),clearance)
  if #overlaps>0 then
   local names={}
   for i=1,math.min(#overlaps,8) do
    local part=overlaps[i]
    table.insert(names,part:GetFullName().." position="..tostring(part.Position).." size="..tostring(part.Size))
   end
   return false,string.format("colliders=%d [%s]",#overlaps,table.concat(names," | "))
  end
  local region=Region3.new(position-Vector3.new(halfWidth,6,halfWidth),position+Vector3.new(halfWidth,-2,halfWidth)):ExpandToGrid(4)
  local materials,occupancy=workspace.Terrain:ReadVoxels(region,4)
  for x,plane in ipairs(materials) do for y,row in ipairs(plane) do for z,material in ipairs(row) do
   if material~=Enum.Material.Water or occupancy[x][y][z]<.9 then
    local cell=region.CFrame.Position-region.Size/2+Vector3.new(x-.5,y-.5,z-.5)*4
    return false,string.format("voxel[%d,%d,%d] center=%s material=%s occupancy=%.4f regionCenter=%s regionSize=%s",
     x,y,z,tostring(cell),material.Name,occupancy[x][y][z],tostring(region.CFrame.Position),tostring(region.Size))
   end
  end end end
  return true
 end
 local testFrame
 local route=physics.route
 local startAlong=route and route:nearest(boat.start.Position).along or 0
 for distance=40,240,40 do
  local cf=route and route:sample(startAlong+distance) or boat.start*CFrame.new(0,0,-distance)
  local p=Vector3.new(cf.X,physics:waterHeight(cf.Position),cf.Z)
  if clearWater(p,20) then testFrame=CFrame.lookAt(p,p+cf.LookVector);break end
 end
 assert(testFrame,skinId..": no clear deep-water test location near start")
 report.waterPosition={testFrame.X,testFrame.Y,testFrame.Z}
 local function stopCharacter(record)
  -- Ragdoll limbs are separate assemblies, so resetting only the root leaves launch momentum.
  for _,part in record.character:GetDescendants() do
   if part:IsA("BasePart") then
    part.AssemblyLinearVelocity=Vector3.zero
    part.AssemblyAngularVelocity=Vector3.zero
   end
  end
 end
 local function placeInWater(record,slot)
  local side=slot==1 and 1 or -1
  local attempts={}
  for _,offset in {Vector3.new(side*config.RecoveryOffset,0,0),Vector3.new(-side*config.RecoveryOffset,0,0),
   Vector3.new(0,0,config.RecoveryOffset),Vector3.new(0,0,-config.RecoveryOffset)} do
   local point=hull.CFrame:PointToWorldSpace(offset)
   local surface=physics:waterHeight(point)
   local hit=workspace:Raycast(Vector3.new(point.X,surface+8,point.Z),Vector3.new(0,-32,0),waterParams)
   local clear,reason=false,"no ray hit"
   if hit then clear,reason=clearWater(hit.Position,3) end
   if hit and hit.Material==Enum.Material.Water and clear then
    record.character:PivotTo(CFrame.new(hit.Position-Vector3.yAxis*1.5))
    stopCharacter(record)
    check("real water contact "..slot,physics:inWater(record))
    return
   end
   table.insert(attempts,string.format("point=%s surface=%.3f rayOrigin=%s rayDirection=(0,-32,0) hit=%s clear=%s reason=%s",
    tostring(point),surface,tostring(Vector3.new(point.X,surface+8,point.Z)),
    hit and (hit.Instance:GetFullName().." position="..tostring(hit.Position).." material="..hit.Material.Name.." normal="..tostring(hit.Normal)) or "nil",
    tostring(clear),tostring(reason)))
  end
  error(skinId..": no existing Terrain water near the boat; slot="..slot
   .." hull="..tostring(hull.CFrame).." testFrame="..tostring(testFrame)
   .." modelPivot="..tostring(model:GetPivot()).." root="..tostring(record.root.Position)
   .." hullVelocity="..tostring(hull.AssemblyLinearVelocity).." hullAngular="..tostring(hull.AssemblyAngularVelocity)
   .." attempts: "..table.concat(attempts," || "))
 end
 local function nearSeat(record,slot)
  record.character:PivotTo(model["Seat"..slot].CFrame+hull.CFrame.RightVector*(slot==1 and 4 or -4))
  stopCharacter(record)
 end
 local function board(slot)
  local record=records[slot]
  nearSeat(record,slot)
  check("server reboard accepted "..slot,physics:interact(members[slot],boat,slot))
  waitFor(function()
   return record.state=="Seated" and model["Seat"..slot].Occupant==record.humanoid
  end,"reboard confirmed "..slot,config.BoardingTimeout+3)
  check("boarding reservation released "..slot,boat.reservations[slot]==nil and not record.ragdoll.active)
  check("paddle permission restored "..slot,physics:canPaddle(members[slot],boat))
 end
 local function resetPosition(cf)
  local destination=cf or testFrame
  local delta=destination*model:GetPivot():Inverse()
  local characterTargets={}
  -- Characters live outside the boat model even while SeatWeld joins their assemblies.
  -- Snapshot every target before moving anything, then move the whole fixture without yielding.
  for slot,record in records do characterTargets[slot]=delta*record.character:GetPivot() end
  model:PivotTo(destination)
  for slot,record in records do record.character:PivotTo(characterTargets[slot]) end
  for _,record in records do stopCharacter(record) end
  hull.AssemblyLinearVelocity=Vector3.zero
  hull.AssemblyAngularVelocity=Vector3.zero
 end

 resetPosition()
 -- Removing the seat state must flow through the production update -> eject path.
 local fallen=records[1]
 fallen.humanoid.Sit=false
 waitFor(function()return fallen.state=="Ragdoll" and fallen.humanoid.SeatPart==nil end,
  "seat loss produces ragdoll",3)
 check("fall retains crew ownership",fallen.boat==boat and boat.members[1]==members[1])
 if records[2] then
  check("duo partner remains aboard",model.Seat2.Occupant==records[2].humanoid
   and physics:canPaddle(members[2],boat))
 end
 placeInWater(fallen,1)
 waitFor(function()return fallen.state=="Swimming" and physics:inWater(fallen)
  and fallen.humanoid:GetState()==Enum.HumanoidStateType.Swimming end,
  "natural ragdoll-to-swimming transition",config.MaxRagdollDuration+4)
 check("fall preserves character",members[1].Character==fallen.character and fallen.humanoid.Health>0)
 board(1)

 resetPosition()
 -- Rotate the actual Hull; the regular physics update must detect the capsize angle.
 local turn=hull.CFrame*CFrame.Angles(0,0,math.pi)*hull.CFrame:Inverse()
 resetPosition(turn*model:GetPivot())
 waitFor(function()return boat.capsized==true end,"physical tilt detected as capsize",3)
 check("capsize attribute replicated",model:GetAttribute("Capsized")==true)
 for slot,record in records do
  check("capsize ejects crew "..slot,record.state=="Ragdoll" and record.ragdoll.active)
  placeInWater(record,slot)
 end
 waitFor(function()
  for _,record in records do
   if record.state~="Swimming" or not physics:inWater(record)
    or record.humanoid:GetState()~=Enum.HumanoidStateType.Swimming then return false end
  end
  return physics:occupied(boat)==0
 end,"capsized crew swim without seats",config.MaxRagdollDuration+4)
 nearSeat(records[1],1)
 check("capsized reboard denied",not physics:interact(members[1],boat,1))
 check("manual flip accepted",physics:interact(members[1],boat))
 check("manual flip restores upright hull",not boat.capsized and model:GetAttribute("Capsized")==false
  and hull.CFrame.UpVector.Y>.99)
 for slot in records do board(slot) end
 check("all crew reboard",physics:occupied(boat)==#members)
 check("cosmetic retained after fall and capsize",boat.model==model and model:GetAttribute("CosmeticKayak")==skinId
  and model:FindFirstChild("ShopVisual")~=nil)
 check("physical hull and checkpoint retained",boat.hull==hull and hull.Size==size and boat.race.index==checkpoints)
 for slot,record in records do
  check("crew identity and health retained "..slot,members[slot].Character==record.character
   and record.humanoid.Health>0 and record.boat==boat)
 end
 resetPosition(boat.start)
 report.ok=true
 return report
end
