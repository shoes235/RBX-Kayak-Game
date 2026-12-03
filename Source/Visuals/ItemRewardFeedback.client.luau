-- Client-only presentation. Collision, targeting and ownership are decided by the server.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Debris = game:GetService("Debris")
local audio = game:GetService("SoundService"):WaitForChild("RaceEffects")
local shared = game.ReplicatedStorage:WaitForChild("PaddlePanic")
local items = require(shared:WaitForChild("ItemConfig"))
local models = shared:WaitForChild("RaceItemModels")
local boats = workspace:WaitForChild("PaddlePanic"):WaitForChild("Kayaks")
local localPlayer = Players.LocalPlayer
local bank = Instance.new("Sound")
bank.SoundId = "rbxassetid://73564587774488"
bank.SoundGroup = audio
bank.Volume = .65
bank.RollOffMaxDistance = 100
task.spawn(function() game:GetService("ContentProvider"):PreloadAsync({bank}) end)

local colors = {
 boost=Color3.fromRGB(60,218,255), attack=Color3.fromRGB(255,170,55), defense=Color3.fromRGB(92,255,185),
 move=Color3.fromRGB(160,225,255), chaos=Color3.fromRGB(221,128,255), toy=Color3.fromRGB(79,207,255),
}
local rainbow=ColorSequence.new({
 ColorSequenceKeypoint.new(0,Color3.fromRGB(255,90,102)), ColorSequenceKeypoint.new(.35,Color3.fromRGB(255,218,72)),
 ColorSequenceKeypoint.new(.65,Color3.fromRGB(57,225,237)), ColorSequenceKeypoint.new(1,Color3.fromRGB(172,87,255)),
})
local function category(n)
 if n<=6 then return "boost" elseif n<=15 then return "attack" elseif n<=21 then return "defense"
 elseif n<=26 then return "move" elseif n<=30 then return "chaos" else return "toy" end
end

local function burst(parent, position, color, spread, speed, count)
 local anchor=Instance.new("Part")
 anchor.Size=Vector3.one*.12
 anchor.Transparency=1
 anchor.Anchored=true
 anchor.CanCollide=false
 anchor.CanTouch=false
 anchor.CanQuery=false
 anchor.CFrame=position
 anchor.Parent=parent
 local e=Instance.new("ParticleEmitter")
 e.Texture="rbxasset://textures/particles/sparkles_main.dds"
 e.Color=color
 e.LightEmission=.35
 e.Rate=0
 e.Lifetime=NumberRange.new(.2,.48)
 e.Speed=NumberRange.new(speed*.6,speed)
 e.SpreadAngle=Vector2.new(spread,spread)
 e.EmissionDirection=Enum.NormalId.Front
 e.Acceleration=Vector3.new(0,-8,0)
 e.Size=NumberSequence.new(.38,0)
 e.Parent=anchor
 e:Emit(count)
 Debris:AddItem(anchor,.55)
end

local function playCue(hull,n,parent)
 local anchor=Instance.new("Attachment")
 anchor.Parent=hull
 local sound=bank:Clone()
 sound.Name="RaceItemCue"
 sound.Parent=anchor
 -- Keep the clip boundary sample-accurate even on a slow client.
 sound.PlaybackRegionsEnabled=true
 sound.PlaybackRegion=NumberRange.new(n-1,n-.17)
 sound.TimePosition=n-1
 sound:Play()
 Debris:AddItem(anchor,1.3)
 parent.Destroying:Once(function() anchor:Destroy() end)
end

local function cloneProp(template,parent,maxSize)
 local copy=template:Clone()
 local bounds=copy:GetExtentsSize()
 copy:ScaleTo(copy:GetScale()*maxSize/math.max(bounds.X,bounds.Y,bounds.Z,.01))
 for _,part in copy:GetDescendants() do
  if part:IsA("BasePart") then
   part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false;part.CastShadow=false
  end
 end
 copy.Parent=parent
 return copy
end

local function orb(parent, color, size, alpha)
 local p=Instance.new("Part")
 p.Shape=Enum.PartType.Ball
 p.Material=Enum.Material.Neon
 p.Color=color;p.Size=size;p.Transparency=alpha
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 p.Parent=parent
 return p
end

