local config = require(game.ReplicatedStorage.PaddlePanic.PhysicsConfig)
local kayakConfig = require(game.ReplicatedStorage.PaddlePanic.KayakConfig)
local Ragdoll = require(script.Parent.PaddleRagdoll)
local Route=require(script.Parent.PaddleRoute)
local ItemEffects=require(script.Parent.RaceItemEffects)
local Coop = require(script.Parent.PaddleCoop)
local coopConfig = require(game.ReplicatedStorage.PaddlePanic.CoopConfig)
local Physics = {}
Physics.__index = Physics
local function now() return workspace:GetServerTimeNow() end
local function finite(v)
 return typeof(v)=="Vector3" and v.X==v.X and v.Y==v.Y and v.Z==v.Z and v.Magnitude<math.huge
end
local function owner(part,player)
 if part and part.Parent and part:CanSetNetworkOwnership() then part:SetNetworkOwner(player) end
end

function Physics.new(course)
 return setmetatable({course=course,players={},boats={}},Physics)
end
function Physics:setMap(map)
 self.map=map
 self.route=map and map:FindFirstChild("RouteNodes") and Route.new(map.RouteNodes) or nil
 self.currents=map and map.Currents:GetChildren() or {}
 local levels=map and map:FindFirstChild("WaterLevels")
 self.waterLevels=levels and levels:GetChildren() or {}
 -- Only designated props can be phased. Boundaries, terrain and route dividers stay solid.
 self.passable={}
 local moving=map and map:FindFirstChild("MovingObstacles")
 for _,part in moving and moving:GetDescendants() or {} do
  if part:IsA("BasePart") then self.passable[part]=true end
 end
 local scenery=map and map:FindFirstChild("Scenery")
 for _,part in scenery and scenery:GetDescendants() or {} do
  if part:IsA("BasePart") and (part:GetAttribute("RaceItemPassable")==true or part.Name=="RiverBoulder" or part.Name=="Reef") then self.passable[part]=true end
 end
end
function Physics:waterHeight(position)
 for _,zone in self.waterLevels or {} do
  local p=zone.CFrame:PointToObjectSpace(position)
  if math.abs(p.X)<=zone.Size.X/2 and math.abs(p.Z)<=zone.Size.Z/2 then
   return zone:GetAttribute("SurfaceHeight") or kayakConfig.WaterHeight
  end
 end
 return kayakConfig.WaterHeight
end
function Physics:state(record,value)
 if record.state==value then return end
 record.state=value
 record.player:SetAttribute("PaddleState",value)
 record.humanoid.EvaluateStateMachine=value~="Ragdoll"
 record.force.Enabled=value=="Swimming" or value=="Ragdoll"
 if value=="Ragdoll" then owner(record.root,nil)
 elseif value=="Swimming" or value=="OnLand" then owner(record.root,record.player) end
end
function Physics:register(player,character)
 self:unregister(player)
 local humanoid=character:FindFirstChildOfClass("Humanoid")
 local root=character:FindFirstChild("HumanoidRootPart")
 local attachment=Instance.new("Attachment")
 attachment.Name="CurrentAttachment"
 attachment.Parent=root
 local force=Instance.new("VectorForce")
 force.Name="CurrentForce"
 force.Attachment0=attachment
 force.RelativeTo=Enum.ActuatorRelativeTo.World
 force.ApplyAtCenterOfMass=true
 force.Enabled=false
 force.Parent=root
 local record={player=player,character=character,humanoid=humanoid,root=root,
  ragdoll=Ragdoll.new(character),attachment=attachment,force=force,
  walkSpeed=humanoid.WalkSpeed,protectedUntil=0}
 self.players[player]=record
 humanoid.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff
 self:state(record,"OnLand")
 return record
end
function Physics:unregister(player)
 local r=self.players[player]
 if not r then return end
 self:clear(player)
 r.ragdoll:destroy()
 r.force:Destroy()
 r.attachment:Destroy()
 self.players[player]=nil
