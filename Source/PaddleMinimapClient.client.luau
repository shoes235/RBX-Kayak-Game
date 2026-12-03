local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local player=Players.LocalPlayer
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local config=require(shared:WaitForChild("MinimapConfig"))
local hudConfig=require(shared:WaitForChild("HUDConfig"))
local remote=shared:WaitForChild("RaceHUDSnapshot")
local gui=player.PlayerGui:WaitForChild("RaceHUD")
local panel=gui:WaitForChild("Panel")
local map=panel.Map
local info=panel.Info
local ranking=panel.Ranking
local rows={}
local templates=gui.Templates
local pools={segments={},gates={},markers={},rows={}}
local markers,teams,positions={},{},{}
local course,revision,phase,deadline,lastRank,pulse
local dirty=true
local compactLayout
panel.Visible=false

local function acquire(pool,template,parent)
 local object=table.remove(pool) or template:Clone()
 object.Parent=parent
 object.Visible=true
 return object
end
local function recycleChildren(parent,pool)
 for _,object in parent:GetChildren() do
  if object:IsA("GuiObject") then object.Visible=false;object.Parent=templates;table.insert(pool,object) end
 end
end
local function reset()
 recycleChildren(map.Route,pools.segments)
 recycleChildren(map.Gates,pools.gates)
 for _,entry in markers do entry.object.Visible=false;entry.object.Parent=templates;table.insert(pools.markers,entry.object) end
 for _,row in rows do if row.tween then row.tween:Cancel() end row.object.Visible=false;row.object.Parent=templates;table.insert(pools.rows,row.object) end
 table.clear(rows)
 ranking.Own.Text=""
 table.clear(markers);table.clear(positions);table.clear(teams)
 course=nil;lastRank=nil
 if pulse then pulse:Cancel();pulse=nil end
 info.Rank.Pulse.Scale=1
end

-- Fixed north-up X/Z projection with a uniform scale (no aspect-ratio distortion).
local function project(position)
 local size=map.AbsoluteSize/panel.ResponsiveScale.Scale
 local extent=course.high-course.low
 local usable=size-Vector2.one*config.MapInset*2
 local scale=math.min(usable.X/extent.X,usable.Y/extent.Y)
 local margin=(size-extent*scale)/2
 return margin+(Vector2.new(position.X,position.Z)-course.low)*scale
end