local shotParts={
 [32]={Mallet=true,SqueakerFace=true,SqueakerRib=true},
 [35]={Banana=true,BananaTip=true},
 [36]={Sponge=true,SpongePore=true},
 [38]={DuckBody=true,DuckHead=true,DuckTail=true,Bill=true,Wing=true,Eye=true,EyeCatchlight=true},
 [39]={Plunger=true,CupHollow=true,Lip=true,WoodRod=true},
 [41]={Chicken=true,Head=true,Comb=true,Beak=true,Wing=true,Tail=true,Eye=true,EyeCatchlight=true},
 [42]={DuckBody=true,DuckHead=true,DuckTail=true,Bill=true,BillLip=true,Wing=true,Eye=true,EyeCatchlight=true},
}
local function projectile(parent,n,color,width,length)
 local selected=shotParts[n]
 if not selected then return orb(parent,color,Vector3.new(width,width,length),n==34 and .5 or .12) end
 local template=models:FindFirstChild(string.format("R%02d",n))
 local model=Instance.new("Model")
 for _,part in template:GetChildren() do
  if selected[part.Name] and part:IsA("BasePart") then part:Clone().Parent=model end
 end
 local bounds=model:GetExtentsSize()
 model:ScaleTo(model:GetScale()*(n==42 and 6 or n==36 and .8 or 2.2)/math.max(.01,bounds.X,bounds.Y,bounds.Z))
 model.Parent=parent
 return model
end
local function trail(parent,hull,direction,n,tint)
 local shots=if n==36 or n==37 or n==34 then 4 else 1
 for index=1,shots do
  task.delay((n==36 and .07 or .015)*(index-1),function()
   if not parent.Parent or not hull.Parent then return end
   local origin=hull.Position+Vector3.yAxis*2+direction*2
   local spread=if n==37 then (index-2.5)*.17 elseif n==34 then (index-2.5)*.065 else 0
   local aim=CFrame.fromAxisAngle(Vector3.yAxis,spread):VectorToWorldSpace(direction)
   local length=if n==40 then 14 elseif n==31 or n==37 then 5 else 1.1
   local width=if n==40 then 2 elseif n==34 then .9 else .48
   local shot=projectile(parent,n,tint,width,length)
   local time=0
   local link
   link=Run.RenderStepped:Connect(function(dt)
    if not shot.Parent then link:Disconnect();return end
    time+=dt
    local t=math.min(time/.44,1)
    local bounce=if n==41 or n==38 then math.abs(math.sin(math.pi*t*(n==41 and 3 or 2)))*2 else 0
    local point=origin+aim*(t*22)+Vector3.yAxis*bounce
    if n==40 and shot:IsA("BasePart") then shot.Color=Color3.fromHSV(t,.8,1) end
    if n==39 and t>.75 then point=origin+aim*16.5 end
    shot:PivotTo(CFrame.lookAt(point,point+aim))
    if t>=1 then link:Disconnect();shot:Destroy() end
   end)
  end)
 end
end

