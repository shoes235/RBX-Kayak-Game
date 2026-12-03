local RunService=game:GetService("RunService")
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local config=require(shared:WaitForChild("MemeKayakCatalog")).Effects
local boats=workspace:WaitForChild("PaddlePanic"):WaitForChild("Kayaks")
local records={}
local connections={}
local stopped=false
local playing=shared:GetAttribute("Phase")=="Playing"
local motions={Flex=true,Tail=true,Flap=true,Spin=true,Bubble=true}

local function restore(record)
 for _,entry in record.parts do
  entry.part.Size=entry.size
  entry.part.Transparency=entry.transparency
  if entry.joint then entry.joint.Transform=entry.transform end
 end
 record.active=false
end

local function stopSound(record)
 local sound=record.hull and record.hull:FindFirstChild("CosmeticImpactSound")
 if sound and sound:IsA("Sound") and sound.IsPlaying then sound:Stop() end
end

local function clearVisual(record)
 restore(record)
 for _,connection in record.visualConnections do connection:Disconnect() end
 table.clear(record.visualConnections)
 table.clear(record.parts)
 record.visual=nil
end

local function scan(record)
 record.pending=false
 if stopped or records[record.boat]~=record then return end
 stopSound(record)
 clearVisual(record)
 record.hull=record.boat:FindFirstChild("Hull")
 local visual=record.boat:FindFirstChild("ShopVisual")
 if not visual or not record.hull then return end
 record.visual=visual
 for _,part in visual:GetDescendants() do
  if not part:IsA("BasePart") then continue end
  local motion=part:GetAttribute("CosmeticMotion")
  if not motions[motion] then continue end
  local joint=part:FindFirstChild("CosmeticJoint")
  if joint and not joint:IsA("Motor6D") then joint=nil end
  if motion~="Flex" and not joint then continue end
  table.insert(record.parts,{part=part,motion=motion,joint=joint,
   size=part.Size,transparency=part.Transparency,transform=joint and joint.Transform,
   phase=#record.parts*.73})
 end
 local function changed()
  if record.pending then return end
  record.pending=true
  task.defer(scan,record)
 end
 table.insert(record.visualConnections,visual.DescendantAdded:Connect(changed))
 table.insert(record.visualConnections,visual.DescendantRemoving:Connect(changed))
end

local function nearby(record,camera)
 local hull=record.hull
 return camera and hull and hull.Parent==record.boat
  and (hull.Position-camera.CFrame.Position).Magnitude<=config.MaxDistance
end

local function remove(boat)
 local record=records[boat]
 if not record then return end
 records[boat]=nil
 clearVisual(record)
 stopSound(record)
 for _,connection in record.connections do connection:Disconnect() end
end

local function add(boat)
 if records[boat] then return end
 local record={boat=boat,parts={},connections={},visualConnections={},impactAt=-math.huge}
 records[boat]=record
 local function changed(child)
  if child.Name~="ShopVisual" and child.Name~="Hull" then return end
  if record.pending then return end
  record.pending=true
  task.defer(scan,record)
 end
 table.insert(record.connections,boat.ChildAdded:Connect(changed))
 table.insert(record.connections,boat.ChildRemoved:Connect(changed))
 table.insert(record.connections,boat:GetAttributeChangedSignal("LastImpactAt"):Connect(function()
  if not playing or not nearby(record,workspace.CurrentCamera) then return end
  local impact=boat:GetAttribute("LastImpact")
  if type(impact)~="number" or impact<=0 then return end
  local now=os.clock()
  if now-record.impactAt<config.ImpactCooldown then return end
  local sound=record.hull:FindFirstChild("CosmeticImpactSound")
  if sound and sound:IsA("Sound") and sound.SoundId~="" then
   record.impactAt=now
   sound:Stop()
   sound:Play()
  end
 end))
 scan(record)
end

table.insert(connections,boats.ChildAdded:Connect(add))
table.insert(connections,boats.ChildRemoved:Connect(remove))
table.insert(connections,shared:GetAttributeChangedSignal("Phase"):Connect(function()
 playing=shared:GetAttribute("Phase")=="Playing"
 if not playing then
  for _,record in records do
   if record.active then restore(record) end
   stopSound(record)
  end
 end
end))
for _,boat in boats:GetChildren() do add(boat) end

local elapsed=0
table.insert(connections,RunService.PreSimulation:Connect(function(dt)
 if not playing then return end
 elapsed+=dt
 if elapsed<config.UpdateInterval then return end
 elapsed=0
 local camera=workspace.CurrentCamera
 local now=workspace:GetServerTimeNow()
 for _,record in records do
  local active=record.visual and nearby(record,camera)
   and record.boat:GetAttribute("RaceStatus")~="Finished"
   and not record.boat:GetAttribute("Capsized")
  if not active then
   if record.active then restore(record);stopSound(record) end
   continue
  end
  record.active=true
  for _,entry in record.parts do
   local t=now+entry.phase
   local motion=entry.motion
   if motion=="Flex" then
    entry.part.Size=Vector3.new(entry.size.X,entry.size.Y*(1+math.sin(t*config.FlexFrequency)*config.FlexAmount),entry.size.Z)
   elseif motion=="Tail" then
    entry.joint.Transform=entry.transform*CFrame.Angles(0,math.sin(t*config.TailFrequency)*config.TailAngle,0)
   elseif motion=="Flap" then
    entry.joint.Transform=entry.transform*CFrame.Angles(math.sin(t*config.FlapFrequency)*config.FlapAngle,0,0)
   elseif motion=="Spin" then
    entry.joint.Transform=entry.transform*CFrame.Angles(0,(t*config.SpinSpeed)%(math.pi*2),0)
   elseif motion=="Bubble" then
    local progress=(t%config.BubblePeriod)/config.BubblePeriod
    entry.joint.Transform=entry.transform*CFrame.new(0,progress*config.BubbleHeight,0)
    entry.part.Transparency=entry.transparency+(1-entry.transparency)*progress
   end
  end
 end
end))

script.Destroying:Connect(function()
 stopped=true
 for _,connection in connections do connection:Disconnect() end
 for boat in records do remove(boat) end
end)
