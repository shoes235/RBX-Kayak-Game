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
local keys = {[Enum.KeyCode.A]="Left",[Enum.KeyCode.D]="Right",[Enum.KeyCode.F]="Item"}
local config = require(shared:WaitForChild("KayakConfig"))
local function canPaddle()
 if player:GetAttribute("Spectating") then return false end
 local state=player:GetAttribute("PaddleState")
 return state=="Seated" or state=="Paddling"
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
  action:FireServer(side)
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
gui.Item.Activated:Connect(function() action:FireServer("Item") end)
local itemNames={}
for _,item in require(shared.ItemConfig).Items do itemNames[item.Id]=item.Name end

local function followSubject(camera, subject)
 if not camera or not subject then return end
 if camera.CameraType~=Enum.CameraType.Custom then camera.CameraType=Enum.CameraType.Custom end
 if camera.CameraSubject~=subject then camera.CameraSubject=subject end
end
local lastUpdate = 0
run:BindToRenderStep("PaddleCamera",Enum.RenderPriority.Camera.Value-1,function()
 local model = boats:FindFirstChild(player:GetAttribute("Boat") or "")
 local hull = model and model:FindFirstChild("Hull")
 local camera = workspace.CurrentCamera
 local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
 local seated=hull~=nil and canPaddle()
 if driving~=seated then
  driving=seated
  guiService.TouchControlsEnabled=defaultTouch and not driving
 end
 local phase=shared:GetAttribute("Phase") or "Lobby"
 local countdown=math.max(0,math.ceil((shared:GetAttribute("PhaseUntil") or 0)-workspace:GetServerTimeNow()))
 local result=player:GetAttribute("Result")
 info.Visible=not hull or phase=="Results"
 info.AFK.Visible=not hull
 info.AFK.Text=player:GetAttribute("AFK") and "AFK · ON" or "AFK · OFF"
 info.Status.Text=(shared:GetAttribute("MapName") and shared:GetAttribute("MapName").." · " or "")..phase..(countdown>0 and " · "..countdown.."s" or "")
  .." | Coins "..tostring(player:GetAttribute("Coins") or "--").." | "..(player:GetAttribute("DataStatus") or "Loading")
 info.Results.Visible=result~=nil
 info.Results.Text=result or ""
 info.Size=UDim2.new(.85,0,0,result and 150 or 40)
 if phase=="Results" then hull=nil;seated=false end
 gui.Stats.Visible=hull~=nil
 gui.Race.Visible=hull~=nil
 gui.Item.Visible=seated
 gui.Paddles.Visible=seated
 gui.Left.Visible=seated and input.TouchEnabled
 gui.Right.Visible=seated and input.TouchEnabled
 if player:GetAttribute("Spectating") and phase~="Results" then
  local target=boats:FindFirstChild(player:GetAttribute("SpectateBoat") or "")
  if target and not target:FindFirstChild("Hull") then target=nil end
  info.Visible=true
  info.AFK.Visible=false
  gui.Warning.Visible=false
  gui.Stats.Visible=true
  gui.Race.Visible=true
  gui.Stats.Text=target and "Spectating · Team "..target.Name or "Waiting for round results"
  gui.Race.Text=string.format("Finished · #%d · %.2fs",player:GetAttribute("FinishRank") or 1,player:GetAttribute("FinishTime") or 0)
  followSubject(camera,target and target.Hull or humanoid)
  return
 end
 followSubject(camera,humanoid)
 if not hull then
  gui.Warning.Visible=false
  return
 end
 if not seated then
  local state=player:GetAttribute("PaddleState") or "OnLand"
  gui.Stats.Text=state=="Recovering" and "Returning to your kayak…" or state=="Ragdoll" and "SPLASH!" or "Swim to your kayak · E / Tap to board"
  gui.Race.Text=model:GetAttribute("Capsized") and "Hold E / Tap near kayak to flip" or "Your crew is still together"
  gui.Warning.Visible=false
  return
 end
 local speed = (hull.AssemblyLinearVelocity*Vector3.new(1,0,1)).Magnitude
 if os.clock()-lastUpdate>.1 then
  lastUpdate = os.clock()
  local hazard=shared:GetAttribute("Disaster")
  local delay=(shared:GetAttribute("DisasterAt") or 0)-workspace:GetServerTimeNow()
  gui.Warning.Visible=hazard~=nil
  gui.Warning.Text=hazard and (delay>0 and string.format("%s   IN %ds",hazard,math.ceil(delay)) or hazard) or ""
  local start = model:GetAttribute("StartsAt") or 0
  local elapsed = workspace:GetServerTimeNow()-start
  local finish = model:GetAttribute("FinishTime")
  local itemKey=input.TouchEnabled and "" or "F · "
  local itemName=itemNames[model:GetAttribute("Item")]
  gui.Item.Text=itemKey..(itemName or "No item")
  gui.Item.BackgroundTransparency=itemName and .14 or .45
  local now=workspace:GetServerTimeNow()
  local leftActive=now-(model:GetAttribute("LeftStrokeAt") or 0)<.22
  local rightActive=now-(model:GetAttribute("RightStrokeAt") or 0)<.22
  gui.Left.BackgroundTransparency=leftActive and 0 or .32
  gui.Right.BackgroundTransparency=rightActive and 0 or .32
  local leftText=leftActive and "◀" or "‹"
  local rightText=rightActive and "▶" or "›"
  gui.Paddles.Text=(input.TouchEnabled and "" or "A ")..leftText.."   "..rightText..(input.TouchEnabled and "" or " D").." · Hold both: balance"
  gui.Race.Text = finish and string.format("Finish · #%d · %.1fs",model:GetAttribute("Rank") or 1,finish)
   or elapsed < 0 and string.format("Start in %d",math.ceil(-elapsed))
   or string.format("#%d   ·   %d%%   ·   %.0fs",model:GetAttribute("Rank") or 1,model:GetAttribute("Progress") or 0,elapsed)
  local sync=model:GetAttribute("Sync") or ""
  local combo=model:GetAttribute("Combo") or 0
  local detail=sync~="" and ("  ·  "..sync..(combo>1 and " ×"..combo or "")) or ""
  gui.Stats.Text=string.format("%d studs/s%s",speed,detail)

 end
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
