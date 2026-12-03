local Players=game:GetService('Players')
local RunService=game:GetService('RunService')
local shared=game.ReplicatedStorage:WaitForChild('PaddlePanic')
local config=require(shared:WaitForChild('EnvironmentConfig'))
local assets=shared:WaitForChild('VisualAssets'):WaitForChild('Effects')
local boats=workspace:WaitForChild('PaddlePanic'):WaitForChild('Kayaks')
local player=Players.LocalPlayer
local profile
local function updateQuality()
 profile=config.GraphicsProfiles[player:GetAttribute('GraphicsQuality') or 'Medium'] or config.GraphicsProfiles.Medium
end
player:GetAttributeChangedSignal('GraphicsQuality'):Connect(updateQuality)
updateQuality()
local ui=player.PlayerGui:WaitForChild('RacePresentation')
local startLights=ui.Countdown:FindFirstChild('StartLights')
local raceAudio=game:GetService('SoundService'):WaitForChild('RaceEffects')
local terrain=workspace.Terrain
local parameters=RaycastParams.new()
parameters.FilterType=Enum.RaycastFilterType.Include
parameters.FilterDescendantsInstances={terrain}
parameters.IgnoreWater=false
local players,boatEffects={},{}
local phase,noticeUntil,lastCheckpoint,lastBoat=nil,0,nil,nil
local lastImpactAt,lastFinish=0,nil
local cameraState,shakeUntil=nil,0
local lastSpeed=0

local function emitter(name,template)
 local a=Instance.new('Attachment');a.Name='Local'..name;a.Parent=terrain
 local e=template:Clone();e.Enabled=false;e.Rate=0;e.Parent=a
 return {attachment=a,emitter=e}
end
local function destroyEffect(e) e.attachment:Destroy() end
local function waterAt(position)
 local hit=workspace:Raycast(position+Vector3.yAxis*config.WaterRayHeight,-Vector3.yAxis*config.WaterRayDepth,parameters)
 return hit and hit.Material==Enum.Material.Water and hit.Position or nil
end
local function emitAt(effect,position,count)
 effect.attachment.WorldPosition=position;effect.emitter:Emit(math.max(1,math.round(count*profile.ParticleScale)))
end
local function register(p)
 players[p]={splash=emitter('PaddleSplash',assets.Splash),entry=emitter('WaterEntry',assets.Splash),stamp=0,entered=false}
end
Players.PlayerAdded:Connect(register)
Players.PlayerRemoving:Connect(function(p)
 local r=players[p];if not r then return end
 destroyEffect(r.splash);destroyEffect(r.entry);players[p]=nil
end)
for _,p in Players:GetPlayers() do register(p) end
local function addBoat(b)
 local hull=b:WaitForChild('Hull',5)
 if not hull or b.Parent~=boats or boatEffects[b] then return end
 boatEffects[b]={left=emitter('WakeLeft',assets.Wake),right=emitter('WakeRight',assets.Wake),confetti=emitter('Finish',assets.Confetti),finished=false}
end
boats.ChildAdded:Connect(addBoat)
boats.ChildRemoved:Connect(function(b)
 local r=boatEffects[b];if not r then return end
 destroyEffect(r.left);destroyEffect(r.right);destroyEffect(r.confetti);boatEffects[b]=nil
end)
for _,b in boats:GetChildren() do addBoat(b) end
local function clearParticles()
 for _,r in players do r.splash.emitter:Clear();r.entry.emitter:Clear();r.entered=false end
 for _,r in boatEffects do for _,e in {r.left,r.right,r.confetti} do e.emitter.Enabled=false;e.emitter:Clear() end end
