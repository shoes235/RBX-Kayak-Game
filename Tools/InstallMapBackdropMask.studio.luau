-- Studio Edit. Run after all static map art and KeepRaceBackdrop assignments.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode required")
local target=game.StarterPlayer.StarterPlayerScripts.PaddleClient
local old=[====[
local visualMask={map=nil,hidden={},nextUpdate=0}
local function restoreVisualMask()
 for object,value in visualMask.hidden do
  if object.Parent then object.LocalTransparencyModifier=value end
 end
 table.clear(visualMask.hidden)
end
local function setRaceVisualMask(active)
 if not active then
  visualMask.map=nil
  restoreVisualMask()
  return
 end
 if os.clock()<visualMask.nextUpdate then return end
 visualMask.nextUpdate=os.clock()+.5
 local map=workspace:FindFirstChild("PaddlePanic") and workspace.PaddlePanic:FindFirstChild("ActiveMap")
 if map~=visualMask.map then
  restoreVisualMask()
  visualMask.map=map
 end
 if not map then return end
 local nodes=map:FindFirstChild("RouteNodes")
 if not nodes then return end
 local points={}
 for _,node in nodes:GetChildren() do
  if node:IsA("BasePart") then table.insert(points,node.Position) end
 end
 if #points==0 then return end
 local limit=(map:GetAttribute("ChannelWidth") or 252)/2+35
 for _,object in map:GetDescendants() do
  if object:IsA("BasePart") and not object:GetAttribute("KeepRaceBackdrop") and object.Name~="River" and object.Name~="WaterSegment" then
   local nearest=math.huge
   for _,point in points do
    local delta=(object.Position-point)*Vector3.new(1,0,1)
    nearest=math.min(nearest,delta.Magnitude)
   end
   local scenicBanks=map:FindFirstChild("ScenicBanks")
   local outside=object.Name=="OuterShoal" or (scenicBanks and object:IsDescendantOf(scenicBanks))
   if (outside or nearest>limit) and visualMask.hidden[object]==nil then
    visualMask.hidden[object]=object.LocalTransparencyModifier
    object.LocalTransparencyModifier=1
   end
  end
 end
end

]====]
local new=[====[
local visualMask={map=nil,hidden={},nextUpdate=0,added=nil,removing=nil}
local function restoreMaskedPart(object)
 local value=visualMask.hidden[object]
 if value~=nil then
  object.LocalTransparencyModifier=value
  visualMask.hidden[object]=nil
 end
end
local function restoreVisualMask()
 if visualMask.added then visualMask.added:Disconnect();visualMask.added=nil end
 if visualMask.removing then visualMask.removing:Disconnect();visualMask.removing=nil end
 for object in visualMask.hidden do
  if object.Parent then restoreMaskedPart(object) end
 end
 table.clear(visualMask.hidden)
 visualMask.map=nil
 visualMask.nextUpdate=0
end
local function applyBakedMask(object)
 if object:IsA("BasePart") and object:GetAttribute("HideRaceBackdrop")==true and visualMask.hidden[object]==nil then
  visualMask.hidden[object]=object.LocalTransparencyModifier
  object.LocalTransparencyModifier=1
 end
end
script.Destroying:Connect(restoreVisualMask)
local function setRaceVisualMask(active)
 if not active then
  if visualMask.map then restoreVisualMask() end
  return
 end
 local map=boats.Parent:FindFirstChild("ActiveMap")
 if map~=visualMask.map then
  restoreVisualMask()
  visualMask.map=map
 end
 if not map or visualMask.added then return end
 if map:GetAttribute("RaceBackdropMaskVersion")==1 then
  visualMask.added=map.DescendantAdded:Connect(applyBakedMask)
  visualMask.removing=map.DescendantRemoving:Connect(restoreMaskedPart)
  for _,object in map:GetDescendants() do applyBakedMask(object) end
  return
 end
 -- Unbaked map templates retain the original distance-based behavior.
 if os.clock()<visualMask.nextUpdate then return end
 visualMask.nextUpdate=os.clock()+.5
 local nodes=map:FindFirstChild("RouteNodes")
 if not nodes then return end
 local points={}
 for _,node in nodes:GetChildren() do
  if node:IsA("BasePart") then table.insert(points,node.Position) end
 end
 if #points==0 then return end
 local limit=(map:GetAttribute("ChannelWidth") or 252)/2+35
 for _,object in map:GetDescendants() do
  if object:IsA("BasePart") and not object:GetAttribute("KeepRaceBackdrop") and object.Name~="River" and object.Name~="WaterSegment" then
   local nearest=math.huge
   for _,point in points do
    local delta=(object.Position-point)*Vector3.new(1,0,1)
    nearest=math.min(nearest,delta.Magnitude)
   end
   local scenicBanks=map:FindFirstChild("ScenicBanks")
   local outside=object.Name=="OuterShoal" or (scenicBanks and object:IsDescendantOf(scenicBanks))
   if (outside or nearest>limit) and visualMask.hidden[object]==nil then
    visualMask.hidden[object]=object.LocalTransparencyModifier
    object.LocalTransparencyModifier=1
   end
  end
 end
end

]====]
local src=target.Source
local first,last=src:find(old,1,true)
assert((first and not src:find(old,last+1,true)) or src:find(new,1,true),"Client backdrop block differs; inspect before applying")
local ids={"WildRiver","RapidCanyon","TropicalIsland","PirateBay","StormySea","FloodedCity","FrozenOcean","VolcanicIsland","Sewer","LostOcean","HauntedMansion","EgyptianOasis"}
local maps=game.ServerStorage.Maps
local report={}
for _,id in ids do
 local map=maps[id]
 local points={}
 for _,p in map.RouteNodes:GetChildren() do
  if p:IsA("BasePart") then table.insert(points,p.Position) end
 end
 assert(#points>0,id.." has no route nodes")
 local bank=map:FindFirstChild("ScenicBanks")
 local radius=(map:GetAttribute("ChannelWidth") or 252)/2+35
 local tested,hidden=0,0
 for _,p in map:GetDescendants() do
  if not p:IsA("BasePart") then continue end
  tested+=1
  local hide=false
  if not p:GetAttribute("KeepRaceBackdrop") and p.Name~="River" and p.Name~="WaterSegment" then
   hide=p.Name=="OuterShoal" or (bank~=nil and p:IsDescendantOf(bank))
   if not hide then
    hide=true
    local position=p.Position
    for _,point in points do
     local x,z=position.X-point.X,position.Z-point.Z
     if x*x+z*z<=radius*radius then hide=false;break end
    end
   end
  end
  local flag=if hide then true else nil
  if p:GetAttribute("HideRaceBackdrop")~=flag then p:SetAttribute("HideRaceBackdrop",flag) end
  if hide then hidden+=1 end
  if tested%500==0 then task.wait() end
 end
 map:SetAttribute("RaceBackdropMaskVersion",1)
 report[id]={tested=tested,hidden=hidden}
end
if first then target.Source=src:sub(1,first-1)..new..src:sub(last+1) end
return report
