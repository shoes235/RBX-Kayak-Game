local Players=game:GetService('Players')
local RunService=game:GetService('RunService')
local shared=game.ReplicatedStorage:WaitForChild('PaddlePanic')
local assets=shared:WaitForChild('VisualAssets')
local config=require(shared:WaitForChild('VisualConfig'))
local records={}

local function clear(record)
 record.gear=nil;record.motor=nil;record.shaft=nil
end
local function register(player)
 records[player]={lastLeft=0,lastRight=0,phaseStart=0,side=1}
end
Players.PlayerAdded:Connect(register)
Players.PlayerRemoving:Connect(function(player) if records[player] then clear(records[player]);records[player]=nil end end)
for _,player in Players:GetPlayers() do register(player) end

-- Each client poses every replicated paddle from server-accepted input timestamps.
-- No per-frame remotes, impulses or changes to character/boat physics.
RunService.PreAnimation:Connect(function(dt)
 local now=workspace:GetServerTimeNow()
 for player,record in records do
  local character=player.Character
  local gear=character and character:FindFirstChild('EquippedPaddle')
  if not gear then if record.gear then clear(record) end;continue end
  local shaft=gear:FindFirstChild('Shaft')
  local motor=shaft and shaft:FindFirstChild('PaddleGrip')
  if not motor then continue end
  if record.gear~=gear then
   clear(record);record.gear=gear;record.shaft=shaft;record.motor=motor
   record.pose=config.IdleOffset
   record.lastLeft=player:GetAttribute('LeftPaddleAt') or 0
   record.lastRight=player:GetAttribute('RightPaddleAt') or 0
   record.phaseStart=0
  end
  local left=player:GetAttribute('LeftPaddleAt') or 0
  local right=player:GetAttribute('RightPaddleAt') or 0
  if left>record.lastLeft or right>record.lastRight then
   local side=left>right and -1 or 1
   if side~=record.side or now-record.phaseStart>=config.StrokeDuration*.65 then record.phaseStart=math.max(left,right) end
   record.side=side;record.lastLeft=left;record.lastRight=right
  end
  local elapsed=now-record.phaseStart
  local t=math.clamp(elapsed/config.StrokeDuration,0,1)
  local strength=math.sin(t*math.pi)
  local target=config.IdleOffset*CFrame.new(record.side*.15*strength,-.35*strength,config.StrokeReach*(t*2-1)*strength)
   *CFrame.Angles(0,-record.side*math.rad(16)*strength,-record.side*config.StrokeTilt*strength)
  record.pose=record.pose:Lerp(target,1-math.exp(-config.PoseResponse*math.min(dt,.1)))
  motor.C0=record.pose
 end
end)
