local config=require(game.ReplicatedStorage.PaddlePanic.ItemConfig)
local Effects={}
local flatMask=Vector3.new(1,0,1)
local handlers={}
Effects.handlers=handlers

function Effects.racing(boat,now)
 return boat.model.Parent and not boat.race.finished and not boat.race.dnf and now>=boat.startsAt
end

function Effects.direction(delta,fallback)
 local flat=delta*flatMask
 if flat.Magnitude>.01 then return flat.Unit end
 local heading=fallback*flatMask
 return heading.Magnitude>.01 and heading.Unit or Vector3.zAxis
end

function Effects.push(boat,direction,push,spin)
 local hull=boat.hull
 local speed=hull.AssemblyLinearVelocity*flatMask
 local target=speed+direction*flatMask*push
 if target.Magnitude>config.MaxAddedSpeed then target=target.Unit*config.MaxAddedSpeed end
 hull:ApplyImpulse((target-speed)*hull.AssemblyMass)
 if spin then
  local angular=hull.AssemblyAngularVelocity
  hull.AssemblyAngularVelocity=angular+Vector3.yAxis*(math.clamp(angular.Y+spin,-config.MaxSpin,config.MaxSpin)-angular.Y)
 end
end

local function lift(boat,amount)
 local delta=math.clamp(config.MaxUpSpeed-boat.hull.AssemblyLinearVelocity.Y,0,amount)
 boat.hull:ApplyImpulse(Vector3.yAxis*delta*boat.hull.AssemblyMass)
end

function Effects.hit(boat,now,source)
 if now<(boat.itemProtectedUntil or 0) then return false end
 boat.itemProtectedUntil=now+config.HitProtection
 if boat.physics:blockEffect(boat,now) then return false end
 boat.model:SetAttribute("ItemHitBy",source and source.model.Name)
 boat.model:SetAttribute("ItemHitAt",now)
 return true
end

function Effects.resistance(boat,now)
 local defense=boat.resistanceItem
 if defense and now<defense.expires then return 1-defense.item.EffectParameters.Resistance end
 return 1
end

local function drive(boat,now,item)
 boat.driveItem={item=item,starts=now,expires=now+item.Duration}
end
handlers.TurboPaddle=drive
handlers.EnergyDrink=drive
handlers.TwinEngine=drive
handlers.HyperMotor=drive
handlers.SuperPaddle=drive
function handlers.Rocket(boat,now,item)
 Effects.push(boat,Effects.direction(boat.hull.CFrame.LookVector,-Vector3.zAxis),item.EffectParameters.Push or item.EffectPower)
end
function handlers.Magnet(boat,now,item) boat.magnetUntil=now+item.Duration end
function handlers.AutoPaddle(boat,now,item)
 boat.autoPaddleUntil=now+item.Duration;boat.nextAutoStroke=now;boat.autoRight=false
end
function handlers.WaterShield(boat,now,item)
 boat.shieldCharges=item.EffectParameters.Charges or 1;boat.shieldExpires=math.huge
 boat.model:SetAttribute("ShieldCharges",boat.shieldCharges)
end
local function tube(boat,now,item)
 boat.tubeCharges=item.EffectParameters.Charges or 1
 boat.recoveryItem=item
 boat.model:SetAttribute("TubeCharges",boat.tubeCharges)
end
handlers.LifeRing=tube
handlers.PhoenixTube=tube
local function resistance(boat,now,item) boat.resistanceItem={item=item,expires=now+item.Duration} end
handlers.Ballast=resistance
handlers.BubbleShield=resistance
function handlers.AutoBalance(boat,now,item) boat.balanceItem={item=item,expires=now+item.Duration} end
function handlers.RubberKayak(boat,now,item) boat.bounceItem={item=item,expires=now+item.Duration} end
function handlers.GhostKayak(boat,now,item) boat.physics:ghost(boat,now+item.Duration) end
function handlers.Spring(boat,now,item) lift(boat,item.EffectParameters.Lift or item.EffectPower) end
function handlers.Propeller(boat,now,item)
 boat.hoverItem={item=item,expires=now+item.Duration}
end
-- Tow impulses do not target a point beyond the next unpassed gate.
local function travelLimit(boat,origin,direction,distance)
 local race=boat.race
 local gate=race.route and race.route[race.index+1]
 if not gate then return distance end
 local a=gate.CFrame:PointToObjectSpace(origin)
 local b=gate.CFrame:PointToObjectSpace(origin+direction*distance)
 if a.Z<=0 or b.Z>0 then return distance end
 local fraction=a.Z/(a.Z-b.Z)
 local point=a:Lerp(b,fraction)
 if math.abs(point.X)>gate.Size.X/2 or math.abs(point.Y)>gate.Size.Y/2 then return distance end
 return math.max(0,distance*fraction-boat.hull.Size.Z*.55)
end

