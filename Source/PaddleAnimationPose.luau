-- Existing paddle trajectory shared by gameplay presentation and shop preview.
-- This module never changes a boat, collision part, input interval or force.
local Pose={}
function Pose.target(config,side,elapsed)
 local t=math.clamp(elapsed/config.StrokeDuration,0,1)
 local strength=math.sin(t*math.pi)
 return config.IdleOffset*CFrame.new(side*.15*strength,-.35*strength,config.StrokeReach*(t*2-1)*strength)
  *CFrame.Angles(0,-side*math.rad(16)*strength,-side*config.StrokeTilt*strength)
end
return Pose
