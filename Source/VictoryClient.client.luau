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
 Run:UnbindFromRenderStep("VictoryCamera")
 hud.Skip.Visible=false;hud.Caption.Visible=false
 if state then
  state.renderer:destroy();state.stage:Destroy()
  local camera=workspace.CurrentCamera
  if camera==state.camera then
   camera.CameraType=state.cameraType;camera.CameraSubject=state.subject;camera.FieldOfView=state.fov;camera.CFrame=state.cf
  end
 end
end
local function start(packet)
 if not Config.Enabled or type(packet)~="table" or packet.Token==lastToken then return end
 local emote=Emotes.ById[packet.Id]
 if not emote or not emote.IsEnabled or emote.AssetStatus~="Approved" then return end
 lastToken=packet.Token;stop();local ticket=generation
 local assets=shared:FindFirstChild("VictoryAssets")
 if not assets or assets:GetAttribute("Approved")~=true then warn("Victory assets awaiting review");return end
 local templates={}
 for _,id in packet.UserIds do
  local owner=Players:GetPlayerByUserId(id)
  local h=owner and owner.Character and owner.Character:FindFirstChildOfClass("Humanoid")
  if not h then for _,m in templates do m:Destroy() end;return end
  local ok,model=pcall(function() return Players:CreateHumanoidModelFromDescriptionAsync(h:GetAppliedDescription(),Enum.HumanoidRigType.R6) end)
  if not ok then warn("Victory avatar failed: "..tostring(model));for _,m in templates do m:Destroy() end;return end
  table.insert(templates,model)
  if ticket~=generation then for _,m in templates do m:Destroy() end;return end
 end
 local remaining=packet.StartAt+packet.Duration-workspace:GetServerTimeNow()
 if remaining<=0 then for _,m in templates do m:Destroy() end;return end
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 if not root then for _,m in templates do m:Destroy() end;return end
 -- Local stage stays within the viewer's simulation area. Race objects are never touched.
 local origin=CFrame.new(root.Position+Vector3.new(0,65,0))
 local stage=assets.Stage:Clone()
 for _,part in stage:GetDescendants() do if part:IsA("BasePart") then part.CollisionGroup=Config.CollisionGroup end end
 stage:PivotTo(origin);stage.Parent=workspace
 local renderer=Renderer.new(workspace,templates,assets,origin*CFrame.new(0,3.2,0),false)
 for _,m in templates do m:Destroy() end
 local camera=workspace.CurrentCamera
 active={packet=packet,renderer=renderer,stage=stage,camera=camera,cameraType=camera.CameraType,subject=camera.CameraSubject,fov=camera.FieldOfView,cf=camera.CFrame}
 local state=active
 hud.Skip.Visible=true;hud.Caption.Visible=true;hud.Caption.Text=emote.DisplayName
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
 local ok,err=pcall(function() active.renderer:update(active.packet.Id,math.max(t,0)) end)
 if not ok then warn("Victory sequence failed: "..tostring(err));stop() end
end)
local encoded=shared:GetAttribute("VictoryPresentation")
if encoded then local ok,p=pcall(Http.JSONDecode,Http,encoded);if ok then task.spawn(start,p) end end