local function mapRay(boat,origin,delta)
 if delta.Magnitude<.001 or not boat.physics.map then return nil end
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances={boat.physics.map,workspace.Terrain}
 params.RespectCanCollide=true;params.IgnoreWater=true
 return workspace:Raycast(origin,delta,params)
end
Effects.blocked=mapRay
function handlers.Grapple(boat,now,item)
 local forward=Effects.direction(boat.hull.CFrame.LookVector,-Vector3.zAxis)
 local origin=boat.hull.Position
 local result=mapRay(boat,origin,forward*item.Range)
 if not result then return false end
 local distance=travelLimit(boat,origin,forward,math.max(0,result.Distance-boat.hull.Size.Z*.6))
 if distance<1 or boat.physics:outOfBounds(origin+forward*distance) then return false end
 boat.towItem={item=item,expires=now+item.Duration,start=origin,direction=forward,distance=distance}
end
function handlers.WaveRide(boat,now,item)
 local forward=Effects.direction(boat.hull.CFrame.LookVector,-Vector3.zAxis)
 boat.towItem={item=item,expires=now+item.Duration,start=boat.hull.Position,direction=forward,distance=travelLimit(boat,boat.hull.Position,forward,item.EffectParameters.MaxDistance or item.Range)}
end

-- Choose targets inside the configured horizontal cone and clear line of sight on the active course.
function Effects.targets(owner,others,now,radius,angle,origin,heading)
 local position=origin or owner.hull.Position
 local forward=heading or Effects.direction(owner.hull.CFrame.LookVector,-Vector3.zAxis)
 local dotLimit=math.cos(math.rad(angle or 180))
 local candidates={}
 for other in others do
  if other==owner or not Effects.racing(other,now) or other.roundId~=owner.roundId then continue end
  local delta=other.hull.Position-position
  local distance=delta.Magnitude
  if distance>radius or Effects.direction(delta,forward):Dot(forward)<dotLimit then continue end
  if distance>.01 and mapRay(owner,position,delta) then continue end
  table.insert(candidates,{boat=other,distance=distance})
 end
 table.sort(candidates,function(a,b) return a.distance<b.distance end)
 return candidates
end

-- Apply one bounded contact. Subsequent pulses of the same burst share the initial shield check.
function Effects.impact(owner,other,now,item)
 local id=item.EffectType
 local p=item.EffectParameters
 local scale=Effects.resistance(other,now)
 local direction=Effects.direction(other.hull.Position-owner.hull.Position,owner.hull.CFrame.LookVector)
 if id=="Octopus" or id=="BubbleGun" then
  other.model:SetAttribute(id=="Octopus" and "InkUntil" or "BubbleVisionUntil",now+item.Duration)
 elseif id=="Anchor" or id=="PlungerGun" then
  other.slowItem={item=item,expires=now+item.Duration*scale}
  local velocity=other.hull.AssemblyLinearVelocity
  other.hull.AssemblyLinearVelocity=velocity+velocity*flatMask*((p.SpeedMultiplier or .75)-1)*scale
 elseif id=="RubberBandGun" then
  other.steerItem={item=item,expires=now+item.Duration}
 elseif id=="BoatMagnet" or id=="Tentacle" then
  Effects.push(other,-direction,(p.Pull or item.EffectPower)*scale,p.Spin and p.Spin*scale)
 elseif id=="UFO" then
  lift(other,(p.Lift or item.EffectPower)*scale)
  other.hoverItem={item=item,expires=now+item.Duration*scale}
 elseif id=="SpongeBlaster" then
  Effects.push(other,direction,(p.Push or 0)*scale,(p.Spin or .45)*scale)
 else
  if p.Lift then lift(other,p.Lift*scale) end
  Effects.push(other,direction,(p.Push or item.EffectPower or 0)*scale,p.Spin and p.Spin*scale)
 end
end

function Effects.attack(boat,now,item,others)
 local p=item.EffectParameters
 local candidates=Effects.targets(boat,others,now,item.Range or p.Radius,p.Angle)
 for _,entry in candidates do
  if Effects.hit(entry.boat,now,boat) then Effects.impact(boat,entry.boat,now,item) end
  if item.TargetType=="Opponent" then break end
 end
end

function Effects.autoStroke(boat,now)
 if now>=boat.autoPaddleUntil then boat.autoPaddleUntil=nil;return end
 if now<boat.nextAutoStroke or now<(boat.penaltyUntil or 0) then return end
 boat.nextAutoStroke=now+config.ById.AutoPaddle.EffectParameters.Interval
 local together=boat.physics:occupied(boat)==2
 for slot,player in boat.members do
  local seat=boat.model["Seat"..slot]
  if player:GetAttribute("Spectating") or not boat.physics:canPaddle(player,boat) or not seat.Occupant or seat.Occupant.Parent~=player.Character then continue end
  local side=if together then (if slot==1 then "Left" else "Right") else (if boat.autoRight then "Right" else "Left")
  boat:stroke(player,side,os.clock())
 end
 boat.autoRight=not boat.autoRight
