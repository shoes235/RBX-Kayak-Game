local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local Debris=game:GetService("Debris")
local SoundService=game:GetService("SoundService")
local theme=require(game.ReplicatedStorage:WaitForChild("PaddlePanic"):WaitForChild("UITheme"))
local motion=theme.Motion
local player=Players.LocalPlayer
local root=player:WaitForChild("PlayerGui")
local screens={PaddleHUD=true,RaceHUD=true,SessionHUD=true,RacePresentation=true}
local popups={ServerPopup=true,PartyPopup=true,ShopPopup=true,Invitation=true,Vote=true,Spectator=true}
local bound={}
local scales={}
local buttonClickSound=SoundService:FindFirstChild("ButtonClickSound")
local fallSound=SoundService:FindFirstChild("FallSound")

local function tween(object,seconds,properties,style)
 local animation=TweenService:Create(object,TweenInfo.new(seconds,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),properties)
 animation:Play()
 return animation
end
local function bind(o)
 if bound[o] or not o:IsA("GuiObject") or o:GetAttribute("VisualExit") then return end
 local screen=o:FindFirstAncestorOfClass("ScreenGui")
 if not screen or not screens[screen.Name] then return end
 local ancestor=o.Parent
 while ancestor and ancestor~=screen do if ancestor:GetAttribute("VisualExit") then return end;ancestor=ancestor.Parent end
 local button=o:IsA("GuiButton") and o.Name~="Dim"
 local popup=popups[o.Name] and o.Parent==screen
 local feedback=(o.Name=="Countdown" or o.Name=="Notice") and screen.Name=="RacePresentation"
  or o.Name=="Warning" and screen.Name=="PaddleHUD"
  or o.Name=="Place" and o.Parent.Parent.Name=="List"
  or o.Name=="Value" and o.Parent.Name=="Coins"
  or o.Name=="Stats" and screen.Name=="PaddleHUD"
 if not button and not popup and not feedback then return end
 local connections={}
 bound[o]=connections
 local scale=o:FindFirstChildOfClass("UIScale")
 if not scale then scale=Instance.new("UIScale");scale.Name="StickerScale";scale.Parent=o end
 local factor=Instance.new("NumberValue");factor.Value=1;factor.Name="MotionFactor";factor.Parent=script
 local state={scale=scale,base=scale.Scale,last=scale.Scale,factor=factor}
 scales[o]=state
 local activeTween,rotationTween
 local function animate(value,seconds,style)
  if activeTween then activeTween:Cancel() end
  activeTween=tween(factor,seconds,{Value=value},style)
 end
 local function pop(amount)
  if not o.Visible then return end
  if activeTween then activeTween:Cancel() end
  factor.Value=amount
  animate(1,motion.Feedback,Enum.EasingStyle.Back)
 end
 local function connect(signal,fn) table.insert(connections,signal:Connect(fn)) end
 if button then
  local hovering,pressed=false,false
  local shadow=o:FindFirstChild("StickerShadow")
  local function update()
   local hover=o:FindFirstAncestorWhichIsA("ScrollingFrame") and theme.ListHover or motion.Hover
   animate(pressed and motion.Press or hovering and hover or 1,.09)
   if shadow then shadow.Size=UDim2.new(1,0,0,pressed and 1 or theme.Shadow) end
  end
  connect(o.MouseEnter,function() hovering=true;update() end)
  connect(o.MouseLeave,function() hovering=false;pressed=false;update() end)
  connect(o.InputBegan,function(input)
   if o.Active and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) then pressed=true;update() end
  end)
  connect(o.Activated,function()
   if buttonClickSound then buttonClickSound:Play() end
  end)
  connect(o.InputEnded,function(input)
   if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then pressed=false;update() end
  end)
  connect(o:GetPropertyChangedSignal("Visible"),function() if not o.Visible then hovering=false;pressed=false;update() end end)
 end
 if popup then
  connect(o:GetPropertyChangedSignal("Visible"),function()
   if o.Visible then
    factor.Value=.94;animate(1,motion.Enter,Enum.EasingStyle.Back)
   elseif o.Parent and screen.Enabled then
    -- A short non-interactive visual copy lets the original close immediately.
    -- No original visibility, controller state, or button connection is delayed.
    local ghost=o:Clone();ghost.Name="VisualExit";ghost:SetAttribute("VisualExit",true)
    ghost.Visible=true;ghost.Active=false;ghost.Interactable=false
    local ghostScale=ghost:FindFirstChildOfClass("UIScale")
    for _,child in ghost:GetDescendants() do
     if child:IsA("GuiObject") then child.Active=false;child.Interactable=false end
     if child:IsA("TextLabel") or child:IsA("TextButton") or child:IsA("TextBox") then tween(child,motion.Exit,{TextTransparency=1,TextStrokeTransparency=1}) end
     if child:IsA("GuiObject") then tween(child,motion.Exit,{BackgroundTransparency=1}) end
     if child:IsA("UIStroke") then tween(child,motion.Exit,{Transparency=1}) end
    end
    ghost.Parent=o.Parent
    tween(ghost,motion.Exit,{BackgroundTransparency=1})
    if ghostScale then tween(ghostScale,motion.Exit,{Scale=state.base*.94}) end
    Debris:AddItem(ghost,motion.Exit+.03)
    factor.Value=1
   end
  end)
 end
 if feedback then
  local lastText=o.Text
  connect(o:GetPropertyChangedSignal("Text"),function()
   local changed=o.Text~=lastText;lastText=o.Text
   if not changed or o.Text=="" then return end
   if o.Name=="Stats" and o.Text=="SPLASH!" and fallSound then fallSound:Play() end
   if o.Name=="Warning" then
    if rotationTween then rotationTween:Cancel() end
    o.Rotation=-motion.Shake
    rotationTween=TweenService:Create(o,TweenInfo.new(.045,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,2,true),{Rotation=motion.Shake})
    rotationTween.Completed:Once(function() if o.Parent then o.Rotation=0 end end);rotationTween:Play()
   else pop(o.Name=="Countdown" and motion.Countdown or 1.08) end
  end)
  connect(o:GetPropertyChangedSignal("Visible"),function() if o.Visible then pop(1.08) end end)
 end
 connect(o.Destroying,function()
  if activeTween then activeTween:Cancel() end
  if rotationTween then rotationTween:Cancel() end
  for _,connection in connections do connection:Disconnect() end
  scales[o]=nil;bound[o]=nil;factor:Destroy()
 end)
end

-- Compose with existing responsive scales instead of adding competing UIScale objects.
RunService:BindToRenderStep("PaddleUIVisualMotion",Enum.RenderPriority.Last.Value,function()
 for _,state in scales do
  local current=state.scale.Scale
  if math.abs(current-state.last)>.00001 then state.base=current end
  local value=state.base*state.factor.Value
  state.scale.Scale=value;state.last=value
 end
end)
for _,o in root:GetDescendants() do bind(o) end
root.DescendantAdded:Connect(bind)
