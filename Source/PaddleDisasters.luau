local modeConfig=require(game.ReplicatedStorage.PaddlePanic.ModeConfig)
local Disaster = {}
Disaster.__index = Disaster
local definitions = {
 {name="TORNADO",weight=3,duration=9,radius=46,intensity=80,color=Color3.fromRGB(204,225,240),
  effect=function(delta,t)
   return -delta.Unit*48 + Vector3.yAxis*(delta.Magnitude<20 and 116 or 16), Vector3.new(1,5,2)
  end},
 {name="TSUNAMI",weight=3,duration=8,radius=54,intensity=84,color=Color3.fromRGB(40,153,255),waveCount=3,waveSpacing=26,
  effect=function(delta,t)
   return Vector3.new(0,51,-118), Vector3.new(2,0,0)
  end},
 {name="WHIRLPOOL",weight=3,duration=10,radius=45,intensity=72,color=Color3.fromRGB(110,87,235),
  effect=function(delta,t)
   return -delta.Unit*55+Vector3.yAxis:Cross(delta.Unit)*48, Vector3.new(0,4,0)
  end},
 {name="LIGHTNING",weight=2,duration=.45,radius=28,intensity=105,color=Color3.fromRGB(255,240,113),
  effect=function(delta,t)
   return delta.Unit*100+Vector3.yAxis*92, Vector3.new(4,1,5)
  end},
}
for _,kind in {"GUST","STORM","RAPIDS"} do
 table.insert(definitions,{name=kind,weight=2,duration=modeConfig.Disaster.Duration,radius=modeConfig.Disaster.Radius,intensity=modeConfig.Disaster.Strength,color=Color3.fromRGB(98,220,217),effect=function(delta,t)
  local sideways=Vector3.yAxis:Cross(delta.Unit)
  return sideways*(kind=="STORM" and 55 or 35)+Vector3.yAxis*(kind=="STORM" and 8 or 0),Vector3.yAxis*math.sin(t)*2
 end})
end
local rules = {interval=modeConfig.Disaster.MinInterval,warning=modeConfig.Disaster.Warning,minDepth=-1080,maxDepth=-65,gateClearance=42}
local function blast(delta)
 return delta.Unit*30+Vector3.yAxis*24,Vector3.new(2,0,2)
end
for _,spec in {
 {"ROCKFALL",Color3.fromRGB(182,132,100)},
 {"CANNON",Color3.fromRGB(72,79,98)},
 {"BARREL",Color3.fromRGB(232,164,66)},
 {"ERUPTION",Color3.fromRGB(255,126,59)},
 {"STEAM",Color3.fromRGB(229,245,251)},
 {"SURGE",Color3.fromRGB(98,220,217)},
} do
 table.insert(definitions,{name=spec[1],weight=1,duration=2,radius=23,intensity=45,color=spec[2],effect=blast,burst=true})
end
local random = Random.new()
function Disaster.new(parent,gates,shared,map)
 local folder = Instance.new("Folder")
 folder.Name = "ActiveDisasters"
 folder.Parent = parent
 return setmetatable({parent=folder,gates=gates,shared=shared,map=map,sites=map and map.HazardSites:GetChildren() or {},nextAt=workspace:GetServerTimeNow()+rules.interval},Disaster)
end

