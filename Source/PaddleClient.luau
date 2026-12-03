local player = game.Players.LocalPlayer
local guiService = game:GetService("GuiService")
local defaultTouch=guiService.TouchControlsEnabled
local driving=false
local StarterGui=game:GetService("StarterGui")
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health,false)
local input = game:GetService("UserInputService")
local run = game:GetService("RunService")
local shared = game.ReplicatedStorage:WaitForChild("PaddlePanic")
local action = shared:WaitForChild("Action")
local lighting = game:GetService("Lighting")
local gui = player.PlayerGui:WaitForChild("PaddleHUD")
local lobby = gui:WaitForChild("Lobby")
local boats = workspace:WaitForChild("PaddlePanic"):WaitForChild("Kayaks")
local keys = {[Enum.KeyCode.A]="Left",[Enum.KeyCode.D]="Right",[Enum.KeyCode.Q]="Left",[Enum.KeyCode.E]="Right",[Enum.KeyCode.F]="Item",[Enum.KeyCode.ButtonY]="Item"}
local config = require(shared:WaitForChild("KayakConfig"))
local raceOcclusion = {active=false, lobbyState={}}
local lobbyViewPhases={Lobby=true,WaitingForPlayers=true,Intermission=true,ModeVote=true,MapVote=true,Revealing=true}
local marinaCamera,marinaPreset
local marinaEffects={}
local function clearMarinaLook()
 for _,effect in marinaEffects do effect:Destroy() end
 table.clear(marinaEffects)
end
local function updateMarinaLook()
 local camera=workspace.CurrentCamera
 local preset
 if camera and lobbyViewPhases[shared:GetAttribute("Phase") or "Lobby"] and not player:GetAttribute("Boat") and not player:GetAttribute("Spectating") then
  local worldLobby=workspace:FindFirstChild("PaddleLobby")
  local deck=worldLobby and worldLobby:FindFirstChild("Deck")
  local festival=worldLobby and worldLobby:FindFirstChild("MarinaFestival")
  if deck and festival then
   local offset=deck.CFrame:PointToObjectSpace(camera.CFrame.Position)
   -- Allow the normal third-person camera boom outside the deck and above a rider.
   if math.abs(offset.X)<=deck.Size.X/2+32 and math.abs(offset.Z)<=deck.Size.Z/2+32 and offset.Y>=-5 and offset.Y<=80 then
    preset=festival:FindFirstChild("CameraLook")
   end
  end
 end
 if marinaCamera==camera and marinaPreset==preset then return end
 clearMarinaLook()
 marinaCamera,marinaPreset=camera,preset
 if preset then
  for _,source in preset:GetChildren() do
   if source:IsA("PostEffect") then
    local effect=source:Clone();effect.Parent=camera;table.insert(marinaEffects,effect)
   end
  end
 end
end

shared:GetAttributeChangedSignal("Phase"):Connect(updateMarinaLook)
player:GetAttributeChangedSignal("Spectating"):Connect(updateMarinaLook)
player:GetAttributeChangedSignal("Boat"):Connect(updateMarinaLook)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(updateMarinaLook)
script.Destroying:Connect(clearMarinaLook)

local function setRaceOcclusion(active)
 if raceOcclusion.active==active then return end
 raceOcclusion.active=active
 if active then
  raceOcclusion.atmosphere=lighting:FindFirstChildOfClass("Atmosphere")
  if raceOcclusion.atmosphere then raceOcclusion.atmosphere.Parent=nil end
  local worldLobby=workspace:FindFirstChild("PaddleLobby")
  if worldLobby then
   for _,object in worldLobby:GetDescendants() do
    if object:IsA("BasePart") then
     raceOcclusion.lobbyState[object]=object.LocalTransparencyModifier
     object.LocalTransparencyModifier=1
    end
   end
  end
 else
  if raceOcclusion.atmosphere then
   raceOcclusion.atmosphere.Parent=lighting
   raceOcclusion.atmosphere=nil
  end
  for object,value in raceOcclusion.lobbyState do
   if object.Parent then object.LocalTransparencyModifier=value end
  end
  table.clear(raceOcclusion.lobbyState)
 end
end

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

local function canPaddle()
 if player:GetAttribute("Spectating") then return false end
 local state=player:GetAttribute("PaddleState")
 return state=="Seated" or state=="Paddling"