end
function Physics:clear(player)
 local r=self.players[player]
 if not r then return end
 if r.boat then
  for slot,reserved in r.boat.reservations do if reserved==player then r.boat.reservations[slot]=nil end end
 end
 self:detach(r)
 r.ragdoll:setEnabled(false)
 r.humanoid.WalkSpeed=r.walkSpeed
 r.humanoid.PlatformStand=false
 if r.boat then
  Coop.reset(r.boat)
  r.boat.balanceLast[player]=nil
 end
 r.boardSeat=nil
 r.boardAt=nil
 r.boardRetryAt=nil
 r.seatedAt=nil
 r.boat=nil
 r.driftAt=nil
 r.recoverAt=nil
 self:state(r,"OnLand")
end
function Physics:detach(r)
 local seat=r.humanoid.SeatPart
 r.humanoid.Sit=false
 if seat then
  local weld=seat:FindFirstChild("SeatWeld")
  if weld and weld:IsA("Weld") then weld:Destroy() end
 end
end
function Physics:assign(player,boat)
 local r=self.players[player]
 if not r then return end
 r.boat=boat
 r.protectedUntil=now()+config.BoardingProtection
 local slot=boat.members[1]==player and 1 or 2
 boat.model["Seat"..slot]:SetAttribute("CrewUserId",player.UserId)
 self:state(r,"Seated")
end
function Physics:occupied(boat)
 local count=0
 for i=1,2 do if boat.model["Seat"..i].Occupant then count+=1 end end
 return count
end
function Physics:canPaddle(player,boat)
 local r=self.players[player]
 return r and r.boat==boat and (r.state=="Seated" or r.state=="Paddling") and not boat.capsized
end
function Physics:paddled(player)
 local r=self.players[player]
 r.strokeAt=now()
 self:state(r,"Paddling")
end
function Physics:inWater(r)
 if r.humanoid:GetState()==Enum.HumanoidStateType.Swimming then return true end
 -- Ragdolls cannot enter Humanoid Swimming, so inspect their actual Terrain cell.
 local p=r.root.Position
 local region=Region3.new(p-Vector3.one*.1,p+Vector3.one*.1):ExpandToGrid(4)
 local materials,occupancy=workspace.Terrain:ReadVoxels(region,4)
 for x,plane in ipairs(materials) do
  for y,row in ipairs(plane) do
   for z,material in ipairs(row) do
    if material==Enum.Material.Water and occupancy[x][y][z]>0 then return true end
   end
  end
 end
 return false
end
function Physics:current(position)
 if self.map then
  for _,zone in self.currents do
   local p=zone.CFrame:PointToObjectSpace(position)
   if math.abs(p.X)<=zone.Size.X/2 and math.abs(p.Z)<=zone.Size.Z/2 then
    return zone:GetAttribute("Velocity")*config.CurrentStrength
   end
  end
  if self.route then return self.route:nearest(position).direction*(self.map:GetAttribute("CurrentSpeed") or 3)*config.CurrentStrength end
  return (self.map:GetAttribute("Current") or kayakConfig.Current)*config.CurrentStrength
 end
 if position.Z>config.RapidMinZ and position.Z<config.RapidMaxZ and math.abs(position.X)<config.RapidWidth then
  return Vector3.new(0,0,-config.RapidSpeed)*config.CurrentStrength
 end
 return kayakConfig.Current*config.CurrentStrength
end
function Physics:outOfBounds(position)
 local map=self.map
 if self.route and finite(position) and self.route:nearest(position).distance>(map:GetAttribute("ChannelWidth")/2+45) then return true end
 return not finite(position) or math.abs(position.X)>(map and map:GetAttribute("BoundsX") or config.BoundsX) or position.Y<config.BoundsMinY
  or position.Z<(map and map:GetAttribute("BoundsMinZ") or config.BoundsMinZ)
  or position.Z>(map and map:GetAttribute("BoundsMaxZ") or config.BoundsMaxZ)
