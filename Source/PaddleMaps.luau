local physicsConfig = require(game.ReplicatedStorage.PaddlePanic.PhysicsConfig)
local Lighting = game:GetService("Lighting")
local lightingProperties={"Ambient","OutdoorAmbient","Brightness","ClockTime","FogColor","FogStart","FogEnd","ExposureCompensation","EnvironmentDiffuseScale","EnvironmentSpecularScale"}
local waterProperties={"WaterColor","WaterTransparency","WaterReflectance","WaterWaveSize","WaterWaveSpeed"}
local Maps = {}
Maps.__index = Maps

function Maps.new(container, storage, shared)
 return setmetatable({container=container,storage=storage,shared=shared,random=Random.new()},Maps)
end

function Maps:createRaceBounds(map)
 local start=map:FindFirstChild("Start")
 local checkpoints=map:FindFirstChild("Checkpoints")
 local finishGate=checkpoints and checkpoints:FindFirstChild("Finish")
 if not start or not finishGate then return end
 local bounds=Instance.new("Folder")
 bounds.Name="RaceBounds"
 bounds.Parent=map
 local width=(map:GetAttribute("ChannelWidth") or 252)+80
 local function wall(name,cf,size)
  local part=Instance.new("Part")
  part.Name=name
  part.Size=size
  part.CFrame=cf
  part.Transparency=1
  part.Anchored=true
  part.CanCollide=true
  part.CanTouch=false
  part.CanQuery=false
  part.Parent=bounds
 end
 wall("StartBoundary",start.CFrame*CFrame.new(0,20,10),Vector3.new(width,40,10))
 wall("FinishBoundary",finishGate.CFrame*CFrame.new(0,20,-10),Vector3.new(width,40,10))
 for _,surface in map:GetChildren() do
  if surface:IsA("BasePart") and (surface.Name=="River" or surface.Name=="WaterSegment") then
   local half=surface.Size.X/2+5
   wall("LeftBoundary",surface.CFrame*CFrame.new(-half,20,0),Vector3.new(10,40,surface.Size.Z+12))
   wall("RightBoundary",surface.CFrame*CFrame.new(half,20,0),Vector3.new(10,40,surface.Size.Z+12))
  end
 end
end

