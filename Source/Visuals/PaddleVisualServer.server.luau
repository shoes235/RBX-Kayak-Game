local Players=game:GetService('Players')
local shared=game.ReplicatedStorage.PaddlePanic
local assets=shared.VisualAssets
local config=require(shared.VisualConfig)
local boats=workspace.PaddlePanic.Kayaks
local Cosmetics=require(script.Parent.PaddleCosmetics)
local records={}
local colorIndex=0

local function styleBoat(boat)
 local visual=boat:FindFirstChild('Visual')
 if not visual then return end
 colorIndex=colorIndex%#config.TeamColors+1
 local tint=config.TeamColors[colorIndex]
 boat:SetAttribute('TeamColor',tint)
 for _,p in visual:GetChildren() do
  if p:IsA('BasePart') and p:GetAttribute('TeamTint') then p.Color=tint end
 end
 local function mode()
  local solo=boat:GetAttribute('Mode')=='Solo'
  visual.SoloCargoCover.Transparency=solo and 0 or 1
  for _,name in {'Cockpit2','Cushion2','Backrest2'} do visual[name].Transparency=solo and 1 or 0 end
  Cosmetics.boat(boat)
 end
 boat:GetAttributeChangedSignal('Mode'):Connect(mode)
 mode()
end
boats.ChildAdded:Connect(styleBoat)
for _,boat in boats:GetChildren() do styleBoat(boat) end

local function unequip(record)
 if not record.gear then return end
 for _,track in record.tracks do track:Stop(config.AnimationBlend);track:Destroy() end
 for _,ik in record.iks do ik:Destroy() end
 record.gear:Destroy()
 record.gear=nil;record.tracks={};record.iks={}
end

local function refresh(player)
 local record=records[player]
 if not record then return end
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass('Humanoid')
 local root=character and character:FindFirstChild('HumanoidRootPart')
 local state=player:GetAttribute('PaddleState')
 local seated=state=='Seated' or state=='Paddling'
 local boat=boats:FindFirstChild(player:GetAttribute('Boat') or '')
 local seat=humanoid and humanoid.SeatPart
 if not seated or player:GetAttribute('Spectating') or not boat or not seat or not seat:IsDescendantOf(boat) or not root then
  unequip(record);return
 end
 if record.gear and record.gear.Parent==character then return end
 unequip(record)
 if humanoid.RigType~=Enum.HumanoidRigType.R15 then warn('PaddleVisual requires the project R15 rig');return end
 local gear=Cosmetics.paddle(player):Clone()
 gear.Name='EquippedPaddle'
 gear:PivotTo(root.CFrame*config.IdleOffset)
 local motor=Instance.new('Motor6D')
 motor.Name='PaddleGrip';motor.Part0=root;motor.Part1=gear.Shaft;motor.C0=config.IdleOffset;motor.Parent=gear.Shaft
 gear.Parent=character
 record.gear=gear
 record.iks={}
 for _,side in {'Left','Right'} do
  local hand=character:FindFirstChild(side..'Hand')
  local arm=character:FindFirstChild(side..'UpperArm')
  if hand and arm then
   local ik=Instance.new('IKControl');ik.Name='Paddle'..side..'Hand';ik.Type=Enum.IKControlType.Position
   ik.ChainRoot=arm;ik.EndEffector=hand;ik.Target=gear.Shaft[side..'Grip'];ik.SmoothTime=.035;ik.Weight=1;ik.Priority=10;ik.Parent=humanoid
   table.insert(record.iks,ik)
  end
 end
 local animator=humanoid:FindFirstChildOfClass('Animator')
 if not animator then warn('PaddleVisual: character Animator missing');unequip(record);return end
 record.tracks={}
 for _,animation in assets.Animations:GetChildren() do
  local ok,track=pcall(function() return animator:LoadAnimation(animation) end)
  if ok then
   track.Priority=animation.Name=='Idle' and Enum.AnimationPriority.Action or Enum.AnimationPriority.Action2
   track.Looped=animation.Name=='Idle'
   record.tracks[animation.Name]=track
  else warn('Paddle animation load failed: '..animation.Name..' '..tostring(track)) end
 end
 if record.tracks.Idle then record.tracks.Idle:Play(config.AnimationBlend,config.AnimationWeight) end
end

local function stroke(player,side)
 local record=records[player]
 if not record or not record.gear then return end
 local track=record.tracks['Paddle'..side]
 local opposite=record.tracks['Paddle'..(side=='Left' and 'Right' or 'Left')]
 if opposite and opposite.IsPlaying then opposite:Stop(config.AnimationBlend) end
 if track and not track.IsPlaying then
  track:Play(config.AnimationBlend,config.AnimationWeight,math.max(track.Length,.5)/config.StrokeDuration)
 end
end

local function register(player)
 local record={tracks={},iks={},connections={}}
 records[player]=record
 local function connect(signal,callback) table.insert(record.connections,signal:Connect(callback)) end
 local function changed() task.defer(refresh,player) end
 connect(player:GetAttributeChangedSignal('PaddleState'),changed)
 connect(player:GetAttributeChangedSignal('Boat'),changed)
 connect(player:GetAttributeChangedSignal('EquippedPaddle'),function() unequip(record);changed() end)
 for _,category in {'Kayak','Effect'} do
  connect(player:GetAttributeChangedSignal('Equipped'..category),function()
   local boat=boats:FindFirstChild(tostring(player.UserId))
   if boat then Cosmetics.boat(boat) end
  end)
 end
 connect(player:GetAttributeChangedSignal('Spectating'),changed)
 for _,side in {'Left','Right'} do connect(player:GetAttributeChangedSignal(side..'PaddleAt'),function() stroke(player,side) end) end
 local function characterAdded(character)
  unequip(record)
  if record.seatConnection then record.seatConnection:Disconnect();record.seatConnection=nil end
  local humanoid=character:WaitForChild('Humanoid')
  if player.Character~=character or not records[player] then return end
  record.seatConnection=humanoid:GetPropertyChangedSignal('SeatPart'):Connect(changed)
  changed()
 end
 connect(player.CharacterAdded,characterAdded)
 connect(player.CharacterRemoving,function() unequip(record) end)
 if player.Character then task.spawn(characterAdded,player.Character) end
end
Players.PlayerAdded:Connect(register)
Players.PlayerRemoving:Connect(function(player)
 local record=records[player]
 if not record then return end
 unequip(record)
 for _,c in record.connections do c:Disconnect() end
 if record.seatConnection then record.seatConnection:Disconnect() end
 records[player]=nil
end)
for _,player in Players:GetPlayers() do register(player) end
