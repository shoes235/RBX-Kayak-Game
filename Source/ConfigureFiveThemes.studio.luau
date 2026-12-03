-- Final edit-time metadata, audio and reusable item placement; safe to rerun.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode required")
local maps=game.ServerStorage.Maps
local Route=require(game.ServerScriptService.PaddleRoute)
local sounds={WildRiver="96563309323536",Sewer="76194911147932",EgyptianOasis="9114057128",LostOcean="137826155053556"}
local sourceBox=maps.TropicalIsland.ItemBoxes:GetChildren()[1]
for _,map in maps:GetChildren() do
 local modes=map:GetAttribute("SupportedModes")
 if modes and not string.find(modes,"NaturalDisaster",1,true) then map:SetAttribute("SupportedModes",modes..",NaturalDisaster") end
 if not map:GetAttribute("ThemeVersion") then continue end
 local route=Route.new(map.RouteNodes)
 if #map.ItemBoxes:GetChildren()==0 and sourceBox then
  for d=700,route.length-300,900 do
   local cf=route:sample(d)*CFrame.new(20,0,0)
   local height=9
   for _,zone in map.WaterLevels:GetChildren() do local p=zone.CFrame:PointToObjectSpace(cf.Position);if math.abs(p.X)<=zone.Size.X/2 and math.abs(p.Z)<=zone.Size.Z/2 then height=zone:GetAttribute("SurfaceHeight");break end end
   local box=sourceBox:Clone();box.CFrame=CFrame.new(cf.Position.X,height+1,cf.Position.Z)*cf.Rotation;box.Parent=map.ItemBoxes
  end
 end
 if sounds[map.Name] then
  local ambient
  for _,s in map.AmbientSounds:GetChildren() do if s:IsA("Sound") and s.SoundId=="rbxassetid://"..sounds[map.Name] then ambient=s end end
  if not ambient then ambient=Instance.new("Sound");ambient.Name="ThemeAmbience";ambient.SoundId="rbxassetid://"..sounds[map.Name];ambient.Parent=map.AmbientSounds end
  ambient.Looped=true;ambient.Volume=.18
 end
 local fallback=map.AmbientSounds:FindFirstChild("WaterAmbience");if fallback then fallback.Volume=.03 end
end
local egypt=maps.EgyptianOasis
local mansion=maps.HauntedMansion
local function positional(parent,name,id)
 local sound=parent:FindFirstChild(name)
 if not sound then sound=Instance.new("Sound");sound.Name=name;sound.Parent=parent end
 sound.SoundId="rbxassetid://"..id;sound.Volume=.22;sound.RollOffMinDistance=12;sound.RollOffMaxDistance=130;sound.Looped=false
end
for _,g in mansion.Gimmicks:GetChildren() do
 if g.Name=="SlammingDoor" then positional(g,"DoorCreak","125209584906878")
 elseif g.Name=="ClingingZombie" then positional(g.PrimaryPart,"Footsteps","127992015008072")
 elseif g.Name=="HallSpectre" then positional(g.PrimaryPart,"Scream","9043345732") end
end
if not egypt.MovingObstacles:FindFirstChild("CrumblingLintel") then
 local cf=Route.new(egypt.RouteNodes):sample(5900)*CFrame.new(-45,25,0)
 local p=Instance.new("Part");p.Name="CrumblingLintel";p.Size=Vector3.new(45,12,15);p.CFrame=cf
 p.Anchored=true;p.Material=Enum.Material.Sandstone;p.Color=Color3.fromRGB(196,151,85);p.CanCollide=true
 p:SetAttribute("Motion","Collapse");p:SetAttribute("Period",23);p:SetAttribute("Phase",6);p.Parent=egypt.MovingObstacles
end
return "Five theme metadata, items, ambient sound and collapse configured"
