local Lighting=game:GetService("Lighting")
local Route=require(script.Parent.PaddleRoute)
local itemConfig=require(game.ReplicatedStorage.PaddlePanic.ItemConfig)
local legacyItems={}
for _,item in itemConfig.Legacy.Items do legacyItems[item.Id]=item end
local Modes={}
Modes.__index=Modes
function Modes.new(shared,config)
 return setmetatable({shared=shared,config=config,random=Random.new()},Modes)
end
function Modes:choose(mode)
 self.mode=mode;self.modifier=nil
 if mode~="Classic" and self.random:NextNumber()<self.config.ModifierChance then
  local choices={}
  for _,id in self.config.Modifiers do if self.config.EnabledModifiers[id] then table.insert(choices,id) end end
  if #choices>0 then self.modifier=choices[self.random:NextInteger(1,#choices)] end
 end
 self.shared:SetAttribute("GameMode",mode)
 self.shared:SetAttribute("Modifier",self.modifier)
end
function Modes:begin(map)
 self.map=map;self.elapsed=0;self.hits={}
 if self.modifier=="Blackout" then
  self.lighting={}
  for property,value in self.config.Blackout do self.lighting[property]=Lighting[property];Lighting[property]=value end
 end
 if self.mode=="Escape" then
  self.route=Route.new(map.RouteNodes)
  self.wave=Instance.new("Part");self.wave.Name="ChasingWave"
  self.wave.Size=Vector3.new(map:GetAttribute("ChannelWidth") or 252,24,12)
  self.wave.Anchored=true;self.wave.CanCollide=false;self.wave.CanTouch=false;self.wave.CanQuery=false
  self.wave.Material=Enum.Material.Glass;self.wave.Color=Color3.fromRGB(40,153,255);self.wave.Transparency=.35
  self.wave.CFrame=self.route:sample(0)*CFrame.new(0,8,self.config.Escape.StartBehind)
  self.wave.Parent=map
 end
end
function Modes:tuning(boat,now)
 local speed,thrust,water,angular=1,1,1,1
 if self.modifier=="Turbo" then speed=self.config.Turbo.Speed;thrust=self.config.Turbo.Thrust end
 if self.modifier=="Slippery" then water=self.config.Slippery.WaterDrag;angular=self.config.Slippery.AngularDrag end
 local items=itemConfig.ById
 if now<(boat.baseBoostUntil or 0) then speed*=legacyItems.Rocket.SpeedMultiplier;thrust*=legacyItems.Rocket.ThrustMultiplier end
 if now<(boat.boostUntil or 0) then thrust*=items.Rocket.EffectParameters.ThrustMultiplier end
 local basePaddle=if now<(boat.baseSuperUntil or 0) then legacyItems.SuperPaddle.ThrustMultiplier else 1
 local extraPaddle=if now<(boat.superUntil or 0) then items.SuperPaddle.EffectParameters.ThrustMultiplier else 1
 thrust*=math.max(basePaddle,extraPaddle)
 local baseSlow=if now<(boat.baseSlowUntil or 0) then legacyItems.WaterBomb.SpeedMultiplier else 1
 local extraSlow=if now<(boat.slowUntil or 0) then items.Anchor.EffectParameters.SpeedMultiplier else 1
 local slow=math.min(baseSlow,extraSlow)
 speed*=slow;thrust*=slow
 if now<(boat.iceUntil or 0) then angular*=items.Ice.EffectParameters.AngularDrag end
 if now<(boat.penaltyUntil or 0) then speed*=self.config.Escape.SpeedMultiplier;thrust=0 end
 return speed,thrust,water,angular
end
function Modes:current(position)
 if self.modifier~="Rapids" then return Vector3.zero end
 local settings=self.config.Rapids
 local direction=self.map.Start.CFrame.RightVector
 return direction*math.sin(self.elapsed/settings.Period*math.pi*2)*settings.Strength
end
function Modes:update(now,dt,boats)
 self.elapsed+=dt
 if not self.wave then return end
 local config=self.config.Escape
 local speed=self.map:GetAttribute("EscapeSpeed") or config.Speed
 local strength=self.map:GetAttribute("EscapeStrength") or config.Strength
 local along=self.elapsed*speed-config.StartBehind
 local cf=self.route:sample(math.max(0,along))
 if along<0 then cf+=cf.LookVector*along end
 self.wave.CFrame=cf+Vector3.yAxis*8
 if now>=(self.nextPublish or 0) then
  self.nextPublish=now+.2
  self.shared:SetAttribute("EscapeProgress",math.clamp(along/self.route.length,0,1))
 end
 for boat in boats do
  if now<boat.startsAt or boat.race.finished or boat.race.dnf then continue end
  local progress=self.route:nearest(boat.hull.Position).along
  if along>=progress-config.Radius and now>=(self.hits[boat] or 0) and now>=(boat.penaltyUntil or 0) then
   self.hits[boat]=now+config.HitCooldown
   if boat.physics:blockEffect(boat,now) then continue end
   boat.penaltyUntil=now+config.PenaltySeconds
   boat.hull.AssemblyLinearVelocity*=config.SpeedMultiplier
   -- A rescued kayak receives a grace window instead of an unavoidable repeated hit.
   boat.physics:apply(boat,{velocity=cf.LookVector*strength+Vector3.yAxis*12,spin=Vector3.new(1,0,1),eject=true,single=true})
  end
 end
end
function Modes:finish()
 if self.lighting then for property,value in self.lighting do Lighting[property]=value end end
 self.lighting=nil
 if self.wave then self.wave:Destroy();self.wave=nil end
 self.shared:SetAttribute("EscapeProgress",nil)
 self.hits=nil;self.route=nil;self.map=nil
end
return Modes