end
function Physics:endGhost(boat,checkOverlap)
 local ghost=boat.ghostItem
 if not ghost then return end
 boat.ghostItem=nil
 if checkOverlap and #ghost.parts>0 and boat.hull.Parent then
  local params=OverlapParams.new()
  params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=ghost.parts
  if #workspace:GetPartsInPart(boat.hull,params)>0 then self:recoverBoat(boat) end
 end
 ghost.folder:Destroy()
end

function Physics:ghost(boat,expires)
 self:endGhost(boat,false)
 local folder=Instance.new("Folder")
 folder.Name="ItemGhostConstraints";folder.Parent=boat.model
 local bodies={}
 for _,part in boat.model:GetDescendants() do
  if part:IsA("BasePart") and part.CanCollide then table.insert(bodies,part) end
 end
 for _,player in boat.members or {} do
  for _,part in player.Character and player.Character:GetChildren() or {} do
   if part:IsA("BasePart") and part.CanCollide then table.insert(bodies,part) end
  end
 end
 local nearby={}
 local reach=config.MaxPhysicsSpeed*math.max(0,expires-now())+boat.hull.Size.Magnitude
 for part in self.passable do
  if part.Parent and (part.Position-boat.hull.Position).Magnitude<=reach+part.Size.Magnitude*.5 then
   table.insert(nearby,part)
   for _,body in bodies do
    local constraint=Instance.new("NoCollisionConstraint")
    constraint.Part0=body;constraint.Part1=part;constraint.Parent=folder
   end
  end
 end
 boat.ghostItem={folder=folder,parts=nearby,expires=expires}
end

local function useTube(boat)
 if not boat or (boat.tubeCharges or 0)<=0 or boat.race.finished or boat.race.dnf then return false end
 local recovery=boat.recoveryItem
 if recovery and recovery.EffectType=="PhoenixTube" then
  boat.driveItem={item=recovery,starts=now(),expires=now()+recovery.EffectParameters.Seconds}
 end
 boat.recoveryItem=nil
 boat.tubeCharges-=1
 boat.model:SetAttribute("TubeCharges",boat.tubeCharges)
 boat.model:SetAttribute("TubeBlockedAt",now())
 return true
end

function Physics:eject(player,velocity,spin,ignoreProtection)
 local r=self.players[player]
 if not r or r.humanoid.Health<=0 or r.state=="Recovering" or r.state=="Ragdoll" then return false end
 if not ignoreProtection and now()<r.protectedUntil then return false end
 if useTube(r.boat) then
  if not r.humanoid.SeatPart then self:board(r,r.boat,r.boat.members[1]==player and 1 or 2) end
  return false
 end
 self:detach(r)
 Coop.reset(r.boat)
 r.boat.balanceLast[player]=nil
 r.ragdoll:setEnabled(true)
 self:state(r,"Ragdoll")
 r.ragdollAt=now()
 r.waterAt=nil
 r.driftAt=r.driftAt or now()
 r.protectedUntil=now()+config.ImpactProtection
 r.root.CFrame+=Vector3.yAxis*2
 for part in r.ragdoll.parts do owner(part,nil) end
 r.root:ApplyImpulse(velocity*r.root.AssemblyMass)
 r.root.AssemblyAngularVelocity+=spin
 return true
end
-- Shared server-only entry point: velocity/spin are deltas; continuous effects pass dt-scaled values.
function Physics:blockEffect(boat,time)
 if time<(boat.shieldUntil or 0) then return true end
 if (boat.shieldCharges or 0)>0 and time<(boat.shieldExpires or 0) then
  boat.shieldCharges-=1
  boat.model:SetAttribute("ShieldCharges",boat.shieldCharges)
  boat.model:SetAttribute("ShieldBlockedAt",time)
  return true
 end
 return false
