-- Idempotent edit-only repair. Route, start, checkpoints and all other segments remain unchanged.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode required")
local map=game.ServerStorage.Maps.WildRiver
if map:GetAttribute("StartPoolExtended")==true then return "WildRiver start pool already extended" end
local extension=120
local river=map.River
local pool=map.WaterLevels.Pool1
local frame=river.CFrame*CFrame.new(0,2,0)
local width,length=river.Size.X,river.Size.Z
assert((pool.Position-frame.Position).Magnitude<.05 and math.abs(pool.Size.Z-length)<.05,"Unexpected first pool geometry")
local function matching(name,cf,size)
 local matches={}
 for _,part in map.Scenery:GetChildren() do
  if part:IsA("BasePart") and part.Name==name and (part.Position-cf.Position).Magnitude<.05
   and (part.Size-size).Magnitude<.05 and part.CFrame.LookVector:Dot(cf.LookVector)>.9999
   and part.CFrame.UpVector:Dot(cf.UpVector)>.9999 then table.insert(matches,part) end
 end
 assert(#matches==1,"Expected exactly one first-segment "..name..", found "..#matches)
 return matches[1]
end
-- Resolve and validate every target before changing any geometry.
local targets={river,pool,matching("Riverbed",frame*CFrame.new(0,-19,0),Vector3.new(width+12,2,length+2))}
for _,side in {-1,1} do
 table.insert(targets,matching("Bank",frame*CFrame.new(side*(width/2+8),-1,0),Vector3.new(18,18,length+10)))
end
for _,part in targets do
 part.Size+=Vector3.new(0,0,extension)
 part.CFrame*=CFrame.new(0,0,extension/2)
end
map:SetAttribute("StartPoolExtension",extension)
map:SetAttribute("StartPoolExtended",true)
return "Extended WildRiver first water, height zone, riverbed and two banks 120 studs upstream"