end
local elapsed=0
RunService.Heartbeat:Connect(function(dt)
 elapsed+=dt;if elapsed<config.EffectUpdateInterval then return end;elapsed=0
 local now=workspace:GetServerTimeNow()
 local currentPhase=shared:GetAttribute('Phase')
 if currentPhase~=phase then
  phase=currentPhase
  if phase~='Playing' and phase~='Starting' then clearParticles();noticeUntil=0 end
 end
 local camera=workspace.CurrentCamera
 for p,r in players do
  local c=p.Character;local root=c and c:FindFirstChild('HumanoidRootPart')
  if not root then continue end
  if r.character~=c then r.character=c;r.entered=false;r.stamp=math.max(p:GetAttribute('LeftPaddleAt') or 0,p:GetAttribute('RightPaddleAt') or 0) end
  local state=p:GetAttribute('PaddleState')
  local near=camera and (root.Position-camera.CFrame.Position).Magnitude<profile.EffectDistance
  local wetState=state=='Swimming' or state=='Ragdoll'
  if not wetState then r.entered=false end
  if near and wetState and not r.entered then
   local water=waterAt(root.Position)
   if water and root.Position.Y<water.Y+3 then emitAt(r.entry,water,config.EntrySplashCount);r.entered=true end
  end
  local gear=c:FindFirstChild('EquippedPaddle')
  local left,right=p:GetAttribute('LeftPaddleAt') or 0,p:GetAttribute('RightPaddleAt') or 0
  local stamp=math.max(left,right)
  if stamp>r.stamp then r.stamp=stamp;r.pending=true;r.side=left>right and 'Left' or 'Right' end
  if not gear or not near or phase~='Playing' or now-stamp>1 then r.pending=false end
  if gear and r.pending then
   local tip=gear.Shaft:FindFirstChild(r.side..'Tip')
   if tip then
    local water=waterAt(tip.WorldPosition)
    if water and tip.WorldPosition.Y<=water.Y+1 then
     emitAt(r.splash,water,config.StrokeSplashCount);r.pending=false
     if p==player then
      local ownBoat=boats:FindFirstChild(player:GetAttribute('Boat') or '')
      if ownBoat and ownBoat:GetAttribute('Mode')=='Solo' then raceAudio.PaddleStroke:Play() end
     end
     gear:SetAttribute('LastSplashPosition',water)
    end
   end
  end
 end
 for b,r in boatEffects do
  local hull=b:FindFirstChild('Hull');if not hull then continue end
  local near=camera and (hull.Position-camera.CFrame.Position).Magnitude<profile.EffectDistance
  local speed=(hull.AssemblyLinearVelocity*Vector3.new(1,0,1)).Magnitude
  local active=near and phase=='Playing' and speed>config.WakeMinSpeed and not b:GetAttribute('Capsized') and b:GetAttribute('RaceStatus')=='Racing'
  local impactAt=b:GetAttribute('LastImpactAt') or 0
  local hit=r.impactAt~=nil and impactAt>r.impactAt
  r.impactAt=impactAt
  if not active then
   if r.left.emitter.Enabled then r.left.emitter.Enabled=false end
   if r.right.emitter.Enabled then r.right.emitter.Enabled=false end
  else
   local intensity=math.clamp((speed-config.WakeMinSpeed)/(config.WakeSpeedScale-config.WakeMinSpeed),0,1)
   local turn=math.clamp(hull.AssemblyAngularVelocity.Y/config.WakeTurnRate,-1,1)
   for sign,e in {[-1]=r.left,[1]=r.right} do
    local point=hull.CFrame:PointToWorldSpace(Vector3.new(sign*1.45,-.6,5.9))
    local water=waterAt(point)
    e.emitter.Enabled=water~=nil
    if water then
     e.attachment.WorldPosition=water+Vector3.yAxis*.06
     e.emitter.Rate=config.WakeMaxRate*intensity*(1+sign*turn*config.WakeTurnBias)*profile.ParticleScale
     if hit then e.emitter:Emit(math.max(1,math.round(config.ImpactFoamCount*profile.ParticleScale))) end
    end
   end
  end
  if b:GetAttribute('FinishTime') and not r.finished then
   r.finished=true;if near then emitAt(r.confetti,hull.Position+Vector3.yAxis*3,32) end
  end
 end
 local b=boats:FindFirstChild(player:GetAttribute('Boat') or '')
 if b~=lastBoat then lastBoat=b;lastCheckpoint=b and b:GetAttribute('Checkpoint');lastImpactAt=b and b:GetAttribute('LastImpactAt') or 0;lastFinish=nil end
 ui.Crew.Visible=b~=nil and phase=='Playing' and not player:GetAttribute('Spectating')
 if b then
  local status={}
  for i=1,2 do
   local seat=b:FindFirstChild('Seat'..i)
   local id=seat and seat:GetAttribute('CrewUserId')
   if id then
    local member=Players:GetPlayerByUserId(id)
    local state=member and member:GetAttribute('PaddleState') or 'Away'
    table.insert(status,(i==1 and '1 ' or '2 ')..((state=='Seated' or state=='Paddling') and 'PADDLING' or state=='Ragdoll' and 'OVERBOARD!' or state))
   end
  end
  ui.Crew.Text=table.concat(status,'  /  ')
  local cp=b:GetAttribute('Checkpoint') or 0
  if lastCheckpoint and cp>lastCheckpoint and phase=='Playing' then ui.Notice.Text='CHECKPOINT '..cp..'  ✓';noticeUntil=now+config.NoticeSeconds end
  lastCheckpoint=cp
  local finish=b:GetAttribute('FinishTime')
  if finish and finish~=lastFinish then lastFinish=finish;ui.Notice.Text='FINISH!  #'..tostring(b:GetAttribute('Rank') or 1);noticeUntil=now+3 end
  local impactAt=b:GetAttribute('LastImpactAt') or 0
  if impactAt~=lastImpactAt then
   lastImpactAt=impactAt
   if phase=='Playing' and (b:GetAttribute('LastImpact') or 0)>0 then
    shakeUntil=os.clock()+config.ShakeDuration
    local hull=b:FindFirstChild('Hull')
    local cosmetic=hull and hull:FindFirstChild('CosmeticImpactSound')
    if hull and not (cosmetic and cosmetic:IsA('Sound') and cosmetic.SoundId~='') and player:GetAttribute('PaddleState')~='Ragdoll' then
     raceAudio.HullImpact:Play()
    end
    local r=players[player]
    if hull and r then
     local bow=hull.Position+hull.CFrame.LookVector*hull.Size.Z*.45
     local water=waterAt(bow)
     if water then emitAt(r.splash,water,config.StrokeSplashCount*2) end
    end
   end
  end
 end
 ui.Notice.Visible=now<noticeUntil
 ui.Countdown.Visible=phase=='Starting' and b~=nil
 if ui.Countdown.Visible then
  local seconds=math.max(1,math.ceil((shared:GetAttribute('PhaseUntil') or now)-now))
  ui.Countdown.Text=tostring(seconds)
  if startLights then
   startLights.Visible=seconds<=3
   if startLights.Visible then
    for i=1,3 do startLights['Lamp'..i].BackgroundTransparency=i<=4-seconds and 0 or .78 end
   end
  end
 end
end)