local tracked={}
local function watch(boat)
 if tracked[boat] or not boat:IsA("Model") then return end
 local signals={}
 local pending={}
 local function stop()
  for fx in pending do fx:Destroy() end
 end
 local function used()
  if boat:GetAttribute("RaceStatus")~="Racing" then return end
  local hull=boat:FindFirstChild("Hull")
  local camera=workspace.CurrentCamera
  if not hull or not camera or (camera.CFrame.Position-hull.Position).Magnitude>120 then return end
  local item=items.ById[boat:GetAttribute("ItemUsed")]
  local n=item and tonumber(string.match(item.ModelId or "","^R(%d+)$"))
  local model=item and models:FindFirstChild(item.ModelId or "")
  if not n or not model then return end
  stop()
  local fx=Instance.new("Folder")
  fx.Name="RaceItemFX_"..item.ModelId;fx.Parent=camera
  pending[fx]=true
  fx.Destroying:Once(function() pending[fx]=nil end)
  local group=category(n)
  local color=colors[group]
  local seq=if n==40 or n==30 then rainbow else ColorSequence.new(color)
  local aim=boat:GetAttribute("ItemAimDirection")
  if typeof(aim)~="Vector3" or aim.Magnitude<.01 then aim=hull.CFrame.LookVector else aim=aim.Unit end
  local actor=Players:GetPlayerByUserId(boat:GetAttribute("ItemUserId") or 0)
  local char=actor and actor.Character
  local arm=char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
  local joint=arm and (char:FindFirstChild("RightShoulder",true) or char:FindFirstChild("Right Shoulder",true))
  if joint and not joint:IsA("Motor6D") then joint=nil end
  local rest=joint and joint.C0
  local handheld=n>=31 and arm~=nil
  local size=if n==15 then math.min(18,item.Range*.4) elseif n==5 then math.max(6,hull.Size.X*1.5) elseif handheld then 2.6 else 2.8
  local prop=cloneProp(model,fx,size)
  local launch=hull.Position
  local rope
  if n==24 then
   local map=workspace.PaddlePanic:FindFirstChild("ActiveMap")
   if map then
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances={map,workspace.Terrain}
    params.IgnoreWater=true;params.RespectCanCollide=true
    local hit=workspace:Raycast(launch,aim*item.Range,params)
    if hit then
     local a=Instance.new("Attachment");a.Parent=hull
     local b=Instance.new("Attachment");b.Parent=workspace.Terrain;b.WorldPosition=hit.Position
     rope=Instance.new("Beam");rope.FaceCamera=true;rope.Width0=.11;rope.Width1=.11
     rope.Color=ColorSequence.new(Color3.fromRGB(255,201,91));rope.Attachment0=a;rope.Attachment1=b;rope.Parent=fx
     fx.Destroying:Once(function() a:Destroy();b:Destroy() end)
    end
   end
  end
  local shell=group=="defense" and orb(fx,color,Vector3.one,.76)
  local elapsed=0
  local duration=if shell then 1.05 else .66
  local conn
  conn=Run.RenderStepped:Connect(function(dt)
   elapsed+=dt
   if elapsed>=duration or not hull.Parent then fx:Destroy();return end
   local k=elapsed/duration
   local arc=math.sin(math.pi*k)
   if handheld and arm.Parent then
    if joint and joint.Parent then joint.C0=rest*CFrame.Angles(-.88*arc,0,-.13*arc) end
    local p=arm.Position+aim*(.65-.25*math.sin(2*math.pi*k))
    prop:PivotTo(CFrame.lookAt(p,p+aim))
   elseif n==5 then
    prop:PivotTo(hull.CFrame*CFrame.new(0,-.5+arc*.5,-1))
   elseif n==15 then
    local point=launch+aim*(item.Range*k)
    prop:PivotTo(CFrame.lookAt(point,point+aim)*CFrame.new(0,arc*2,0))
   elseif n==23 then
    prop:PivotTo(hull.CFrame*CFrame.new(0,2.7,hull.Size.Z*.3)*CFrame.Angles(0,k*math.pi*8,0))
   elseif n==24 and rope and rope.Attachment1 then
    prop:PivotTo(CFrame.new(launch:Lerp(rope.Attachment1.WorldPosition,math.min(1,k*3))))
   else
    prop:PivotTo(hull.CFrame*CFrame.new(0,2.3+.65*arc,-.6)*CFrame.Angles(0,k*1.5,arc*.13))
   end
   if shell then shell.CFrame=hull.CFrame;shell.Size=hull.Size*1.05*math.max(.1,arc);shell.Transparency=.65+.3*k end
  end)
  fx.Destroying:Once(function()
   conn:Disconnect()
   if handheld and joint and joint.Parent then joint.C0=rest end
  end)
  playCue(hull,n,fx)
  local cf=if group=="boost" then hull.CFrame*CFrame.Angles(0,math.pi,0) else CFrame.lookAt(hull.Position+Vector3.yAxis,hull.Position+Vector3.yAxis+aim)
  burst(fx,cf,seq,group=="boost" and 14 or 60,group=="boost" and 30 or 17,group=="chaos" and 28 or 18)
  if n>=31 then trail(fx,hull,aim,n,color) end
 end
 table.insert(signals,boat:GetAttributeChangedSignal("ItemUsedAt"):Connect(used))
 table.insert(signals,boat:GetAttributeChangedSignal("Item"):Connect(function()
  if boat.Name==(localPlayer:GetAttribute("Boat") or "") and boat:GetAttribute("Item") then audio.ItemPickup:Play() end
 end))
 for _,attribute in {"ItemHitAt","ShieldBlockedAt","TubeBlockedAt"} do
  table.insert(signals,boat:GetAttributeChangedSignal(attribute):Connect(function()
   local hull=boat:FindFirstChild("Hull")
   if hull and boat:GetAttribute("RaceStatus")=="Racing" then
    burst(hull,hull.CFrame,ColorSequence.new(attribute=="ItemHitAt" and colors.attack or colors.defense),150,15,16)
   end
  end))
 end
 table.insert(signals,boat:GetAttributeChangedSignal("RaceStatus"):Connect(function()
  if boat:GetAttribute("RaceStatus")~="Racing" then stop() end
 end))
 tracked[boat]=function() stop();for _,s in signals do s:Disconnect() end end
end
boats.ChildAdded:Connect(watch)
boats.ChildRemoved:Connect(function(b) if tracked[b] then tracked[b]();tracked[b]=nil end end)
for _,b in boats:GetChildren() do watch(b) end