end
local function useItem()
 if shared:GetAttribute("Phase")~="Playing" or not canPaddle() then return end
 local boat=boats:FindFirstChild(player:GetAttribute("Boat") or "")
 if boat and boat:GetAttribute("RaceStatus")=="Racing" and boat:GetAttribute("Item")
  and workspace:GetServerTimeNow()>=(boat:GetAttribute("ItemReadyAt") or 0) then
  action:FireServer("Item")
 end
end
local paddleSides = {"Left","Right"}
local pressed = {}
local pointers = {}
local pending = {}
local nextStroke = {}
local nextBalance=0
local coopConfig=require(shared:WaitForChild("CoopConfig"))

local function isHeld(side)
 for key in pressed do if keys[key]==side then return true end end
 return pointers[side] ~= nil
end

local function startPaddle(side)
 if isHeld("Left") and isHeld("Right") then
  table.clear(pending)
  table.clear(nextStroke)
 elseif not nextStroke[side] then
  pending[side] = pending[side] or os.clock() + config.PaddleChordWindow
  nextStroke[side] = pending[side] + config.PaddleHoldInterval
 end
end

input.InputBegan:Connect(function(event, processed)
 local side = keys[event.KeyCode]
 if processed or not side or pressed[event.KeyCode] or not canPaddle() then return end
 pressed[event.KeyCode] = true
 if side == "Left" or side == "Right" then
  startPaddle(side)
 else
  useItem()
 end
end)
input.InputEnded:Connect(function(event)
 local side = keys[event.KeyCode]
 if side then pressed[event.KeyCode] = nil end
 for _,paddle in paddleSides do
  local pointer = pointers[paddle]
  if pointer == event or (pointer and pointer.UserInputType == Enum.UserInputType.MouseButton1
   and event.UserInputType == Enum.UserInputType.MouseButton1) then
   pointers[paddle] = nil
  end
  if not isHeld(paddle) then nextStroke[paddle] = nil end
 end
 for _,paddle in paddleSides do
  if isHeld(paddle) and not isHeld(paddle == "Left" and "Right" or "Left") then startPaddle(paddle) end
 end
end)
input.WindowFocusReleased:Connect(function()
 table.clear(pressed)
 table.clear(pointers)
 table.clear(pending)
 table.clear(nextStroke)
end)
for _,side in paddleSides do
 gui[side].InputBegan:Connect(function(event)
  if canPaddle() and not pointers[side] and (event.UserInputType == Enum.UserInputType.Touch or event.UserInputType == Enum.UserInputType.MouseButton1) then
   pointers[side] = event
   startPaddle(side)
  end
 end)
end
run.Heartbeat:Connect(function()
 if shared:GetAttribute("Phase") ~= "Playing" or not canPaddle() then
  table.clear(pending)
  table.clear(pressed)
  table.clear(pointers)
  table.clear(nextStroke)
  return
 end
 local now = os.clock()
 if isHeld("Left") and isHeld("Right") then
  if now>=nextBalance then action:FireServer("Balance"); nextBalance=now+coopConfig.BalanceInterval end
  return
 end
 for _,side in paddleSides do
  if pending[side] and now >= pending[side] then
   pending[side] = nil
   action:FireServer(side)
  elseif nextStroke[side] and now >= nextStroke[side] then
   action:FireServer(side)
   nextStroke[side] = now + config.PaddleHoldInterval
  end
 end
end)
local info=gui:WaitForChild("RoundInfo")
lobby.Visible=false
info.AFK.Activated:Connect(function() action:FireServer("AFK") end)
gui.Item.Activated:Connect(useItem)

local function followSubject(camera, subject)
 if not camera or not subject then return end
 if camera.CameraType~=Enum.CameraType.Custom then camera.CameraType=Enum.CameraType.Custom end
 if camera.CameraSubject~=subject then camera.CameraSubject=subject end
