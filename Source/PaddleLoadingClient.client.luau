local Players=game:GetService("Players")
local Content=game:GetService("ContentProvider")
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local player=Players.LocalPlayer
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local config=require(shared:WaitForChild("LoadingConfig"))
local gui=player.PlayerGui:WaitForChild("MapIntroHUD")
local card=gui.Backdrop.Card
local token,generation,working=nil,0,false
local completed,total,failed=0,0,0
local status="Preparing the map"
local points={}
local previewToken
local shownAt=0
local previewWorld
local activePhases={Revealing=true,Preparing=true,Loading=true,LoadFailed=true}
local function decode(value,fallback)
 local ok,data=pcall(Http.JSONDecode,Http,value or "")
 return ok and data or fallback
end
local function resize()
 local size=gui.Backdrop.AbsoluteSize
 local portrait=size.Y>size.X
 local width,height=portrait and 680 or 1100,portrait and 1120 or 700
 card.Size=UDim2.fromOffset(width,height)
 card.Fit.Scale=math.min((size.X-24)/width,(size.Y-24)/height,1.3)
 for _,v in card:GetChildren() do
  if v:IsA("GuiObject") then
   local prefix=portrait and "Portrait" or "Landscape"
   v.Position=v:GetAttribute(prefix.."Position") or v.Position
   v.Size=v:GetAttribute(prefix.."Size") or v.Size
  end
 end
 for _,v in card:GetDescendants() do
  if v:IsA("TextLabel") then
   local base=v:GetAttribute("BaseTextSize") or v.TextSize
   v:SetAttribute("BaseTextSize",base)
   v.TextSize=portrait and math.max(base,24) or base
  end
 end