local function drawCourse()
 recycleChildren(map.Route,pools.segments)
 recycleChildren(map.Gates,pools.gates)
 if not course then return end
 for i=2,#course.points do
  local a,b=project(course.points[i-1]),project(course.points[i])
  local line=acquire(pools.segments,templates.RouteSegment,map.Route)
  line.Position=UDim2.fromOffset((a.X+b.X)/2,(a.Y+b.Y)/2)
  line.Size=UDim2.fromOffset(math.max(2,(b-a).Magnitude+1),templates.RouteSegment.Size.Y.Offset)
  line.Rotation=math.deg(math.atan2(b.Y-a.Y,b.X-a.X))
 end
 for i,p in course.gates do
  local gate=acquire(pools.gates,templates.Gate,map.Gates)
  gate.Name="Checkpoint"..i;gate:SetAttribute("Index",i)
  gate.Position=UDim2.fromOffset(project(p).X,project(p).Y)
 end
 -- Start/finish have distinct authored templates and persist across rounds.
 for _,spec in {{"Start",course.start},{"Finish",course.gates[#course.gates]}} do
  local object=map:FindFirstChild(spec[1])
  if not object then object=templates[spec[1]]:Clone();object.Parent=map end
  local p=project(spec[2]);object.Position=UDim2.fromOffset(p.X,p.Y);object.Visible=true
 end
end

remote.OnClientEvent:Connect(function(packet)
 if revision~=packet.revision then reset();revision=packet.revision end
 phase,deadline=packet.phase,packet.deadline
 if packet.course then course=packet.course;drawCourse() end
 if packet.teams then teams=packet.teams;dirty=true end
 local now=os.clock()
 for id,cf in packet.positions do
  local old=positions[id]
  local displayed=old and old.displayed or cf
  if (displayed.Position-cf.Position).Magnitude>config.TeleportDistance then displayed=cf end
  positions[id]={from=displayed,target=cf,displayed=displayed,at=now}
 end
 if not course then
  if map:FindFirstChild("Start") then map.Start.Visible=false;map.Finish.Visible=false end
 end
end)

local function refresh()
 local ownId=player:GetAttribute("Boat")
 local own,leader
 for _,team in teams do
  if team.id==ownId then own=team end
  if not leader and team.status~="DNF" then leader=team end
 end
 local active={}
 for index,team in teams do
  active[team.id]=true
  local entry=markers[team.id]
  if not entry then
   entry={object=acquire(pools.markers,templates.TeamMarker,map.Markers)}
   markers[team.id]=entry;entry.object.Name=team.id
  end
  local object=entry.object
  local color=templates.TeamMarker:GetAttribute(team.id==ownId and "OwnColor" or team.status=="DNF" and "DNFColor" or "OtherColor")
  object.Arrow.TextColor3=color
  for _,part in object.Arrow:GetChildren() do if part:IsA("Frame") then part.BackgroundColor3=color end end
  object.Crown.Visible=false
  object.Place.Text=team.status=="DNF" and "DNF" or tostring(team.rank)
  object.Place.TextColor3=color
  object:SetAttribute("Rank",team.rank);object:SetAttribute("Status",team.status)
  local row=rows[team.id]
  if not row then
   row={object=acquire(pools.rows,templates.RankRow,ranking.List)}
   row.object.Name=team.id;rows[team.id]=row
   row.object.Position=UDim2.fromOffset(0,(index-1)*templates.RankRow.Size.Y.Offset)
  end
  row.object.Place.Text=tostring(team.rank)
  row.object.Team.Text=team.name
  row.object.Status.Text=team.status=="Finished" and "FINISH" or team.status=="DNF" and "DNF" or ""
  row.object.Team.TextColor3=color;row.object.Place.TextColor3=color
  row.object.BackgroundColor3=templates.TeamMarker:GetAttribute("OwnColor")
  row.object.BackgroundTransparency=team.id==ownId and .82 or 1
  if row.index and row.index~=index then
   if row.tween then row.tween:Cancel() end
   row.tween=TweenService:Create(row.object,TweenInfo.new(config.RankPulseSeconds),{Position=UDim2.fromOffset(0,(index-1)*templates.RankRow.Size.Y.Offset)})
   row.tween:Play()
  end
  row.index=index
 end
 for id,entry in markers do
  if not active[id] then
   entry.object.Visible=false;entry.object.Parent=templates;table.insert(pools.markers,entry.object);markers[id]=nil;positions[id]=nil
   local row=rows[id]
   if row then if row.tween then row.tween:Cancel() end row.object.Visible=false;row.object.Parent=templates;table.insert(pools.rows,row.object);rows[id]=nil end
  end
 end
 ranking.List.CanvasSize=UDim2.fromOffset(0,#teams*templates.RankRow.Size.Y.Offset)
 panel.MapName.Text=course and course.name or "RACE MAP"
 ranking.Own.Text=own and string.format("#%d  YOU  |  CP %d/%d  |  %d%%",own.rank,own.checkpoint,own.checkpointCount,own.progress) or "SPECTATING"
 for _,gate in map.Gates:GetChildren() do
  local nextGate=own and own.status=="Racing" and gate:GetAttribute("Index")==own.checkpoint+1
  gate.TextColor3=nextGate and templates.Gate:GetAttribute("NextColor") or templates.Gate.TextColor3
  gate.Text=nextGate and "o" or "."
 end
end

local nextUI=0
RunService.RenderStepped:Connect(function()
 local now=os.clock()
 local visible=shared:GetAttribute("Phase")=="Playing" and phase=="Playing" and course~=nil
  and (player:GetAttribute("Boat")~=nil or (player:GetAttribute("Spectating")==true and player:GetAttribute("SpectateBoat")~=nil))
 panel.Visible=visible
 gui.Timer.Visible=visible
 if not visible then return end
 local viewport=gui.AbsoluteSize
 local compact=viewport.Y<hudConfig.CompactHeight
 if compact~=compactLayout then
  compactLayout=compact
  for _,object in {panel,panel.MapCard,panel.Map,ranking,ranking.List,ranking.Own} do
   local mode=compact and "Compact" or "Full"
   local size=object:GetAttribute(mode.."Size")
   local position=object:GetAttribute(mode.."Position")
   if size then object.Size=size end
   if position then object.Position=position end
  end
  drawCourse()
 end
 local portrait=viewport.Y>viewport.X
 panel.Position=portrait and panel:GetAttribute("PortraitPosition") or panel:GetAttribute("FullPosition")
 local maxHeight=viewport.Y*config.PanelMaxHeightFraction
 local hud=player.PlayerGui:FindFirstChild("PaddleHUD")
 local spectator=hud and hud:FindFirstChild("Spectator")
 if hud and hud.Right.Visible then
  maxHeight=math.min(maxHeight,math.max(1,hud.Right.AbsolutePosition.Y-panel.AbsolutePosition.Y-12))
 end
 if spectator and spectator.Visible then
  maxHeight=math.min(maxHeight,math.max(1,spectator.AbsolutePosition.Y-panel.AbsolutePosition.Y-8))
 end
 local scale=math.min(1,viewport.X*(portrait and config.PortraitWidthFraction or config.PanelMaxWidthFraction)/panel.Size.X.Offset,maxHeight/panel.Size.Y.Offset)
 if game:GetService("UserInputService").TouchEnabled then scale*=hudConfig.MobileInfoScale end
 if math.abs(panel.ResponsiveScale.Scale-scale)>.001 then panel.ResponsiveScale.Scale=scale;drawCourse() end
 if dirty or now>=nextUI then
  dirty=false;nextUI=now+config.UIInterval;refresh()
  local seconds=math.max(0,math.ceil((deadline or 0)-workspace:GetServerTimeNow()))
  gui.Timer.Value.Text=string.format("%02d:%02d",seconds//60,seconds%60)
  gui.Timer.Value.TextColor3=gui.Timer:GetAttribute(seconds<=hudConfig.LowTimeSeconds and "UrgentColor" or "NormalColor")
 end
 for id,entry in markers do
  local sample=positions[id]
  entry.object.Visible=sample~=nil
  if sample then
   local cf=sample.from:Lerp(sample.target,math.clamp((now-sample.at)/config.InterpolationSeconds,0,1))
   sample.displayed=cf
   local p=project(cf.Position)
   entry.object.Position=UDim2.fromOffset(p.X,p.Y)
   entry.object.Arrow.Rotation=math.deg(math.atan2(cf.LookVector.X,-cf.LookVector.Z))
  end
 end
end)
map:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if course then drawCourse() end end)
remote:FireServer()