end
function Physics:apply(target,effect)
 if not finite(effect.velocity or Vector3.zero) or not finite(effect.spin or Vector3.zero) then return end
 if typeof(target)=="Instance" and target:IsA("Player") then
  local r=self.players[target]
  if not r or not r.boat or (r.state~="Swimming" and r.state~="Ragdoll") then return end
  if effect.eject then self:eject(target,effect.velocity or Vector3.zero,effect.spin or Vector3.zero)
  else
   r.root:ApplyImpulse((effect.velocity or Vector3.zero)*r.root.AssemblyMass)
   r.root.AssemblyAngularVelocity+=effect.spin or Vector3.zero
  end
  return
 end
 local boat=target
 if not self.boats[boat] or self:blockEffect(boat,now()) then return end
 local strength=ItemEffects.resistance(boat,now())
 boat.hull:ApplyImpulse((effect.velocity or Vector3.zero)*boat.hull.AssemblyMass*strength)
 boat.hull.AssemblyAngularVelocity+=(effect.spin or Vector3.zero)*strength
 local hardImpact=strength>=1 or (effect.velocity or Vector3.zero).Magnitude*strength>=config.WeakImpact
 if effect.capsize and hardImpact then
  self:capsize(boat)
 elseif effect.eject and hardImpact then
  if self:occupied(boat)>0 and useTube(boat) then return end
  for _,player in boat.members do
   local r=self.players[player]
   if r and r.humanoid.SeatPart and r.humanoid.SeatPart:IsDescendantOf(boat.model) then
    self:eject(player,(effect.velocity or Vector3.zero)+Vector3.yAxis*config.LaunchUp,effect.spin or Vector3.zero)
    if effect.single then break end
   end
  end
 end
end
function Physics:capsize(boat)
 if boat.capsized then return end
 if useTube(boat) then self:right(boat);return end
 boat.capsized=true
 boat.capsizes+=1
 boat.capsizedAt=now()
 boat.model:SetAttribute("Capsized",true)
 Coop.reset(boat)
 table.clear(boat.balanceLast)
 for _,player in boat.members do
  local r=self.players[player]
  if r and r.humanoid.SeatPart and r.humanoid.SeatPart:IsDescendantOf(boat.model) then
   self:eject(player,boat.hull.CFrame.RightVector*config.Knockback+Vector3.yAxis*config.LaunchUp,Vector3.new(config.Spin,0,config.Spin),true)
  end
 end
end
function Physics:right(boat)
 local p=boat.hull.Position
 local heading=boat.hull.CFrame.LookVector*Vector3.new(1,0,1)
 if heading.Magnitude<.1 then heading=-Vector3.zAxis end
 local surface=Vector3.new(p.X,self:waterHeight(p),p.Z)
 boat.model:PivotTo(CFrame.lookAt(surface,surface+heading))
 boat.hull.AssemblyAngularVelocity=Vector3.zero
 boat.hull.AssemblyLinearVelocity=Vector3.zero
 boat.capsized=false
 boat.capsizedAt=nil
 boat.model:SetAttribute("Capsized",false)
 boat.collisionUntil=now()+config.BoardingProtection
end
function Physics:interact(player,boat,slot)
 local r=self.players[player]
 if not r or r.boat~=boat or r.humanoid.Health<=0 or not self:activeBoat(boat) then return false end
 if r.state~="Swimming" and r.state~="OnLand" then return false end
 local target=slot and boat.model["Seat"..slot] or boat.hull
 if (r.root.Position-target.Position).Magnitude>config.BoardingDistance then return false end
 if not slot then
  if not boat.capsized then return false end
  self:right(boat)
  return true
 end
 return self:board(r,boat,slot)