function Maps:load(selected)
 self:unload()
 local choices={}
 for _,model in self.storage:GetChildren() do
  if model:IsA("Model") and model:GetAttribute("Enabled")~=false and (not selected or model.Name==selected) then
   table.insert(choices,model)
  end
 end
 assert(#choices>0,"No enabled map matches selection")
 local template=choices[self.random:NextInteger(1,#choices)]
 local map=template:Clone()
 map.Name="ActiveMap"
 self.active=map
 self:createWater(map)
 self:createRaceBounds(map)
 map.Parent=self.container
 self.active=map
 self:applyEnvironment(map)
 for _,body in map.MovingObstacles:GetChildren() do
  local art=body:FindFirstChild("CourseObstacleArt")
  if art then
   local parts=art:GetChildren()
   local function syncObstacleAlpha()
    for _,part in parts do part.Transparency=body.Transparency end
   end
   body:GetPropertyChangedSignal("Transparency"):Connect(syncObstacleAlpha)
   syncObstacleAlpha()
  end
 end
 for _,groupName in {"MovingObstacles","Gimmicks"} do
  local group=map:FindFirstChild(groupName)
  if not group then continue end
  for _,object in group:GetChildren() do
   local cue=object:FindFirstChild("CourseWarning")
   if cue and cue:IsA("Highlight") then
    local function refresh()
     cue.Enabled=object:GetAttribute("Warning")==true
    end
    object:GetAttributeChangedSignal("Warning"):Connect(refresh)
    refresh()
   end
  end
 end
 self.previous=template.Name
 self.shared:SetAttribute("MapId",template.Name)
 self.shared:SetAttribute("MapName",map:GetAttribute("DisplayName"))
 return map
end

function Maps:applyEnvironment(map)
 local settings=map:FindFirstChild("LightingSettings")
 if settings and settings:GetAttribute("GradeTint") then
  local grade=Instance.new("ColorCorrectionEffect")
  grade.Name="PaddleCourseGrade"
  grade.TintColor=settings:GetAttribute("GradeTint")
  grade.Saturation=settings:GetAttribute("GradeSaturation") or 0
  grade.Parent=Lighting
  self.courseGrade=grade
 end
 self.environment={}
 for _,group in {{map:FindFirstChild("LightingSettings"),Lighting,lightingProperties},{map:FindFirstChild("WaterSettings"),workspace.Terrain,waterProperties}} do
  local settings,target,properties=group[1],group[2],group[3]
  if settings then
   for _,property in properties do
    local value=settings:GetAttribute(property)
    if value~=nil then
     table.insert(self.environment,{target=target,property=property,value=target[property]})
     target[property]=value
    end
   end
  end
 end
 for _,group in {{map:FindFirstChild("AtmosphereSettings"),Lighting:FindFirstChildOfClass("Atmosphere")},{map:FindFirstChild("SkySettings"),Lighting:FindFirstChildOfClass("Sky")},{map:FindFirstChild("ColorSettings"),Lighting:FindFirstChild("RaceColor")}} do
  local settings,target=group[1],group[2]
  if settings and target then
   for property,value in settings:GetAttributes() do
    table.insert(self.environment,{target=target,property=property,value=target[property]})
    target[property]=value
   end
  end
 end
 local sounds=map:FindFirstChild("AmbientSounds")
 if sounds then
  for _,sound in sounds:GetDescendants() do
   if sound:IsA("Sound") and sound.SoundId~="" then sound:Play() end
  end
 end
end

function Maps:createWater(map)
 if map:FindFirstChild("RouteNodes") then return self:createRouteWater(map) end
 local terrain=workspace.Terrain
 local river=map.River
 local top=math.round((river.Position.Y+river.Size.Y/2)/4)*4
 local bottom=top-physicsConfig.WaterDepth
 local minZ=math.floor(map:GetAttribute("BoundsMinZ")/4)*4
 local maxZ=math.ceil(map:GetAttribute("BoundsMaxZ")/4)*4
 self.water={}
 -- Disjoint chunks preserve pre-existing Terrain across map changes.
 for z=minZ,maxZ-4,256 do
  local region=Region3.new(Vector3.new(-river.Size.X/2,bottom,z),
   Vector3.new(river.Size.X/2,top,math.min(z+256,maxZ))):ExpandToGrid(4)
  local materials,occupancy=terrain:ReadVoxels(region,4)
  table.insert(self.water,{region=region,materials=materials,occupancy=occupancy})
  terrain:FillBlock(region.CFrame,region.Size,Enum.Material.Water)
  task.wait()
 end
 for _,part in map:GetDescendants() do
  if part:IsA("BasePart") then
   if part.Name=="River" or part.Name=="WaterSegment" then
    part.Transparency=1
   elseif part.Name=="Riverbed" then
    part.Position=Vector3.new(part.Position.X,bottom-part.Size.Y/2,part.Position.Z)
   end
  end
 end
end

function Maps:createRouteWater(map)
 local terrain=workspace.Terrain
 local highest,lowest=-math.huge,math.huge
 local tiles={}
 local surfaces={}
 for _,p in map:GetChildren() do
  if p:IsA("BasePart") and (p.Name=="River" or p.Name=="WaterSegment") then
   table.insert(surfaces,p)
   local top=math.round((p:GetAttribute("WaterTop") or 8)/4)*4
   highest=math.max(highest,top)
   lowest=math.min(lowest,top-physicsConfig.WaterDepth)
   local half=p.Size/2
   local minX,maxX,minZ,maxZ=math.huge,-math.huge,math.huge,-math.huge
   for _,x in {-half.X,half.X} do for _,z in {-half.Z,half.Z} do
    local point=p.CFrame:PointToWorldSpace(Vector3.new(x,0,z))
    minX=math.min(minX,point.X);maxX=math.max(maxX,point.X)
    minZ=math.min(minZ,point.Z);maxZ=math.max(maxZ,point.Z)
   end end
   for x=math.floor((minX-4)/128),math.floor((maxX+4)/128) do
    for z=math.floor((minZ-4)/128),math.floor((maxZ+4)/128) do
     tiles[x..":"..z]=Vector3.new(x*128,0,z*128)
    end
   end
  end
 end
 self.water={}
 -- Snapshot disjoint tiles before any overlapping, rotated channel fills.
 for _,p in tiles do
  local region=Region3.new(p+Vector3.yAxis*lowest,p+Vector3.new(128,highest,128)):ExpandToGrid(4)
  local materials,occupancy=terrain:ReadVoxels(region,4)
  table.insert(self.water,{region=region,materials=materials,occupancy=occupancy})
  if #self.water%16==0 then task.wait() end
 end
 for i,p in surfaces do
  local top=math.round((p:GetAttribute("WaterTop") or 8)/4)*4
  local bottom=top-physicsConfig.WaterDepth
  local cf=CFrame.new(p.Position.X,(top+bottom)/2,p.Position.Z)*p.CFrame.Rotation
  terrain:FillBlock(cf,Vector3.new(p.Size.X,physicsConfig.WaterDepth,p.Size.Z),Enum.Material.Water)
  p.Transparency=1
  if i%16==0 then task.wait() end
 end
end

function Maps:unload()
 if self.courseGrade then self.courseGrade:Destroy();self.courseGrade=nil end
 if self.active then
  for _,sound in self.active:GetDescendants() do if sound:IsA("Sound") then sound:Stop() end end
 end
 for _,entry in self.environment or {} do entry.target[entry.property]=entry.value end
 self.environment=nil
 for i,chunk in self.water or {} do
  workspace.Terrain:WriteVoxels(chunk.region,4,chunk.materials,chunk.occupancy)
  if i%8==0 then task.wait() end
 end
 self.water=nil
 if self.active then self.active:Destroy();self.active=nil end
 self.shared:SetAttribute("MapId",nil)
 self.shared:SetAttribute("MapName",nil)
end
return Maps
