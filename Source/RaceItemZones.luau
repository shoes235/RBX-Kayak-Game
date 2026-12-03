local shared=game.ReplicatedStorage.PaddlePanic
local Effects=require(script.Parent.RaceItemEffects)
local Zones={}
local fallbackAssets={Banana="BananaKayak",Duck="DuckKayak"}
local mapAssets={Ice={"FrozenOcean","MovingIceberg"},Whirlpool={"WildRiver","Eddy"}}

local function asset(item)
 local id=item.Id
 local models=shared:FindFirstChild("RaceItemModels")
 local template=models and models:FindFirstChild(if id=="BananaCannon" then "R07" else item.ModelId)
 if template then return template end
 if fallbackAssets[id] then
  local shop=shared:FindFirstChild("ShopAssets")
  local model=shop and shop:FindFirstChild(fallbackAssets[id])
  if model and model:GetAttribute("Approved")==true then return model end
 elseif mapAssets[id] then
  local maps=game.ServerStorage:FindFirstChild("Maps")
  local map=maps and maps:FindFirstChild(mapAssets[id][1])
  return map and map:FindFirstChild(mapAssets[id][2],true)
 end
end

local function visual(item,position,folder,radius)
 local template=asset(item)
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
 visual.Name="RaceItem"..item.Id
 visual:PivotTo(CFrame.new(position))
 visual.Parent=folder
 return visual
end

function Zones.spawn(boat,now,item,folder)
 local p=item.EffectParameters
 local forward=Effects.direction(boat.hull.CFrame.LookVector,-Vector3.zAxis)
 local origin=boat.hull.Position
 local position=origin+forward*p.Offset
 position=Vector3.new(position.X,boat.physics:waterHeight(position),position.Z)
 if boat.physics:outOfBounds(position) or Effects.blocked(boat,origin,position-origin) then return false end
 local jumping=item.EffectType=="DuckBomb"
 local model=visual(item,jumping and origin or position,folder,p.Radius)
 if not model then warn("Missing race item world model: "..item.ModelId);return false end
 boat.raceZones=boat.raceZones or {}
 table.insert(boat.raceZones,{item=item,model=model,origin=origin,position=position,forward=forward,created=now,
  landing=jumping and now+p.Seconds or nil,expires=now+item.Duration,hit={}})
 return true
end

local function update(zone,owner,boats,now,dt)
 local item=zone.item
 local id=item.EffectType
 local p=item.EffectParameters
 if zone.landing and now<zone.landing then
  local t=math.clamp((now-zone.created)/(zone.landing-zone.created),0,1)
  zone.model:PivotTo(CFrame.new(zone.origin:Lerp(zone.position,t)+Vector3.yAxis*(4*t*(1-t)*p.Height)))
  return false
 end
 if id=="Duck" then
  local nextPosition=zone.position+zone.forward*p.Drift*dt
  if owner.physics:outOfBounds(nextPosition) or Effects.blocked(owner,zone.position,nextPosition-zone.position) then return true end
  zone.position=nextPosition
  zone.model:PivotTo(CFrame.new(zone.position))
 end
 for other in boats do
  if other==owner or other.roundId~=owner.roundId or not Effects.racing(other,now) then continue end
  local delta=other.hull.Position-zone.position
  if delta.Magnitude>p.Radius or Effects.blocked(owner,zone.position,delta) then continue end
  local contact=zone.hit[other]
  if not contact then
   contact={allowed=Effects.hit(other,now,owner),expires=now+(p.ContactDuration or 0)}
   zone.hit[other]=contact
   if contact.allowed then
    local scale=Effects.resistance(other,now)
    if id=="Ice" then other.iceUntil=contact.expires
    elseif id=="Banana" or id=="FakeBox" or id=="BananaCannon" then Effects.push(other,zone.forward,0,p.Spin*scale)
    elseif id=="Duck" or id=="DuckBomb" then
     Effects.push(other,Effects.direction(delta,zone.forward),p.Push*scale)
    end
   end
   if id=="Banana" or id=="FakeBox" or id=="Duck" then return true end
  end
  if id=="Whirlpool" and contact.allowed and now<contact.expires then
   Effects.push(other,Effects.direction(-delta,zone.forward),p.Pull*math.min(dt,contact.expires-now)*Effects.resistance(other,now))
  end
 end
 return zone.landing~=nil
end

function Zones.update(boat,boats,now,dt)
 for i=#boat.raceZones,1,-1 do
  local zone=boat.raceZones[i]
  if now>=zone.expires or not zone.model.Parent or update(zone,boat,boats,now,dt) then
   zone.model:Destroy()
   table.remove(boat.raceZones,i)
  end
 end
 if #boat.raceZones==0 then boat.raceZones=nil end
end
return Zones