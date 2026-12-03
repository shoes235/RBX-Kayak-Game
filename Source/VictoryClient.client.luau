local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local Config=require(shared:WaitForChild("VictoryConfig"))
local Emotes=require(shared:WaitForChild("VictoryEmoteData"))
local Renderer=require(shared:WaitForChild("VictoryRenderer"))
local player=Players.LocalPlayer
local hud=player.PlayerGui:WaitForChild("VictoryHUD")
local request=shared:WaitForChild("VictoryRequest")
local generation=0
local active,invitation
local lastToken
local function stop()
 generation+=1
 local state=active;active=nil
 player:SetAttribute("ViewingVictory",false)
 Run:UnbindFromRenderStep("VictoryCamera")
 hud.Skip.Visible=false;hud.Caption.Visible=false
 if state then
  for _,entry in state.renderers do entry.renderer:destroy() end;state.stage:Destroy()
  for gui,enabled in state.hudStates do if gui.Parent then gui.Enabled=enabled end end
  local camera=workspace.CurrentCamera
  if camera==state.camera then
   camera.CameraType=state.cameraType;camera.CameraSubject=state.subject;camera.FieldOfView=state.fov;camera.CFrame=state.cf
  end
 end
end
local function start(packet)
 if not Config.Enabled or type(packet)~="table" or packet.Token==lastToken or type(packet.Entries)~="table" then return end
 lastToken=packet.Token;stop();local ticket=generation
 local assets=shared:FindFirstChild("VictoryAssets")
 if not assets or assets:GetAttribute("Approved")~=true or not assets:FindFirstChild("Stage") then warn("Victory assets awaiting review");return end
 local groups={}
 local remaining=0
 local cancelled=false
 -- Build up to six avatars concurrently so a duo podium doesn't load serially.
 for _,entry in packet.Entries do
  local emote=Emotes.ById[entry.Id] or (entry.Id==Config.FallbackEmote.Id and Config.FallbackEmote)
  if not emote or not emote.IsEnabled or emote.AssetStatus~="Approved" then continue end
  local group={entry=entry,emote=emote,templates={}};table.insert(groups,group)
  for index,id in entry.UserIds do
   remaining+=1
   task.spawn(function()
    local owner=Players:GetPlayerByUserId(id)
    local h=owner and owner.Character and owner.Character:FindFirstChildOfClass("Humanoid")
    local ok,model=pcall(function() return h and Players:CreateHumanoidModelFromDescriptionAsync(h:GetAppliedDescription(),Enum.HumanoidRigType[emote.RigType or "R6"]) end)
    if ok and model then
     if cancelled or ticket~=generation then model:Destroy() else group.templates[index]=model end
    elseif not ok then warn("Victory avatar failed: "..tostring(model)) end
    remaining-=1
   end)
  end
 end
 local function discard()
  cancelled=true
  for _,group in groups do for _,model in group.templates do model:Destroy() end end
 end
 while remaining>0 and ticket==generation and workspace:GetServerTimeNow()<packet.StartAt+packet.Duration do task.wait() end
 if remaining>0 or ticket~=generation or workspace:GetServerTimeNow()>=packet.StartAt+packet.Duration then discard();return end
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 if not root then discard();return end
 local origin=CFrame.new(root.Position+Vector3.new(0,65,0))
 local stage=assets.Stage:Clone()
 for _,part in stage:GetDescendants() do if part:IsA("BasePart") then part.CollisionGroup=Config.CollisionGroup end end
 stage:PivotTo(origin);stage.Parent=workspace
 local renderers={}
 local captions={}
 for _,group in groups do
  local entry=group.entry
  local pad=stage:FindFirstChild("Podium"..entry.Rank)
  local templates={};for _,model in group.templates do table.insert(templates,model) end
  if pad and #templates==#entry.UserIds then
   local stand=pad.CFrame*CFrame.new(0,pad.Size.Y/2,0)
   local r
   if group.emote.AnimationAsset then
    r=Renderer.newAnimation(workspace,templates,shared.ShopAssets[group.emote.AnimationAsset],stand)
   else r=Renderer.new(workspace,templates,assets,stand,false) end
   r.folder:SetAttribute("Rank",entry.Rank)
   table.insert(renderers,{renderer=r,entry=entry})
   local names={}
   for _,id in entry.UserIds do local p=Players:GetPlayerByUserId(id);table.insert(names,p and p.DisplayName or tostring(id)) end
   table.insert(captions,tostring(entry.Rank).."위 "..table.concat(names," · "))
  end
 end
 discard()
 if #renderers==0 then stage:Destroy();return end
 local camera=workspace.CurrentCamera
 active={packet=packet,renderers=renderers,stage=stage,camera=camera,cameraType=camera.CameraType,subject=camera.CameraSubject,fov=camera.FieldOfView,cf=camera.CFrame}
 active.hudStates={}
 for _,name in {"PaddleHUD","RaceHUD","SessionHUD","RacePresentation"} do
  local gui=player.PlayerGui:FindFirstChild(name)
  if gui and gui:IsA("ScreenGui") then active.hudStates[gui]=gui.Enabled;gui.Enabled=false end
 end
 local state=active
 player:SetAttribute("ViewingVictory",true)
 hud.Skip.Visible=true;hud.Caption.Visible=true;hud.Caption.Text=table.concat(captions,"   |   ")
 local fixed=CFrame.lookAt(origin.Position+Config.CameraOffset,origin.Position+Config.CameraTarget)
 Run:BindToRenderStep("VictoryCamera",Enum.RenderPriority.Last.Value+50,function()
  if active~=state then return end
  camera.CameraType=Enum.CameraType.Scriptable;camera.CFrame=fixed;camera.FieldOfView=48
 end)
end
hud.Skip.Activated:Connect(stop)
hud.Invite.Accept.Activated:Connect(function() if invitation then request:FireServer("Accept",invitation.Token) end;invitation=nil;hud.Invite.Visible=false end)
hud.Invite.Decline.Activated:Connect(function() if invitation then request:FireServer("Decline",invitation.Token) end;invitation=nil;hud.Invite.Visible=false end)
shared.VictoryEvent.OnClientEvent:Connect(function(action,packet)
 if action=="Start" then task.spawn(start,packet)
 elseif action=="Stop" then stop();invitation=nil;hud.Invite.Visible=false
 elseif action=="Invite" then invitation=packet;hud.Invite.Message.Text=packet.Owner.." 님과 "..Emotes.ById[packet.Id].DisplayName.." 연출에 참여할까요?";hud.Invite.Visible=true end
end)
player.CharacterRemoving:Connect(stop)
shared:GetAttributeChangedSignal("Phase"):Connect(function() if shared:GetAttribute("Phase")~="Results" then stop();hud.Invite.Visible=false;invitation=nil end end)
Run.PreSimulation:Connect(function()
 if invitation and workspace:GetServerTimeNow()>invitation.Expires then invitation=nil;hud.Invite.Visible=false end
 if not active then return end
 local t=workspace:GetServerTimeNow()-active.packet.StartAt
 if t>=active.packet.Duration then stop();return end
 local ok,err=pcall(function() for _,item in active.renderers do item.renderer:update(item.entry.Id,math.clamp(t,0,item.entry.Duration)) end end)
 if not ok then warn("Victory sequence failed: "..tostring(err));stop() end
end)
local encoded=shared:GetAttribute("VictoryPresentation")
if encoded then local ok,p=pcall(Http.JSONDecode,Http,encoded);if ok then task.spawn(start,p) end end