end
function Physics:board(r,boat,slot)
 local player=r.player
 local target=boat.model["Seat"..slot]
 if boat.capsized or target.Occupant or boat.reservations[slot] or (boat.returningCrew and boat.returningCrew[slot] and boat.returningCrew[slot]~=player.UserId) then return false end
 local previousSlot=boat.members[1]==player and 1 or 2
 if previousSlot~=slot then
  boat.members[previousSlot],boat.members[slot]=boat.members[slot],player
  for i=1,2 do
   boat.model["Seat"..i]:SetAttribute("CrewUserId",boat.members[i] and boat.members[i].UserId or nil)
  end
 end
 boat.reservations[slot]=player
 self:state(r,"Boarding")
 r.boardAt=now()
 r.boardRetryAt=nil
 r.seatedAt=nil
 r.boardSeat=target
 r.force.Force=Vector3.zero
 r.ragdoll:setEnabled(false)
 r.humanoid.PlatformStand=false
 r.root.AssemblyLinearVelocity=boat.hull.AssemblyLinearVelocity
 r.root.AssemblyAngularVelocity=Vector3.zero
 r.character:PivotTo(target.CFrame+Vector3.yAxis*2)
 target:Sit(r.humanoid)
 owner(boat.hull,nil)
 return true
end
function Physics:activeBoat(boat)
 return self.boats[boat] and game.ReplicatedStorage.PaddlePanic:GetAttribute("Phase")=="Playing"
  and now()>=boat.startsAt and not boat.race.finished and not boat.race.dnf
end
function Physics:rescueTarget(player,boat)
 if not self:activeBoat(boat) or not self:canPaddle(player,boat) then return end
 local rescuer=self.players[player]
 if not rescuer.humanoid.SeatPart or not rescuer.humanoid.SeatPart:IsDescendantOf(boat.model) then return end
 for slot,member in boat.members do
  local r=self.players[member]
  local seat=boat.model["Seat"..slot]
  if member~=player and r and r.boat==boat and r.root.Parent and r.humanoid.Health>0
   and (r.state=="Swimming" or r.state=="Ragdoll")
   and not seat.Occupant and not boat.reservations[slot]
   and (r.root.Position-rescuer.root.Position).Magnitude<=coopConfig.RescueDistance then
   return r,slot
  end
 end
end
function Physics:rescue(player,boat)
 local r,slot=self:rescueTarget(player,boat)
 if not r then return false end
 local boarded=self:board(r,boat,slot)
 if boarded then require(script.Parent.PaddleRewards).rescue(boat,player) end
 return boarded
end
function Physics:balance(player,boat)
 if not self:activeBoat(boat) or not self:canPaddle(player,boat) then return false end
 local time=now()
 if time-(boat.balanceLast[player] or -math.huge)<coopConfig.BalanceInterval then return false end
 boat.balanceLast[player]=time
 local hull=boat.hull
 local angular=hull.AssemblyAngularVelocity
 local tilt=hull.CFrame.UpVector:Cross(Vector3.yAxis)
 hull.AssemblyAngularVelocity=Vector3.yAxis*angular.Y
  +(angular-Vector3.yAxis*angular.Y)*coopConfig.BalanceDamping+tilt*coopConfig.BalanceStrength
 return true