end
gui.Backdrop:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local function renderIntroduction()
 local data=decode(shared:GetAttribute("LoadingIntroduction"),{})
 card.MapName.Text=string.upper(data.DisplayName or "NEXT COURSE")
 card.Description.Text=data.Description or ""
 card.Objective.Text=data.Objective or ""
 local serverType=shared:GetAttribute("ServerType") or "SOLO"
 card.Mode.Text=serverType.." · "..string.upper(shared:GetAttribute("GameMode") or "Classic")
 card.BackgroundColor3=data.ThemeColor and Color3.new(table.unpack(data.ThemeColor)) or card.BackgroundColor3
 card.Tip.Text="TIP · "..((data.GameplayTips or {})[Random.new():NextInteger(1,math.max(1,#(data.GameplayTips or {})))] or "")
 if serverType=="SOLO" and string.find(card.Tip.Text,"DUO") then card.Tip.Text="TIP · Hold both paddles to recover your balance." end
 for _,v in card.Hazards:GetChildren() do if v:GetAttribute("IntroRow") then v:Destroy() end end
 for i,hazard in data.Hazards or {} do
  local row=card.Hazards.HazardTemplate:Clone()
  row.Name="Hazard"..i;row:SetAttribute("IntroRow",true);row.LayoutOrder=i
  row.Icon.Text=hazard.Icon or "!";row.Title.Text=hazard.Name or "";row.Detail.Text=hazard.Description or ""
  row.Visible=true;row.Parent=card.Hazards
 end
 card.Hero.Thumbnail.Image=data.ThumbnailImageId or ""
 card.Hero.Thumbnail.Visible=card.Hero.Thumbnail.Image~=""
 card.Hero.MapView.Visible=not card.Hero.Thumbnail.Visible
 card.Hero.Caption.Text=card.Hero.Thumbnail.Visible and "COURSE PREVIEW" or "Preparing the course preview"
 if previewWorld then previewWorld:Destroy();previewWorld=nil end
 resize()
end
local previewCamera,previewCenter,previewSize
local function mapPreview()
 if previewWorld then return end
 local source=shared:FindFirstChild("IntroPreview")
 if not source or source:GetAttribute("LoadingToken")~=token
  or #source:GetChildren()~=(source:GetAttribute("PartCount") or -1) then return end
 local model=source:Clone()
 local world=Instance.new("WorldModel")
 model.Parent=world
 local viewport=card.Hero.MapView
 local camera=viewport:FindFirstChildOfClass("Camera") or Instance.new("Camera")
 local bounds,size=model:GetBoundingBox()
 previewCenter=bounds.Position
 previewSize=size
 camera.FieldOfView=config.PreviewFieldOfView;camera.Parent=viewport;viewport.CurrentCamera=camera
 previewCamera=camera;previewWorld=world;world.Parent=viewport
 card.Hero.Thumbnail.Visible=false;viewport.Visible=true
 card.Hero.Caption.Text="3D TRACK · FULL COURSE"
end
local function beginLoad()
 if working or not token or not shared:GetAttribute("LoadingMapReady") then return end
 working=true
 local mine=generation
 local function current()return generation==mine and activePhases[shared:GetAttribute("Phase")] end
 task.spawn(function()
  local origin=shared:GetAttribute("LoadingStart")
  points={}
  for _,components in decode(shared:GetAttribute("LoadingCameraPoints"),{}) do table.insert(points,CFrame.new(table.unpack(components))) end
  status="Loading the starting section"
  if workspace.StreamingEnabled and origin then
   local ok,err=pcall(function() player:RequestStreamAroundAsync(origin,config.StreamTimeout) end)
   if not ok then failed+=1;warn("Map start streaming: "..tostring(err)) end
  end
  if not current() then return end
  local course=workspace:FindFirstChild("PaddlePanic")
  local map=course and course:FindFirstChild("ActiveMap")
  local untilAt=os.clock()+config.StreamTimeout
  while current() and (not map or map:GetAttribute("LoadingToken")~=token) and os.clock()<untilAt do
   task.wait(.1);map=course and course:FindFirstChild("ActiveMap")
  end
  if not current() then return end
  if not map or map:GetAttribute("LoadingToken")~=token then
  failed+=1;status="Map delayed · waiting for the server"
  elseif origin then
   mapPreview()
  end
  local assets=decode(shared:GetAttribute("LoadingManifest"),{})
  total=#assets
  status="Loading required resources"
  local loadDone=false
  local loader=task.spawn(function()
   -- A fixed manifest is the denominator; never use RequestQueueSize.
   for _,id in assets do
    if not current() then return end
    local succeeded=true
    local ok,err=pcall(function()
     Content:PreloadAsync({id},function(_,result)
      if result~=Enum.AssetFetchStatus.Success then succeeded=false end
     end)
    end)
    if not current() then return end
    if not ok or not succeeded then failed+=1;if not ok then warn("Preload: "..tostring(err)) end end
    completed+=1
   end
   loadDone=true
  end)
  local deadline=os.clock()+config.PreloadTimeout
  while current() and not loadDone and os.clock()<deadline do task.wait(.05) end
  if not loadDone then task.cancel(loader) end
  if not current() then return end
  if not loadDone then failed+=1 end
  -- The server also enforces the minimum; this covers late UI initialization.
  while current() and os.clock()-shownAt<config.MinimumSeconds do task.wait(.05) end
  if not current() then return end
  status=failed>0 and "Some resources are delayed · waiting for players" or "Ready · waiting for other players"
  shared.LoadingReady:FireServer(token,failed>0 and "Degraded" or "Ready")
 end)
end
local function phaseChanged()
 local phase=shared:GetAttribute("Phase")
 local newToken=shared:GetAttribute("LoadingToken")
 if newToken~=token then
  token=newToken;generation+=1;working=false;completed=0;total=0;failed=0;points={}
  renderIntroduction()
  shownAt=os.clock()
  status="Preparing the map"
 end
 if activePhases[phase] then
  if not gui.Enabled then
   gui.Enabled=true;card.GroupTransparency=1;card.Position=UDim2.fromScale(.5,.54)
   Tween:Create(card,TweenInfo.new(.3,Enum.EasingStyle.Quad),{GroupTransparency=0,Position=UDim2.fromScale(.5,.5)}):Play()
  end
  card.Badge.Text=phase=="Revealing" and "MAP SELECTED!" or "NEXT COURSE"
  if phase=="Preparing" then status="Preparing the map and kayaks on the server" end
  if phase=="LoadFailed" then status=shared:GetAttribute("LoadingError") or "Preparation failed · returning to lobby" end
  beginLoad()
 else
  gui.Enabled=false
 end
 if phase~="Preview" then previewToken=nil end
end
for _,name in {"Phase","LoadingToken","LoadingMapReady"} do shared:GetAttributeChangedSignal(name):Connect(phaseChanged) end
Run.RenderStepped:Connect(function()
 if gui.Enabled then
  mapPreview()
  if previewWorld and previewCamera then
   local angle=math.pi/2+(os.clock()-shownAt)*config.PreviewOrbitSpeed
   local direction=Vector3.new(math.sin(angle)*.55,.85,math.cos(angle)*.55).Unit
   local rotation=CFrame.lookAt(Vector3.zero,-direction)
   local size=card.Hero.MapView.AbsoluteSize
   local tanV=math.tan(math.rad(config.PreviewFieldOfView/2))
   local tanH=tanV*math.max(.1,size.X/math.max(1,size.Y))
   local distance=1
   for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
    local corner=rotation:VectorToObjectSpace(previewSize*Vector3.new(x,y,z)*.5)
    distance=math.max(distance,corner.Z+math.abs(corner.X)/tanH,corner.Z+math.abs(corner.Y)/tanV)
   end end end
   previewCamera.CFrame=CFrame.lookAt(previewCenter+direction*distance*config.PreviewPadding,previewCenter)
  end
  card.Status.Text=status
  card.Progress.Text=total>0 and string.format("%d / %d",completed,total) or (working and "CHECKING" or "WAITING")
  card.Track.Fill.Size=UDim2.fromScale(total>0 and completed/total or 0,1)
  card.Ready.Text=string.format("Players ready %d / %d%s",shared:GetAttribute("LoadingReadyPlayers") or 0,
   shared:GetAttribute("LoadingPlayers") or 0,failed>0 and " · some resources delayed" or "")
 end
end)
Run:BindToRenderStep("PaddleIntroCamera",Enum.RenderPriority.Camera.Value+1,function()
 if shared:GetAttribute("Phase")~="Preview" then return end
 local camera=workspace.CurrentCamera
 if not camera then return end
 if #points==0 then
  for _,components in decode(shared:GetAttribute("LoadingCameraPoints"),{}) do table.insert(points,CFrame.new(table.unpack(components))) end
 end
 if #points==0 then return end
 if previewToken~=token then previewToken=token end
 local remaining=(shared:GetAttribute("PhaseUntil") or workspace:GetServerTimeNow())-workspace:GetServerTimeNow()
 local elapsed=math.clamp(config.PreviewSeconds-remaining,0,config.PreviewSeconds)
 local tourDuration=config.PreviewSeconds-config.CameraReturnSeconds
 local t=math.clamp(elapsed/tourDuration,0,1)*(#points-1)
 local index=math.min(math.floor(t)+1,#points-1)
 local cf=#points==1 and points[1] or points[index]:Lerp(points[index+1],t-(index-1))
 if remaining<config.CameraReturnSeconds then
  local character=player.Character
  local root=character and character:FindFirstChild("HumanoidRootPart")
  if root then
   local target=CFrame.lookAt(root.Position-root.CFrame.LookVector*16+Vector3.yAxis*8,root.Position)
   cf=cf:Lerp(target,1-math.clamp(remaining/config.CameraReturnSeconds,0,1))
  end
 end
 camera.CameraType=Enum.CameraType.Scriptable;camera.CFrame=cf
end)
phaseChanged()
