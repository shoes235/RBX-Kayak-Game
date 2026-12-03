local Gear={}
local config = require(game.ReplicatedStorage.PaddlePanic.ItemConfig)
local byId={}
for _,item in config.Items do byId[item.Id]=item end
local random=Random.new()

function Gear.pick(rank,count)
 local band=count<3 and 2 or math.clamp(math.ceil(rank/count*3),1,3)
 local total=0
 for _,item in config.Items do total+=item.Weights[band] end
 local target=random:NextInteger(1,total)
 for _,item in config.Items do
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
 boat.model:SetAttribute("ItemsUsed",(boat.model:GetAttribute("ItemsUsed") or 0)+1)
 if item=="Rocket" then
  thrust(boat.hull,settings.Speed)
 elseif item=="RepairKit" then
  boat.physics:right(boat)
  boat.shieldUntil=math.max(boat.shieldUntil or 0,now+settings.Duration)
 elseif item=="WaterShield" then
  boat.shieldUntil=math.max(boat.shieldUntil or 0,now+settings.Duration)
 elseif item=="WaterBomb" then
  for other in boats do
   if other==boat or other.race.finished then continue end
   if (other.hull.Position-boat.hull.Position).Magnitude<settings.Radius and now>=(other.shieldUntil or 0) then
    other.hull.AssemblyLinearVelocity*=settings.SpeedMultiplier
    other.physics:apply(other,{velocity=Vector3.yAxis*settings.Lift,spin=Vector3.new(2,0,2),eject=true,single=true})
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

return Gear