end
function Physics:collision(boat,other)
 if not other:IsA("BasePart") or not other.CanCollide or other:IsDescendantOf(boat.model) then return end
 if other:FindFirstAncestorOfClass("Model") and other:FindFirstAncestorOfClass("Model"):FindFirstChildOfClass("Humanoid") then return end
 if boat.ghostItem and self.passable[other] then return end
 if now()<boat.startsAt or boat.race.finished or now()<(boat.collisionUntil or 0) or now()<(boat.shieldUntil or 0) then return end
 local delta=other.Position-boat.hull.Position
 if delta.Magnitude<.01 then return end
 local normal=delta.Unit
 local relative=(boat.previousVelocity or boat.hull.AssemblyLinearVelocity)-other.AssemblyLinearVelocity
 local strength=math.max(0,relative:Dot(normal))*math.clamp(tonumber(other:GetAttribute("ImpactMultiplier")) or 1,0,4)
 if strength<config.WeakImpact then return end
 boat.collisionUntil=now()+config.CollisionCooldown
 boat.model:SetAttribute("LastImpact",strength)
 boat.model:SetAttribute("LastImpactAt",now())
 local bounce=boat.bounceItem
 if bounce and now()<bounce.expires then
  ItemEffects.push(boat,ItemEffects.direction(-normal,boat.hull.CFrame.LookVector),bounce.item.EffectParameters.Push)
  return
 end
 boat.hull.AssemblyLinearVelocity*=1-(1-config.WeakSlowdown)*ItemEffects.resistance(boat,now())
 local spin=Vector3.new(normal.Z,normal.X,-normal.X)*config.ImpactSpin
 if strength<config.MediumImpact then
  self:apply(boat,{spin=spin})
 else
  local strong=strength>=config.StrongImpact
  self:apply(boat,{velocity=-normal*config.Knockback,spin=spin*config.Spin,
   eject=strong or math.random()<config.MediumEjectChance,single=not strong,
   capsize=strong and other:GetAttribute("CapsizeOnImpact")==true})
 end
end
function Physics:attachBoat(boat)
 self.boats[boat]=true
 boat.physics=self
 boat.reservations={}
 boat.balanceLast={}
 boat.hull.RescuePrompt.MaxActivationDistance=coopConfig.RescueDistance
 boat.hull.RescuePrompt.HoldDuration=coopConfig.RescueHoldDuration
 boat.hull.SyncSound.SoundId=coopConfig.SyncSound
 boat.connections={}
 boat.collisionUntil=now()+config.BoardingProtection
 for i=1,2 do
  local seat=boat.model["Seat"..i]
  if boat.members and boat.members[i] then seat:SetAttribute("CrewUserId",boat.members[i].UserId) end
  -- Disabled blocks automatic touch seating; explicit server Seat:Sit remains available.
  seat.Disabled=true
  local prompt=seat:FindFirstChild("BoardPrompt")
  table.insert(boat.connections,prompt.Triggered:Connect(function(player) self:interact(player,boat,i) end))
 end
 table.insert(boat.connections,boat.hull.RescuePrompt.Triggered:Connect(function(player) self:rescue(player,boat) end))
 table.insert(boat.connections,boat.hull.FlipPrompt.Triggered:Connect(function(player) self:interact(player,boat) end))
 table.insert(boat.connections,boat.hull.Touched:Connect(function(other) self:collision(boat,other) end))
end
function Physics:removeBoat(boat)
 self:endGhost(boat,false)
 Coop.reset(boat)
 boat.capsized=false
 boat.capsizedAt=nil
 table.clear(boat.balanceLast)
 table.clear(boat.reservations)
 boat.model:SetAttribute("Capsized",false)
 boat.model:SetAttribute("SyncAt",nil)
 boat.model:SetAttribute("RescueAvailable",false)
 local sound=boat.hull:FindFirstChild("SyncSound")
 local splash=boat.hull:FindFirstChild("SyncSplash")
 if sound then sound:Stop() end
 if splash then splash:Clear() end
 for _,v in boat.model:GetDescendants() do if v:IsA("ProximityPrompt") then v.Enabled=false end end
 for _,connection in boat.connections or {} do connection:Disconnect() end
 self.boats[boat]=nil
end
function Physics:recoverBoat(boat)
 boat.hull.Anchored=false
 boat.model:PivotTo(boat.race.respawn)
 boat.race:resetSample(now())
 self:right(boat)
 for _,player in boat.members do
  local r=self.players[player]
  if r then self:recover(r,true) end
 end
