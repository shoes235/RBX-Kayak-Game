-- Leave FogStart/FogEnd under server map and modifier ownership throughout the race.
assert(not game:GetService("RunService"):IsRunning())
local target=game.StarterPlayer.StarterPlayerScripts.PaddleClient
local src=target.Source
local function replace(old,new)
 local first,last=src:find(old,1,true)
 if first then
  assert(not src:find(old,last+1,true),"Ambiguous fog patch")
  src=src:sub(1,first-1)..new..src:sub(last+1)
 end
end
replace([[  local activeMap=boats.Parent:FindFirstChild("ActiveMap")
  local settings=activeMap and activeMap:FindFirstChild("LightingSettings")
  lighting.FogStart=(settings and settings:GetAttribute("FogStart")) or raceOcclusion.fogStart
  lighting.FogEnd=(settings and settings:GetAttribute("FogEnd")) or raceOcclusion.fogEnd
]],"")
replace([[  lighting.FogStart=environmentConfig.RaceFogStart
  lighting.FogEnd=environmentConfig.RaceFogEnd
]],"")
replace([[  raceOcclusion.fogStart=lighting.FogStart
  raceOcclusion.fogEnd=lighting.FogEnd
]],"")
replace([[  lighting.FogStart=raceOcclusion.fogStart
  lighting.FogEnd=raceOcclusion.fogEnd
]],"")
replace("active=false, fogStart=nil, fogEnd=nil, lobbyState={}","active=false, lobbyState={}")
replace('local environmentConfig = require(shared:WaitForChild("EnvironmentConfig"))\n',"")
assert(not src:find("raceOcclusion.fog",1,true) and not src:find("environmentConfig",1,true))
assert(src:find("object.LocalTransparencyModifier=1",1,true) and src:find("raceOcclusion.atmosphere.Parent=lighting",1,true))
if target.Source~=src then target.Source=src end
return "Race fog is server-owned"