function Disaster:warn(boat,now)
 local choices={}
 local site
 if self.map then
  for _,candidate in self.sites do
   local offset=candidate.Position-boat.hull.Position
   local distance=offset.Magnitude
   local clear=true
   for _,gate in self.gates:GetChildren() do
    if ((candidate.Position-gate.Position)*Vector3.new(1,0,1)).Magnitude<(self.map:GetAttribute("GateClearance") or rules.gateClearance) then clear=false;break end
   end
   if clear and distance<320 and offset:Dot(candidate.CFrame.LookVector)>-30 then table.insert(choices,candidate) end
  end
  if #choices==0 then self.nextAt=now+2;return end
  site=choices[random:NextInteger(1,#choices)]
 end
 table.clear(choices)
 for _,event in definitions do
  local allowed=modeConfig.MapDisasters[self.shared:GetAttribute("MapId")] or {"GUST"}
  if table.find(allowed,event.name) and event~=self.previous then
   for _=1,event.weight do table.insert(choices,event) end
  end
 end
 if #choices==0 then self.previous=nil;self.nextAt=now+1;return end
 local event=choices[random:NextInteger(1,#choices)]
 local base=boat.hull.Position
 local z=math.clamp(base.Z-70,rules.minDepth,rules.maxDepth)
 local center=site and site.Position or Vector3.new(math.clamp(base.X+random:NextNumber(-12,12),-48,48),8.35,z)
 local radius=site and site:GetAttribute("Radius") or event.radius
 local warning=self.map and self.map:GetAttribute("DisasterWarning") or rules.warning
 local marker=Instance.new("Part")
 marker.Name=event.name
 marker.Anchored=true
 marker.CanCollide=false
 marker.CanTouch=false
 marker.CanQuery=false
 marker.Material=Enum.Material.Neon
 marker.Color=event.color
 marker.Shape=Enum.PartType.Cylinder
 marker.Size=Vector3.new(.22,radius*2,radius*2)
 marker.CFrame=CFrame.new(center)*CFrame.Angles(0,0,math.pi/2)
 marker.Transparency=.63
 marker.Parent=self.parent
 local visuals={}
 if event.burst or event.name=="TSUNAMI" or event.name=="TORNADO" then
  for index=1,(event.waveCount or 1) do
  local visual=Instance.new("Part")
  visual.Name=event.name.."Visual";visual.Anchored=true;visual.CanCollide=false;visual.CanTouch=false;visual.CanQuery=false
  visual.Shape=Enum.PartType.Ball;visual.Size=Vector3.one*8;visual.Color=event.color
  if event.name=="BARREL" then
   visual.Shape=Enum.PartType.Cylinder;visual.Size=Vector3.new(8,6,6)
  elseif event.name=="TSUNAMI" then
   visual.Shape=Enum.PartType.Block;visual.Size=Vector3.new(radius*2,18,9);visual.Transparency=.35
  elseif event.name=="TORNADO" or event.name=="STEAM" then
   visual.Shape=Enum.PartType.Cylinder;visual.Size=Vector3.new(32,12,12);visual.Transparency=.4
   visual.Orientation=Vector3.new(0,0,90)
  end
  visual.Position=center+Vector3.yAxis*48;visual.Parent=self.parent;table.insert(visuals,visual)
  end
 end
 self.current={frame=site and site.CFrame.Rotation or CFrame.identity,definition=event,marker=marker,visuals=visuals,center=center,radius=radius,warning=warning,startsAt=now+warning,hit={},blocked={}}
 self.previous=event
 self.shared:SetAttribute("Disaster",event.name)
 self.shared:SetAttribute("DisasterAt",now+warning)
end

function Disaster:update(now,dt,boats)
 local state=self.current
 if not state then
  if now<self.nextAt then return end
  local eligible={}
  for boat in boats do if now>=boat.startsAt and not boat.race.finished then table.insert(eligible,boat) end end
  if #eligible>0 then self:warn(eligible[random:NextInteger(1,#eligible)],now) end
  return
 end
 local event=state.definition
 local age=now-state.startsAt
 if #state.visuals>0 and event.burst then
  for _,visual in state.visuals do
  if age<0 then
   visual.Position=state.center+Vector3.yAxis*(-age/state.warning*48+2)
  else
   visual.Position=state.center
   visual.Size=Vector3.one*(8+math.min(age,1)*state.radius)
   visual.Transparency=math.clamp(age/event.duration,.1,1)
  end
  end
 end
 if age<0 then return end
 if age>=event.duration then
  state.marker:Destroy()
  for _,visual in state.visuals do visual:Destroy() end
  self.current=nil
  self.nextAt=now+(self.map and random:NextNumber(self.map:GetAttribute("DisasterMinInterval"),self.map:GetAttribute("DisasterMaxInterval")) or rules.interval)
  self.shared:SetAttribute("Disaster",nil)
  self.shared:SetAttribute("DisasterAt",nil)
  return
 end
 local centers={}
 for index=1,(event.waveCount or 1) do
  local center=state.center
  if event.name=="TORNADO" then center += state.frame.RightVector*math.sin(age)*17 end
  if event.name=="TSUNAMI" then center -= state.frame.LookVector*(70+(index-1)*event.waveSpacing-age*17) end
  centers[index]=center
  local visual=state.visuals[index]
  if visual and not event.burst then visual.CFrame=CFrame.new(center+Vector3.yAxis*9)*state.frame*(event.name=="TORNADO" and CFrame.Angles(0,0,math.pi/2) or CFrame.identity) end
 end
 local center=centers[1]
 state.marker.CFrame=CFrame.new(center+Vector3.yAxis*(event.name=="TSUNAMI" and 5 or 0))*CFrame.Angles(0,0,math.pi/2)
 state.marker.Transparency=.36
 for boat in boats do
  if now<boat.startsAt or boat.race.finished or boat.race.dnf or state.blocked[boat] then continue end
  local hull=boat.hull
  local delta
  for _,waveCenter in centers do
   local candidate=(hull.Position-waveCenter)*Vector3.new(1,0,1)
   if candidate.Magnitude<=state.radius then delta=candidate;break end
  end
  if not delta or (not self.map and math.abs(hull.Position.Z)>1100) or (not self.map and hull.Position.Z>-30) then continue end
  local closeToGate=false
  for _,gate in self.gates:GetChildren() do
   if ((hull.Position-gate.Position)*Vector3.new(1,0,1)).Magnitude<20 then closeToGate=true break end
  end
  if closeToGate then continue end
  if delta.Magnitude<.01 then delta=Vector3.xAxis*.01 end
  if (event.name=="LIGHTNING" or event.burst) and state.hit[boat] then continue end
  local force,spin=event.effect(delta,age)
  if event.name=="TSUNAMI" then force=state.frame:VectorToWorldSpace(force);spin=state.frame:VectorToWorldSpace(spin) end
  local scale=(1+boat.race.progress*.65)*(event.intensity/80)*(1-delta.Magnitude/state.radius*.72)
  local step=(event.name=="LIGHTNING" or event.burst) and .42 or dt
  if boat.physics:blockEffect(boat,now) then state.blocked[boat]=true;continue end
  boat.physics:apply(boat,{velocity=force*step*scale,spin=spin*step*scale,
   eject=(event.name=="LIGHTNING" or event.burst) and not state.hit[boat]})
  state.hit[boat]=true
 end
 -- Swimmers are tested at their own position, independently of the kayak's radius.
 local physics
 for boat in boats do physics=boat.physics; break end
 if physics then
  for player,record in physics.players do
   if not record.boat or (record.state~="Swimming" and record.state~="Ragdoll") then continue end
   local delta=(record.root.Position-center)*Vector3.new(1,0,1)
   if delta.Magnitude>=state.radius then continue end
   if delta.Magnitude<.01 then delta=Vector3.xAxis*.01 end
   if (event.name=="LIGHTNING" or event.burst) and state.hit[player] then continue end
   local force,spin=event.effect(delta,age)
  if event.name=="TSUNAMI" then force=state.frame:VectorToWorldSpace(force);spin=state.frame:VectorToWorldSpace(spin) end
   local step=(event.name=="LIGHTNING" or event.burst) and .42 or dt
   physics:apply(player,{velocity=force*step,spin=spin*step,eject=event.name=="LIGHTNING"})
   state.hit[player]=true
  end
 end
end

function Disaster:destroy()
 self.parent:Destroy()
 self.current=nil
 self.shared:SetAttribute("Disaster",nil)
 self.shared:SetAttribute("DisasterAt",nil)
end
return Disaster