end
function Physics:safePosition(r,boat)
 local params=OverlapParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={r.character,boat.model}
 params.RespectCanCollide=true
 local side=boat.members[1]==r.player and 1 or -1
 for _,offset in {Vector3.new(side,0,0),Vector3.new(-side,0,0),Vector3.zAxis,-Vector3.zAxis} do
  local p=boat.hull.Position+boat.hull.CFrame:VectorToWorldSpace(offset)*config.RecoveryOffset
  p=Vector3.new(p.X,self:waterHeight(p)+config.SwimHeight,p.Z)
  if self.route and self.route:nearest(p).distance>self.map:GetAttribute("ChannelWidth")/2-8 then continue end
  if #workspace:GetPartBoundsInBox(CFrame.new(p),config.RecoveryClearance,params)==0 then return p end
 end
 -- Above the hull is the fallback when rocks block every side.
 return boat.hull.Position+Vector3.yAxis*(config.RecoveryOffset+config.RecoveryClearance.Y)
end
function Physics:recover(r,immediate)
 if r.state~="Recovering" then
  for slot,reserved in r.boat.reservations do if reserved==r.player then r.boat.reservations[slot]=nil end end
  self:detach(r)
  r.ragdoll:setEnabled(false)
  self:state(r,"Recovering")
  r.recoverAt=now()+(immediate and 0 or config.RecoveryDelay)
 end
 if r.humanoid.Health<=0 then return end
 if not immediate and r.recoverAt and now()<r.recoverAt then return end
 local boat=r.boat
 if not boat or not boat.hull.Parent then return end
 local p=self:safePosition(r,boat)
 r.character:PivotTo(CFrame.new(p))
 r.root.AssemblyLinearVelocity=Vector3.zero
 r.root.AssemblyAngularVelocity=Vector3.zero
 r.humanoid.PlatformStand=false
 r.protectedUntil=now()+config.BoardingProtection
 r.driftAt=now()
 r.recoverAt=nil
 self:state(r,"Swimming")