-- Add presentation after the native camera; spectator owns its camera completely.
RunService:BindToRenderStep('RacePresentation',Enum.RenderPriority.Camera.Value+5,function(dt)
 local camera=workspace.CurrentCamera
 if not camera then return end
 local state=player:GetAttribute('PaddleState')
 local b=boats:FindFirstChild(player:GetAttribute('Boat') or '')
 local active=b and (state=='Seated' or state=='Paddling') and phase=='Playing' and not player:GetAttribute('Spectating')
 if cameraState and cameraState.camera~=camera then cameraState.camera.FieldOfView=cameraState.fov;cameraState=nil end
 if active then
  if not cameraState then cameraState={camera=camera,fov=camera.FieldOfView};lastSpeed=0 end
  local speed=(b.Hull.AssemblyLinearVelocity*Vector3.new(1,0,1)).Magnitude
  local target=cameraState.fov+config.FOVGain*math.clamp(speed/config.WakeSpeedScale,0,1)
  camera.FieldOfView+=(target-camera.FieldOfView)*(1-math.exp(-config.FOVResponse*dt))
  if dt>0 and (speed-lastSpeed)/dt>config.AccelerationThreshold and lastSpeed>2 then shakeUntil=math.max(shakeUntil,os.clock()+.08) end
  lastSpeed=speed
  local remaining=shakeUntil-os.clock()
  if remaining>0 and camera.CameraType==Enum.CameraType.Custom then
   local amount=config.ImpactShake*math.clamp(remaining/config.ShakeDuration,0,1)
   camera.CFrame*=CFrame.new(math.sin(os.clock()*31)*amount,math.sin(os.clock()*43)*amount*.5,0)
  end
 elseif cameraState then
  -- Restore before spectator or swimming camera logic takes control.
  camera.FieldOfView=cameraState.fov;cameraState=nil;lastSpeed=0;shakeUntil=0
 end
end)
