local shared=game.ReplicatedStorage.PaddlePanic
local config=require(shared.ItemConfig)
local Legacy=require(script.Parent.LegacyPaddleGear)
local Effects=require(script.Parent.RaceItemEffects)
local Zones=require(script.Parent.RaceItemZones)
local random=Random.new()
local Gear={}
local areaItems={Whirlpool=true,Banana=true,Duck=true,Ice=true}

function Gear.enabled(mode)
 if config.LegacyModes[mode] then return true end
 for _,item in config.Items do
  if item.AllowedModes[mode] then return true end
 end
 return false
end

function Gear.pick(rank,count,mode,excludeId,loadout)
 local legacy=config.LegacyModes[mode]
 local rows=legacy and config.Legacy.Items or config.Items
 local equipped={}
 for _,id in loadout or {} do
  local item=config.ById[id]
  equipped[item and item.Id or id]=true
 end
 local band=2
 if legacy then
  if count>=3 then band=math.clamp(math.ceil(rank/count*3),1,3) end
 elseif count>1 then
  band=math.clamp(math.floor((rank-1)/(count-1)*3)+1,1,3)
 end
 local candidates={}
 local total=0
 for _,item in rows do
  if not equipped[item.Id] or item.Id==excludeId or not (legacy or item.AllowedModes[mode]) then continue end
  local weights=legacy and item.Weights or item.RankWeight
  local weight=(item.SpawnWeight or 1)*weights[band]
  if weight>0 then
   total+=weight
   table.insert(candidates,{id=item.Id,limit=total})
  end
 end
 if total==0 or (#candidates==1 and candidates[1].id=="RandomBox") then return nil end
 local draw=random:NextNumber()*total
 for _,entry in candidates do if draw<entry.limit then return entry.id end end
 return candidates[#candidates].id
end

function Gear.item(boat,now,boats,folder)
 if not Effects.racing(boat,now) or now<(boat.model:GetAttribute("ItemReadyAt") or 0) then return false end
 local mode=boat.model:GetAttribute("GameMode")
 local id=boat.model:GetAttribute("Item")
 if not id then return false end
 if config.LegacyModes[mode] then
  Legacy.item(boat,now,boats,folder)
  return boat.model:GetAttribute("Item")==nil
 end
 local item=config.ById[id]
 if not item or not item.AllowedModes[mode] then return false end
 local replacement
 if areaItems[id] then
  if not Zones.spawn(boat,now,item,folder) then return false end
 elseif id=="RandomBox" then
  replacement=Gear.pick(boat.model:GetAttribute("Rank") or 1,boat.model:GetAttribute("FieldSize") or 1,mode,id,boat.itemLoadout)
  if not replacement then return false end
 else
  Effects.handlers[id](boat,now,item,boats)
 end
 boat.model:SetAttribute("Item",replacement)
 boat.model:SetAttribute("ItemReadyAt",now+item.Cooldown)
 boat.model:SetAttribute("ItemUsed",id)
 boat.model:SetAttribute("ItemUsedAt",now)
 boat.model:SetAttribute("ItemsUsed",(boat.model:GetAttribute("ItemsUsed") or 0)+1)
 boat.model:SetAttribute("ItemEffectId",id)
 boat.model:SetAttribute("ItemEffectUntil",now+item.Duration)
 return true
end

function Gear.update(boats,now,dt)

 for boat in boats do
  if Effects.racing(boat,now) then
   if boat.itemZones then Legacy.update(boat,boats,now,dt) end
   if boat.autoPaddleUntil then Effects.autoStroke(boat,now) end
   if boat.raceZones then Zones.update(boat,boats,now,dt) end
  end
 end
end

function Gear.clear(boat)
 for _,zone in boat.raceZones or {} do zone.model:Destroy() end
 for _,zone in boat.itemZones or {} do zone.part:Destroy() end
 for trap in boat.legacyTraps or {} do trap:Destroy() end
 for _,field in {"raceZones","itemZones","legacyTraps","boostUntil","superUntil","slowUntil","iceUntil","magnetUntil","autoPaddleUntil","nextAutoStroke","autoRight","itemLoadout","shieldUntil","shieldCharges","shieldExpires","tubeCharges","itemProtectedUntil"} do
  boat[field]=nil
 end
 for _,attribute in {"Item","ItemPool","ItemReadyAt","ItemEffectId","ItemEffectUntil","InkUntil","ItemHitAt","ShieldBlockedAt","ShieldCharges","TubeCharges","TubeBlockedAt","ItemUsed","ItemUsedAt"} do
  boat.model:SetAttribute(attribute,nil)
 end
end
return Gear