end
function Physics:update(dt)
 local time=now()
 for boat in self.boats do
  if not boat.model.Parent or not boat.hull.Parent then
   -- Restore the existing boat record to retain checkpoint, item and crew data.
   local replacement=game.ServerStorage.PaddlePanicKayak:Clone()
   replacement.Name=boat.model.Name
   for key,value in boat.model:GetAttributes() do replacement:SetAttribute(key,value) end
   self:removeBoat(boat)
   boat.model=replacement
   boat.hull=replacement.Hull
   boat.race.hull=boat.hull
   replacement:PivotTo(boat.race.respawn)
   replacement.Parent=self.course.Kayaks
   boat.hull.Anchored=false
   owner(boat.hull,nil)
   self:attachBoat(boat)
   self:recoverBoat(boat)
  elseif self:outOfBounds(boat.hull.Position) or boat.hull.Position.Y<self:waterHeight(boat.hull.Position)-(kayakConfig.WaterHeight-config.BoatMinHeight) or boat.hull.Anchored or not finite(boat.hull.AssemblyLinearVelocity)
   or boat.hull.AssemblyLinearVelocity.Magnitude>config.MaxPhysicsSpeed
   or (boat.capsizedAt and time-boat.capsizedAt>config.LostBoatTimeout) then
   self:recoverBoat(boat)
  end
  if boat.ghostItem and time>=boat.ghostItem.expires then self:endGhost(boat,true) end
  local capsizeAngle=config.CapsizeAngle
  local ballast=boat.resistanceItem
  if ballast and time<ballast.expires and ballast.item.EffectType=="Ballast" then
   capsizeAngle+=(90-capsizeAngle)*ballast.item.EffectParameters.Resistance
  end
  if not boat.capsized and boat.hull.CFrame.UpVector.Y<math.cos(math.rad(capsizeAngle)) then self:capsize(boat) end
  local rescuable=false
  for _,member in boat.members do if self:rescueTarget(member,boat) then rescuable=true; break end end
  boat.model:SetAttribute("RescueAvailable",rescuable)
  boat.hull.RescuePrompt.Enabled=rescuable
  boat.model:SetAttribute("ControlMode",self:occupied(boat)==2 and "Duo" or "Solo")
  boat.hull.FlipPrompt.Enabled=boat.capsized==true
  for i=1,2 do boat.model["Seat"..i].BoardPrompt.Enabled=not boat.capsized and boat.model["Seat"..i].Occupant==nil and not (boat.returningCrew and boat.returningCrew[i]) end
  boat.previousVelocity=boat.hull.AssemblyLinearVelocity
 end
 for _,r in self.players do
  local boat=r.boat
  if not boat or not r.root.Parent then continue end
  if r.humanoid.Health<=0 then self:state(r,"Recovering"); continue end
  local seat=r.humanoid.SeatPart
  local seated=seat and seat:FindFirstChild("SeatWeld") and seat:IsDescendantOf(boat.model) and r.state~="Ragdoll" and r.state~="Recovering"
  if r.state=="Boarding" then
   if seated then
    r.seatedAt=r.seatedAt or time
    if time-r.seatedAt>=config.BoardingConfirmTime then
     boat.reservations[boat.members[1]==r.player and 1 or 2]=nil
     r.protectedUntil=time+config.BoardingProtection
     boat.collisionUntil=r.protectedUntil
     r.driftAt=nil
     r.humanoid.WalkSpeed=r.walkSpeed
     self:state(r,"Seated")
    end
   elseif time-r.boardAt>config.BoardingTimeout then
    boat.reservations[boat.members[1]==r.player and 1 or 2]=nil
    self:state(r,self:inWater(r) and "Swimming" or "OnLand")
   elseif time-(r.boardRetryAt or r.boardAt)>=config.BoardingRetryInterval and not r.boardSeat.Occupant then
    r.seatedAt=nil
    r.boardRetryAt=time
    r.boardSeat:Sit(r.humanoid)
   end
  elseif seated then
   r.driftAt=nil
   if r.state~="Paddling" or time-(r.strokeAt or 0)>config.PaddleStateDuration then self:state(r,"Seated") end
  elseif r.state=="Seated" or r.state=="Paddling" then
   self:eject(r.player,Vector3.zero,Vector3.zero,true)
  end
  if self:outOfBounds(r.root.Position) or not finite(r.root.AssemblyLinearVelocity)
   or r.root.AssemblyLinearVelocity.Magnitude>config.MaxPhysicsSpeed
   or (r.root.Position-boat.hull.Position).Magnitude>config.RecoveryDistance
   or (r.driftAt and time-r.driftAt>config.DriftTimeout) then self:recover(r) end
  if r.state=="Recovering" then self:recover(r); continue end
  local water=self:inWater(r)
  if r.state=="Ragdoll" then
   if water then r.waterAt=r.waterAt or time else r.waterAt=nil end
   if (time-r.ragdollAt>=config.RagdollDuration and r.waterAt and time-r.waterAt>=config.WaterRecoveryDelay)
    or time-r.ragdollAt>=config.MaxRagdollDuration then
    r.ragdoll:setEnabled(false)
    self:state(r,water and "Swimming" or "OnLand")
   end
  elseif not seated and r.state~="Boarding" then
   self:state(r,water and "Swimming" or "OnLand")
  end
  if r.state=="Swimming" or (r.state=="Ragdoll" and water) then
   r.driftAt=r.driftAt or time
   -- Only environmental current is custom; Humanoid owns swimming and buoyancy.
   r.force.Force=r.root.AssemblyMass*self:current(r.root.Position)*config.CurrentAcceleration
   if r.state=="Swimming" then r.humanoid.WalkSpeed=config.SwimSpeed end
  else
   r.force.Force=Vector3.zero
   if r.state=="OnLand" then r.humanoid.WalkSpeed=r.walkSpeed; r.driftAt=nil end
  end
 end
end
return Physics
