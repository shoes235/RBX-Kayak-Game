-- Install temporarily in a dedicated Edit-mode review copy. Call prepare(mapId) before
-- screen_capture, then clear() and remove the temporary ModuleScript before saving.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode required")
local manager=require(game.ServerScriptService.PaddleMaps)
local holder=Instance.new("Folder")
holder.Name="MapArtPhotoStage"
holder.Parent=workspace
local state=manager.new(holder,game.ServerStorage.Maps,holder)
local originalGui={}
for _,gui in game.StarterGui:GetChildren() do
 if gui:IsA("ScreenGui") then originalGui[gui]=gui.Enabled;gui.Enabled=false end
end
local cam=workspace.CurrentCamera
local originalCamera={cam.CameraType,cam.CFrame,cam.Focus,cam.FieldOfView}
local function prepare(id, introduction, reference)
 local map=state:load(id)
 local points=map.RouteNodes:GetChildren()
 table.sort(points,function(a,b) return a.Name<b.Name end)
 local fraction=introduction and id=="LostOcean" and .58 or .38
 local index=math.clamp(math.floor(#points*fraction),2,#points-2)
 if introduction and id=="Sewer" then index=42 end
 local center=points[index].Position
 local ahead=points[index+1].Position
 local frame=CFrame.lookAt(center,Vector3.new(ahead.X,center.Y,ahead.Z))
 local half=map:GetAttribute("ChannelWidth")*.5
 local terrainOnly=RaycastParams.new()
 terrainOnly.FilterType=Enum.RaycastFilterType.Include
 terrainOnly.FilterDescendantsInstances={workspace.Terrain}
 terrainOnly.IgnoreWater=false
 local hit=workspace:Raycast(center+Vector3.yAxis*250,-Vector3.yAxis*500,terrainOnly)
 assert(hit and hit.Material==Enum.Material.Water,"Course water missing at "..id.." node "..index)
 local surface=hit.Position.Y
 frame=frame.Rotation+Vector3.new(center.X,surface,center.Z)
 local pos=frame:PointToWorldSpace(Vector3.new(-half*.18,math.clamp(half*.16,9,16),half*.66))
 local target=frame:PointToWorldSpace(Vector3.new(half*.63,6,-half*.34))
 local indoor=introduction and (id=="Sewer" or id=="HauntedMansion")
 if indoor then
  local nearest=math.huge
  for _,part in map:GetChildren() do
   if part.Name=="River" or part.Name=="WaterSegment" then
    local distance=Vector2.new(part.Position.X-center.X,part.Position.Z-center.Z).Magnitude
    if distance<nearest then nearest=distance;surface=part:GetAttribute("WaterTop") or 8 end
   end
  end
  frame=frame.Rotation+Vector3.new(center.X,surface,center.Z)
  local cameraOffset=id=="Sewer" and Vector3.new(21,14,22) or Vector3.new(0,10,25)
  local focusOffset=id=="Sewer" and Vector3.new(38,8,4) or Vector3.new(47.6,12,0)
  pos=frame:PointToWorldSpace(cameraOffset)
  target=frame:PointToWorldSpace(focusOffset)
 elseif introduction then
  local landmark=id=="LostOcean" and map.SeaArch or map.CourseLandmarks:FindFirstChildWhichIsA("Model")
  local bounds,size=landmark:GetBoundingBox()
  local facing=CFrame.lookAt(bounds.Position,Vector3.new(center.X,bounds.Y,center.Z))
  local radius=math.max(size.X*.54,size.Y,size.Z*.54,20)
  pos=facing:PointToWorldSpace(Vector3.new(radius*.55,radius*1.35,-radius*2.5))
  if id=="LostOcean" or id=="EgyptianOasis" then
   pos=facing:PointToWorldSpace(Vector3.new(-radius*1.8,radius*1.25,-radius*1.65))
  end
  target=bounds.Position-Vector3.yAxis*size.Y*.08
 end
 if reference then
  assert(reference[3]==index,"Reference camera belongs to another route node")
  pos=Vector3.new(table.unpack(reference[1]))
  target=Vector3.new(table.unpack(reference[2]))
 end
 cam.CameraType=Enum.CameraType.Scriptable
 cam.FieldOfView=indoor and 62 or introduction and 56 or 60
 cam.CFrame=CFrame.lookAt(pos,target)
 cam.Focus=CFrame.new(target)
 return {{pos.X,pos.Y,pos.Z},{target.X,target.Y,target.Z},index}
end
return {prepare=prepare,clear=function()
 state:unload();holder:Destroy()
 for gui,enabled in originalGui do gui.Enabled=enabled end
 cam.CameraType=originalCamera[1];cam.CFrame=originalCamera[2];cam.Focus=originalCamera[3];cam.FieldOfView=originalCamera[4]
end}
