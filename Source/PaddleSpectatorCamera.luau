local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Actions = game:GetService("ContextActionService")
local SpectatorCamera = {}
SpectatorCamera.__index = SpectatorCamera

function SpectatorCamera.new(player, shared, gui, boats)
 local self = setmetatable({player=player, shared=shared, gui=gui, boats=boats,
  config=require(shared:WaitForChild("SpectatorConfig")), panel=gui:WaitForChild("Spectator"),
  catalog=shared:WaitForChild("SpectatorTeams"), active=false}, SpectatorCamera)
 self.raycast = RaycastParams.new()
 self.raycast.FilterType = Enum.RaycastFilterType.Exclude
 self.raycast.IgnoreWater = true
 self.raycast.RespectCanCollide = true
 self:resetOrbit()
 local function request(action) shared.Action:FireServer(action) end
 self.panel.Previous.Activated:Connect(function() request("SpectatePrevious") end)
 self.panel.Next.Activated:Connect(function() request("SpectateNext") end)
 self.panel.Exit.Activated:Connect(function() request("SpectateExit") end)
 self.enter = gui.RoundInfo:FindFirstChild("Spectate") or gui:WaitForChild("Spectate")
 self.enter.Activated:Connect(function() request("Spectate") end)
 Input.InputBegan:Connect(function(event, processed)
  if processed or not self.active then return end
  if event.UserInputType==Enum.UserInputType.Touch then self.touch=event end
 end)
 Input.InputChanged:Connect(function(event, processed)
  if not self.active or processed then return end
  if event.UserInputType==Enum.UserInputType.MouseWheel then
   self:zoom(-event.Position.Z*self.config.ZoomStep)
  elseif event.UserInputType==Enum.UserInputType.MouseMovement or (event==self.touch and not self.pinching) then
   self.orbit-=event.Delta.X*self.config.RotationSensitivity
   self.pitch=math.clamp(self.pitch+event.Delta.Y*self.config.RotationSensitivity,self.config.MinPitch,self.config.MaxPitch)
  end
 end)
 Input.InputEnded:Connect(function(event) if event==self.touch then self.touch=nil end end)
 Input.TouchPinch:Connect(function(_, scale, _, state, processed)
  if not self.active or processed then return end
  if state==Enum.UserInputState.Begin then self.pinching=true;self.pinchDistance=self.distance end
  if self.pinching and scale>0 then
   self.distance=math.clamp(self.pinchDistance/scale,self.config.MinDistance,self.config.MaxDistance)
  end
  if state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then self.pinching=false;self.touch=nil end
 end)
 Input.WindowFocusReleased:Connect(function() self.touch=nil;self.pinching=false end)
 return self
end

function SpectatorCamera:resetOrbit()
 self.distance=self.config.Distance
 self.pitch=self.config.Pitch
 self.orbit=0
 self.touch=nil
 self.pinching=false
 self.target=nil
 self.position=nil
 self.look=nil
 self.heading=nil
end

function SpectatorCamera:zoom(delta)
 self.distance=math.clamp(self.distance+delta,self.config.MinDistance,self.config.MaxDistance)
end

