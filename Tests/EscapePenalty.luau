-- Run in Studio with fresh PaddleModes and ModeConfig modules.
return function(Modes,config)
 local checks={}
 local function check(name,ok) assert(ok,name);table.insert(checks,name) end
 local function scenario(options)
  options=options or {}
  local modes=Modes.new({SetAttribute=function() end},config)
  modes.elapsed=10;modes.hits={};modes.wave={}
  modes.map={GetAttribute=function() end}
  modes.route={length=1000,sample=function() return CFrame.identity end,
   nearest=function() return {along=options.ahead and 900 or 0} end}
  local physics={calls=0,blocked=options.shield}
  function physics:blockEffect() return self.blocked end
  function physics:apply(_,effect) self.calls+=1;self.effect=effect end
  local boat={startsAt=options.start or 0,race={finished=options.finished,dnf=options.dnf},
   hull={Position=Vector3.zero,AssemblyLinearVelocity=Vector3.new(0,0,-40)},physics=physics}
  modes:update(100,0,{[boat]=true})
  return modes,boat,physics
 end
 local modes,boat,physics=scenario()
 check("contact applies timed penalty",boat.penaltyUntil==100+config.Escape.PenaltySeconds)
 check("contact reduces existing velocity",math.abs(boat.hull.AssemblyLinearVelocity.Magnitude-40*config.Escape.SpeedMultiplier)<.001)
 check("existing ejection is retained",physics.calls==1 and physics.effect.eject and physics.effect.single)
 local speed,thrust=modes:tuning(boat,100)
 check("penalty limits speed and stops thrust",speed==config.Escape.SpeedMultiplier and thrust==0)
 speed,thrust=modes:tuning(boat,boat.penaltyUntil)
 check("controls recover at expiry",speed==1 and thrust==1)
 modes:update(101,0,{[boat]=true})
 check("contact does not extend penalty each frame",boat.penaltyUntil==102 and physics.calls==1)
 modes:update(110,0,{[boat]=true})
 check("caught boats can be hit after cooldown",boat.penaltyUntil==112 and physics.calls==2)
 for name,options in {shield={shield=true},ahead={ahead=true},starting={start=101},finished={finished=true},dnf={dnf=true}} do
  local _,safe,p=scenario(options)
  check(name.." prevents penalty",safe.penaltyUntil==nil and p.calls==0 and safe.hull.AssemblyLinearVelocity.Magnitude==40)
 end
 return checks
end
