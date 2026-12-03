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
local gui = player.PlayerGui:WaitForChild("PaddleHUD")
local lobby = gui:WaitForChild("Lobby")
local boats = workspace:WaitForChild("PaddlePanic"):WaitForChild("Kayaks")
local keys = {[Enum.KeyCode.A]="Left",[Enum.KeyCode.D]="Right",[Enum.KeyCode.F]="Item",[Enum.KeyCode.ButtonY]="Item"}
local config = require(shared:WaitForChild("KayakConfig"))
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
 return pressed[side] or pointers[side] ~= nil
end

local function startPaddle(side)
 if isHeld("Left") and isHeld("Right") then
  table.clear(pending)
  table.clear(nextStroke)
 elseif not nextStroke[side] then
  pending[side] = os.clock() + config.PaddleChordWindow
  nextStroke[side] = pending[side] + config.PaddleHoldInterval
 end
end

input.InputBegan:Connect(function(event, processed)
 local side = keys[event.KeyCode]
 if processed or not side or pressed[side] or not canPaddle() then return end
 pressed[side] = true
 if side == "Left" or side == "Right" then
  startPaddle(side)
 else
  useItem()
 end
end)
input.InputEnded:Connect(function(event)
 local side = keys[event.KeyCode]
 if side then pressed[side] = nil end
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
 info.Position=info:GetAttribute(gui.AbsoluteSize.Y>gui.AbsoluteSize.X and "PortraitPosition" or "LandscapePosition") or info.Position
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
