local config=require(game.ReplicatedStorage.PaddlePanic.ItemConfig)
local Effects={}

function Effects.racing(boat,now)
 return boat.model.Parent and not boat.race.finished and not boat.race.dnf and now>=boat.startsAt
end

function Effects.hit(boat,now)
 if now<(boat.itemProtectedUntil or 0) then return false end
 boat.itemProtectedUntil=now+config.HitProtection
 if boat.physics:blockEffect(boat,now) then return false end
 boat.model:SetAttribute("ItemHitAt",now)
 return true
end

local horizontal=Vector3.new(1,0,1)
function Effects.push(boat,direction,push,spin)
 local hull=boat.hull
 local speed=hull.AssemblyLinearVelocity
 local flat=speed*horizontal+direction*horizontal*push
 if flat.Magnitude>config.MaxAddedSpeed then flat=flat.Unit*config.MaxAddedSpeed end
 hull:ApplyImpulse((flat-speed*horizontal)*hull.AssemblyMass)
 if spin then
  local angular=hull.AssemblyAngularVelocity
  hull.AssemblyAngularVelocity=angular+Vector3.yAxis*(math.clamp(angular.Y+spin,-config.MaxSpin,config.MaxSpin)-angular.Y)
 end
end

function Effects.direction(delta,fallback)
 local flat=delta*horizontal
 if flat.Magnitude>.01 then return flat.Unit end
 local heading=fallback*horizontal
 return heading.Magnitude>.01 and heading.Unit or Vector3.zAxis
end

local function target(boat,others,radius,now)
 local nearest,best=nil,radius
 for other in others do
  if other~=boat and Effects.racing(other,now) then
   local distance=(other.hull.Position-boat.hull.Position).Magnitude
   if distance<best then nearest,best=other,distance end
  end
 end
 return nearest
end

local handlers={}
function handlers.Rocket(boat,now,item) boat.boostUntil=now+item.Duration end
function handlers.SuperPaddle(boat,now,item) boat.superUntil=now+item.Duration end
function handlers.Magnet(boat,now,item) boat.magnetUntil=now+item.Duration end
function handlers.AutoPaddle(boat,now,item)
 boat.autoPaddleUntil=now+item.Duration
 boat.nextAutoStroke=now
 boat.autoRight=false
end
function handlers.WaterShield(boat,now,item)
 boat.shieldCharges=item.EffectParameters.Charges
 boat.shieldExpires=math.huge
 boat.model:SetAttribute("ShieldCharges",boat.shieldCharges)
end
function handlers.LifeRing(boat,now,item)
 boat.tubeCharges=item.EffectParameters.Charges
 boat.model:SetAttribute("TubeCharges",boat.tubeCharges)
end
function handlers.Spring(boat,now,item)
 local lift=math.clamp(config.MaxUpSpeed-boat.hull.AssemblyLinearVelocity.Y,0,item.EffectParameters.Lift)
 boat.hull:ApplyImpulse(Vector3.yAxis*lift*boat.hull.AssemblyMass)
end
function handlers.Shockwave(boat,now,item,others)
 for other in others do
  local delta=other.hull.Position-boat.hull.Position
  if other~=boat and Effects.racing(other,now) and delta.Magnitude<=item.EffectParameters.Radius and Effects.hit(other,now) then
   Effects.push(other,Effects.direction(delta,boat.hull.CFrame.LookVector),item.EffectParameters.Push)
  end
 end
end
function handlers.WaterBomb(boat,now,item,others)
 local other=target(boat,others,item.EffectParameters.Radius,now)
 if other and Effects.hit(other,now) then
  Effects.push(other,Effects.direction(other.hull.Position-boat.hull.Position,boat.hull.CFrame.LookVector),item.EffectParameters.Push,item.EffectParameters.Spin)
 end
end
function handlers.Anchor(boat,now,item,others)
 local other=target(boat,others,item.EffectParameters.Radius,now)
 if other and Effects.hit(other,now) then
  other.slowUntil=now+item.Duration
  local velocity=other.hull.AssemblyLinearVelocity
  other.hull.AssemblyLinearVelocity=velocity+velocity*horizontal*(item.EffectParameters.SpeedMultiplier-1)
 end
end
function handlers.Octopus(boat,now,item,others)
 local other=target(boat,others,item.EffectParameters.Radius,now)
 if other and Effects.hit(other,now) then other.model:SetAttribute("InkUntil",now+item.Duration) end
end
Effects.handlers=handlers

function Effects.autoStroke(boat,now)
 if now>=(boat.autoPaddleUntil or 0) or now<boat.nextAutoStroke or now<(boat.penaltyUntil or 0) then return end
 boat.nextAutoStroke=now+config.ById.AutoPaddle.EffectParameters.Interval
 local together=boat.physics:occupied(boat)==2
 for slot,player in boat.members do
  local seat=boat.model["Seat"..slot]
  if player:GetAttribute("Spectating") or not boat.physics:canPaddle(player,boat) or not seat.Occupant or seat.Occupant.Parent~=player.Character then continue end
  local side=if together then (if slot==1 then "Left" else "Right") else (if boat.autoRight then "Right" else "Left")
  boat.physics:paddled(player)
  boat:stroke(player,side,os.clock())
 end
 boat.autoRight=not boat.autoRight
end
return Effects
