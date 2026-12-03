local Gear={}
local config = require(game.ReplicatedStorage.PaddlePanic.ItemConfig)
local byId={}
for _,item in config.Items do byId[item.Id]=item end
local random=Random.new()

function Gear.pick(rank,count,equipped)
 local band=count==1 and 2 or math.clamp(math.ceil(rank/count*3),1,3)
 if count==2 and rank==1 then band=1 end
 local total=0
 for _,item in config.Items do
  if not equipped or equipped[item.Id] then total+=item.Weights[band] end
 end
 if total==0 then return nil end
 local target=random:NextInteger(1,total)
 for _,item in config.Items do
  if equipped and not equipped[item.Id] then continue end
  target-=item.Weights[band]
  if target<=0 then return item.Id end
 end
end

local function thrust(hull,speed)
 hull:ApplyImpulse(hull.CFrame.LookVector*speed*hull.AssemblyMass)
end

function Gear.item(boat,now,boats,folder)
 local item=boat.model:GetAttribute("Item")
 local settings = byId[item]
 if not settings then return end
 boat.model:SetAttribute("Item",nil)
 boat.model:SetAttribute("ItemUsed",item)
 boat.model:SetAttribute("ItemUsedAt",now)
 boat.model:SetAttribute("ItemsUsed",(boat.model:GetAttribute("ItemsUsed") or 0)+1)
 if item=="Rocket" then
  thrust(boat.hull,settings.Speed)
  boat.boostUntil=now+settings.Duration
 elseif item=="RepairKit" then
  boat.physics:right(boat)
  boat.shieldUntil=math.max(boat.shieldUntil or 0,now+settings.Duration)
 elseif item=="WaterShield" then
  boat.shieldCharges=1;boat.shieldExpires=now+settings.Duration
 elseif item=="SuperPaddle" then
  boat.superUntil=now+settings.Duration
 elseif item=="Whirlpool" then
  local zone=Instance.new("Part");zone.Name="ItemWhirlpool";zone.Shape=Enum.PartType.Cylinder
  zone.Size=Vector3.new(.3,settings.Radius*2,settings.Radius*2);zone.Anchored=true;zone.CanCollide=false;zone.CanTouch=false
  zone.Color=Color3.fromRGB(110,87,235);zone.Transparency=.4
  zone.CFrame=CFrame.new(boat.hull.Position+boat.hull.CFrame.LookVector*35)*CFrame.Angles(0,0,math.pi/2);zone.Parent=folder
  boat.itemZones=boat.itemZones or {};table.insert(boat.itemZones,{part=zone,expires=now+settings.Duration,settings=settings,blocked={}})
 elseif item=="WaterBomb" then
  for other in boats do
   if other==boat or other.race.finished then continue end
   if (other.hull.Position-boat.hull.Position).Magnitude<settings.Radius and now>=(other.shieldUntil or 0) then
    if other.physics:blockEffect(other,now) then continue end
    other.slowUntil=now+settings.Duration
    other.hull.AssemblyLinearVelocity*=settings.SpeedMultiplier
   end
  end
 elseif item=="Banana" then
  local trap=Instance.new("Part")
  trap.Name="Banana"
  trap.Size=Vector3.new(4,1,4)
  trap.Shape=Enum.PartType.Ball
  trap.Color=Color3.fromRGB(255,215,52)
  trap.Anchored=true
  trap.CanCollide=false
  trap.Position=boat.hull.Position-boat.hull.CFrame.LookVector*settings.DropDistance
  trap.Parent=folder
  trap.Touched:Connect(function(part)
   for other in boats do
    if other.hull==part and other~=boat and not other.race.finished and workspace:GetServerTimeNow()>=(other.shieldUntil or 0) then
     other.physics:apply(other,{spin=Vector3.yAxis*settings.Spin})
     trap:Destroy()
     return
    end
   end
  end)
  game:GetService("Debris"):AddItem(trap,settings.Duration)
 end
end

function Gear.update(boats,now,dt)
 for owner in boats do
  for i=#(owner.itemZones or {}),1,-1 do
   local zone=owner.itemZones[i]
   if now>=zone.expires or not zone.part.Parent then
    zone.part:Destroy();table.remove(owner.itemZones,i)
   else
    for other in boats do
     if other==owner or other.race.finished or other.race.dnf or zone.blocked[other] then continue end
     local delta=(other.hull.Position-zone.part.Position)*Vector3.new(1,0,1)
     if delta.Magnitude<zone.settings.Radius then
      if other.physics:blockEffect(other,now) then zone.blocked[other]=true;continue end
      if delta.Magnitude>.01 then other.physics:apply(other,{velocity=(-delta.Unit+Vector3.yAxis:Cross(delta.Unit))*zone.settings.Strength*dt,spin=Vector3.yAxis*dt}) end
     end
    end
   end
  end
 end
end
return Gear
