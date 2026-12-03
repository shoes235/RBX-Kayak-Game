local shared=game.ReplicatedStorage.PaddlePanic
local Effects=require(script.Parent.RaceItemEffects)
local Zones={}
local fallbackAssets={Banana="BananaKayak",Duck="DuckKayak"}
local mapAssets={Ice={"FrozenOcean","MovingIceberg"},Whirlpool={"WildRiver","Eddy"}}

local function asset(id)
 local models=shared:FindFirstChild("RaceItemModels")
 local template=models and models:FindFirstChild(id)
 if template then return template end
 if fallbackAssets[id] then
  local shop=shared:FindFirstChild("ShopAssets")
  local model=shop and shop:FindFirstChild(fallbackAssets[id])
  if model and model:GetAttribute("Approved")==true then return model end
 else
  local maps=game.ServerStorage:FindFirstChild("Maps")
  local map=maps and maps:FindFirstChild(mapAssets[id][1])
  return map and map:FindFirstChild(mapAssets[id][2],true)
 end
end

local function visual(id,position,folder,radius)
 local template=asset(id)
 if not template then return nil end
 local visual=template:Clone()
 if visual:IsA("Model") then
  local size=visual:GetExtentsSize()
  visual:ScaleTo(visual:GetScale()*radius*2/math.max(size.X,size.Z,1))
 elseif visual:IsA("BasePart") then
  visual.Size=visual.Size*(radius*2/math.max(visual.Size.X,visual.Size.Z,1))
 else
  visual:Destroy()
  return nil
 end
 local parts=visual:GetDescendants()
 table.insert(parts,visual)
 for _,part in parts do
  if part:IsA("BasePart") then
   part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
  elseif part:IsA("BaseScript") or part:IsA("ProximityPrompt") then part:Destroy() end
 end
 visual.Name="RaceItem"..id
 visual:PivotTo(CFrame.new(position))
 visual.Parent=folder
 return visual
end

function Zones.spawn(boat,now,item,folder)
 local p=item.EffectParameters
 local forward=Effects.direction(boat.hull.CFrame.LookVector,-Vector3.zAxis)
 local position=boat.hull.Position+forward*p.Offset
 position=Vector3.new(position.X,boat.physics:waterHeight(position),position.Z)
 local model=visual(item.Id,position,folder,p.Radius)
 if not model then
  warn("Missing race item world model: "..item.Id)
  return false
 end
 boat.raceZones=boat.raceZones or {}
 table.insert(boat.raceZones,{item=item,model=model,position=position,forward=forward,expires=now+item.Duration,hit={}})
 return true
end

local function update(zone,owner,boats,now,dt)
 local item=zone.item
 local p=item.EffectParameters
 if item.Id=="Duck" then
  zone.position+=zone.forward*p.Drift*dt
  zone.model:PivotTo(CFrame.new(zone.position))
 end
 for other in boats do
  if other==owner or not Effects.racing(other,now) then continue end
  local delta=other.hull.Position-zone.position
  if delta.Magnitude>p.Radius then continue end
  local contact=zone.hit[other]
  if not contact then
   contact={allowed=Effects.hit(other,now),expires=now+(p.ContactDuration or 0)}
   zone.hit[other]=contact
   if contact.allowed then
    if item.Id=="Ice" then other.iceUntil=contact.expires
    elseif item.Id=="Banana" then Effects.push(other,zone.forward,0,p.Spin)
    elseif item.Id=="Duck" then Effects.push(other,Effects.direction(delta,zone.forward),p.Push) end
   end
   if item.Id=="Banana" or item.Id=="Duck" then return true end
  end
  if item.Id=="Whirlpool" and contact.allowed and now<contact.expires then
   Effects.push(other,Effects.direction(-delta,zone.forward),p.Pull*math.min(dt,contact.expires-now))
  end
 end
 return false
end

function Zones.update(boat,boats,now,dt)
 for i=#(boat.raceZones or {}),1,-1 do
  local zone=boat.raceZones[i]
  if now>=zone.expires or not zone.model.Parent or update(zone,boat,boats,now,dt) then
   zone.model:Destroy()
   table.remove(boat.raceZones,i)
  end
 end
end
return Zones