end
local spectatorCamera=require(script.Parent:WaitForChild("PaddleSpectatorCamera")).new(player,shared,gui,boats)
local hudView=require(script.Parent:WaitForChild("PaddleHUDView")).new(gui,player.PlayerGui:WaitForChild("RaceHUD"))
run:BindToRenderStep("PaddleCamera",Enum.RenderPriority.Camera.Value-1,function(dt)
 local model = boats:FindFirstChild(player:GetAttribute("Boat") or "")
 local hull = model and model:FindFirstChild("Hull")
 if model and model:GetAttribute("RaceStatus")~="Racing" then hull=nil end
 local camera = workspace.CurrentCamera
 local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
 local introCamera=shared:GetAttribute("Phase")=="Preview"
 local spectating=not introCamera and spectatorCamera:update(dt)
 local seated=hull~=nil and canPaddle()
 if driving~=(seated or spectating) then
  driving=seated or spectating
  guiService.TouchControlsEnabled=defaultTouch and not driving
 end
 local phase=shared:GetAttribute("Phase") or "Lobby"
 setRaceOcclusion(phase=="Starting" or phase=="Playing")
 setRaceVisualMask(phase=="Starting" or phase=="Playing")
 local countdown=math.max(0,math.ceil((shared:GetAttribute("PhaseUntil") or 0)-workspace:GetServerTimeNow()))
 local result=player:GetAttribute("Result")
 info.Visible=not hull or phase=="Results"
 info.AFK.Visible=not hull
 local away=player:GetAttribute("AFK")==true
 info.AFK.Text=away and "Away · On" or "Away · Off"
 info.AFK.BackgroundColor3=away and Color3.fromHex("FFD447") or Color3.fromHex("43C6E8")
 info.Status.Text=(shared:GetAttribute("MapName") and shared:GetAttribute("MapName").." · " or "")..phase..(countdown>0 and " · "..countdown.."s" or "")

 if info:FindFirstChild("LobbyTimer") then
  local waiting=phase=="Intermission"
  info.LobbyTimer.Visible=waiting
  if waiting then
   info.Status.Text="Next race"
   info.LobbyTimer.Text=string.format("%02d:%02d",math.floor(countdown/60),countdown%60)
  end
 end
 info.Results.Visible=result~=nil
 info.Results.Text=result or ""
 info.Size=UDim2.new(.85,0,0,result and 150 or 40)
 info.Position=info:GetAttribute((gui.AbsoluteSize.Y>gui.AbsoluteSize.X or gui.AbsoluteSize.X<740) and "PortraitPosition" or "LandscapePosition") or info.Position
 if phase=="Results" or spectating then hull=nil;seated=false end
 hudView:update(model,hull,seated,phase,dt,{Left=isHeld("Left"),Right=isHeld("Right")})
 if spectating then
  info.Visible=false
  info.AFK.Visible=false
  return
 end
 if not introCamera then followSubject(camera,humanoid) end
end)

local function syncCharacterState()
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if not humanoid then return end
 local state=player:GetAttribute("PaddleState")
 humanoid.EvaluateStateMachine=state~="Ragdoll"
 if state=="Ragdoll" then humanoid:ChangeState(Enum.HumanoidStateType.Physics) end
end
player:GetAttributeChangedSignal("PaddleState"):Connect(syncCharacterState)
player.CharacterAdded:Connect(function(character)
 character:WaitForChild("Humanoid")
 syncCharacterState()
end)
syncCharacterState()
local nextPromptUpdate=0
run.Heartbeat:Connect(function()
 if os.clock()<nextPromptUpdate then return end
 nextPromptUpdate=os.clock()+.1
 updateMarinaLook()
 local state=player:GetAttribute("PaddleState")
 for _,boat in boats:GetChildren() do
  local allowed=shared:GetAttribute("Phase")=="Playing" and boat.Name==player:GetAttribute("Boat") and (state=="Swimming" or state=="OnLand")
  local capsized=boat:GetAttribute("Capsized")==true
  local hull=boat:FindFirstChild("Hull")
  if hull and hull:FindFirstChild("RescuePrompt") then
   hull.RescuePrompt.Enabled=boat:GetAttribute("RescueAvailable")==true and boat.Name==player:GetAttribute("Boat") and canPaddle() and not capsized and shared:GetAttribute("Phase")=="Playing"
  end
  if hull and hull:FindFirstChild("FlipPrompt") then hull.FlipPrompt.Enabled=allowed and capsized end
  for i=1,2 do
   local seat=boat:FindFirstChild("Seat"..i)
   if seat and seat:FindFirstChild("BoardPrompt") then
    seat.BoardPrompt.Enabled=allowed and not capsized and seat.Occupant==nil
   end
  end
 end
end)