end

-- Projectiles use swept server segments. Renderers may animate them independently.
function Effects.fire(boat,now,item)
 local shots=boat.raceShots or {}
 boat.raceShots=shots
 local p=item.EffectParameters
 local count=item.EffectType=="SpongeBlaster" and p.Count or 1
 local forward=Effects.direction(boat.hull.CFrame.LookVector,-Vector3.zAxis)
 local start=boat.hull.Position
 local burstHits=count>1 and {} or nil
 for i=1,count do
  table.insert(shots,{burstHits=burstHits,item=item,start=start,direction=forward,launch=now+(i-1)*(p.Interval or 0),travel=0})
 end
end
local function projectilePoint(shot,travel)
 local position=shot.start+shot.direction*travel
 if shot.item.EffectType=="ChickenLauncher" then
  local p=shot.item.EffectParameters
  position+=Vector3.yAxis*(math.abs(math.sin(math.pi*(p.Count or 3)*travel/shot.item.Range))*(p.BounceHeight or 3))
 end
 return position
end
local function stepShot(owner,shot,others,now,dt)
 local item=shot.item
 local p=item.EffectParameters
 local distance=math.min(item.Range,shot.travel+(p.ProjectileSpeed or config.ProjectileSpeed)*dt)
 local origin=projectilePoint(shot,shot.travel)
 local dest=projectilePoint(shot,distance)
 local segment=dest-origin
 if segment.Magnitude<.001 then return false end
 local wall=mapRay(owner,origin,segment)
 local limit=wall and wall.Distance or segment.Magnitude
 local direction=segment.Unit
 local target,first=nil,limit
 for other in others do
  if other==owner or not Effects.racing(other,now) or other.roundId~=owner.roundId then continue end
  local delta=other.hull.Position-origin
  local along=delta:Dot(direction)
  local radius=(p.Radius or 3)+math.min(other.hull.Size.X,other.hull.Size.Z)/2
  local lateral=(delta-direction*along).Magnitude
  if lateral>radius then continue end
  local entry=along-math.sqrt(math.max(0,radius^2-lateral^2))
  if along+radius<0 or entry>first then continue end
  target=other;first=math.max(0,entry)
 end
 local impact=target~=nil or wall~=nil or distance>=item.Range
 if impact and item.EffectType=="GiantDuckCannon" then
  local at=origin+direction*first
  for _,candidate in Effects.targets(owner,others,now,p.Radius,180,at,direction) do
   if candidate.boat~=target and Effects.hit(candidate.boat,now,owner) then Effects.impact(owner,candidate.boat,now,item) end
  end
 end
 if target then
  local allowed
  if shot.burstHits then
   allowed=shot.burstHits[target]
   if allowed==nil then allowed=Effects.hit(target,now,owner);shot.burstHits[target]=allowed end
  else allowed=Effects.hit(target,now,owner) end
  if allowed then Effects.impact(owner,target,now,item) end
 end
 shot.travel=distance
 return impact
end
function Effects.update(boat,now,dt,others)
 local shots=boat.raceShots
 if shots then
  for i=#shots,1,-1 do
   local shot=shots[i]
   if now>=shot.launch and stepShot(boat,shot,others,now,math.min(dt,now-shot.launch)) then table.remove(shots,i) end
  end
  if #shots==0 then boat.raceShots=nil end
 end
 local tow=boat.towItem
 if tow then
  local distance=tow.distance-(boat.hull.Position-tow.start):Dot(tow.direction)
  local boost=tow.item.EffectParameters.Pull or tow.item.EffectParameters.Push or tow.item.EffectPower
  local ahead=boat.hull.Position+tow.direction*(boat.hull.Size.Z*.55+boost*dt)
  if now>=tow.expires or distance<=1 or boat.physics:outOfBounds(ahead) or mapRay(boat,boat.hull.Position,ahead-boat.hull.Position) then
   boat.towItem=nil
  else
   -- Continuous impulses preserve the normal hull collisions and ordered checkpoint sampling.
   Effects.push(boat,tow.direction,math.min(distance,boost*dt))
  end
 end
 local hover=boat.hoverItem
 if hover then
  if now>=hover.expires then boat.hoverItem=nil else
   local height=boat.physics:waterHeight(boat.hull.Position)+(hover.item.EffectParameters.Height or hover.item.EffectParameters.Lift or 5)
   local up=math.clamp((height-boat.hull.Position.Y)*8-boat.hull.AssemblyLinearVelocity.Y*3+workspace.Gravity,0,workspace.Gravity*1.4)
   lift(boat,up*dt)
  end
 end
 if boat.autoPaddleUntil then Effects.autoStroke(boat,now) end
end

return Effects