function SpectatorCamera:update(dt)
 local phase=self.shared:GetAttribute("Phase")
 local enabled=self.player:GetAttribute("Spectating")==true and phase~="Results" and phase~="Resetting" and phase~="Preparing"
 local boat=self.boats:FindFirstChild(self.player:GetAttribute("Boat") or "")
 self.enter.Visible=not enabled and phase=="Playing" and self.catalog:FindFirstChildWhichIsA("StringValue")~=nil
  and (not boat or boat:GetAttribute("RaceStatus")~="Racing")
 self.panel.Visible=enabled
 local camera=workspace.CurrentCamera
 if enabled~=self.active then
  self.active=enabled
  self:resetOrbit()
  if enabled then
   Actions:BindActionAtPriority("SpectatorMovement",function(_,state,event)
    if state==Enum.UserInputState.Begin then
     if event.KeyCode==Enum.KeyCode.A or event.KeyCode==Enum.KeyCode.Left then self.shared.Action:FireServer("SpectatePrevious")
     elseif event.KeyCode==Enum.KeyCode.D or event.KeyCode==Enum.KeyCode.Right then self.shared.Action:FireServer("SpectateNext") end
    end
    return Enum.ContextActionResult.Sink
   end,false,Enum.ContextActionPriority.High.Value,Enum.KeyCode.A,Enum.KeyCode.D,Enum.KeyCode.Left,Enum.KeyCode.Right,table.unpack(Enum.PlayerActions:GetEnumItems()))
   self.player:Move(Vector3.zero)
  else
   Actions:UnbindAction("SpectatorMovement")
   if camera then
    camera.CameraType=Enum.CameraType.Custom
    camera.CameraSubject=self.player.Character and self.player.Character:FindFirstChildOfClass("Humanoid")
   end
  end
 end
 if not enabled or not camera then return false end
 camera.CameraType=Enum.CameraType.Scriptable
 local id=self.player:GetAttribute("SpectateBoat")
 local entry=id and self.catalog:FindFirstChild(id)
 local model=entry and self.boats:FindFirstChild(id)
 local hull=model and model:FindFirstChild("Hull")
 if model and model:GetAttribute("RaceStatus")~="Racing" then hull=nil end
 if self.target~=hull then
  self.target=hull
  self.position=nil
  self.look=nil
  self.heading=nil
  local excluded={}
  if model then table.insert(excluded,model) end
  for _,p in Players:GetPlayers() do if p.Character then table.insert(excluded,p.Character) end end
  self.raycast.FilterDescendantsInstances=excluded
 end
 local count=#self.catalog:GetChildren()
 self.panel.Previous.Active=count>1
 self.panel.Next.Active=count>1
 self.panel.Team.Text=entry and entry.Value or "No racing teams · Lobby view"
 self.panel.Progress.Text=entry and string.format("#%d  ·  Checkpoints %d / %d",entry:GetAttribute("Rank") or 1,entry:GetAttribute("Checkpoint") or 0,entry:GetAttribute("CheckpointCount") or 0) or "Waiting for the next race"
 local focus,desired
 if hull then
  local forward=hull.AssemblyLinearVelocity*Vector3.new(1,0,1)
  if forward.Magnitude<self.config.HeadingSpeedThreshold then forward=hull.CFrame.LookVector*Vector3.new(1,0,1) end
  if forward.Magnitude>.01 then
   local angle=math.atan2(-forward.X,-forward.Z)
   local delta=self.heading and math.atan2(math.sin(angle-self.heading),math.cos(angle-self.heading)) or 0
   self.heading=self.heading and self.heading+delta*(1-math.exp(-self.config.HeadingSharpness*dt)) or angle
  end
  focus=hull.Position+Vector3.yAxis*self.config.FocusHeight
  desired=focus+CFrame.Angles(0,(self.heading or 0)+self.orbit,0):VectorToWorldSpace(Vector3.new(0,math.sin(self.pitch)*self.distance,math.cos(self.pitch)*self.distance))
 else
  local deck=workspace.PaddleLobby:FindFirstChild("Deck")
  focus=deck and deck.Position or self.config.LobbyFocus
  desired=focus+self.config.LobbyOffset
 end
 local alpha=1-math.exp(-self.config.PositionSharpness*dt)
 self.look=self.look and self.look:Lerp(focus,alpha) or focus
 self.position=self.position and self.position:Lerp(desired,alpha) or desired
 -- Test the interpolated camera position too, so smoothing cannot move through a wall.
 local offset=self.position-self.look
 local hit=workspace:Raycast(self.look,offset,self.raycast)
 local position=self.position
 if hit and offset.Magnitude>.01 then
  position=self.look+offset.Unit*math.max(.1,hit.Distance-self.config.CollisionPadding)
  self.position=position
 end
 camera.CFrame=CFrame.lookAt(position,self.look,Vector3.yAxis)
 camera.Focus=CFrame.new(self.look)
 return true
end

return SpectatorCamera
