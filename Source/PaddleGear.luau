local shared=game.ReplicatedStorage.PaddlePanic
local config=require(shared.ItemConfig)

local Effects=require(script.Parent.RaceItemEffects)
local Zones=require(script.Parent.RaceItemZones)
local random=Random.new()
local Gear={}

function Gear.enabled(mode)
 for _,item in config.Items do
  if item.IsActive and item.AllowedModes[mode] then return true end
 end
 return false
end

-- The server snapshots each rider's persisted loadout at race start.
function Gear.pool(mode,loadout)
 local pool={}
 for _,id in loadout or {} do
  local item=config.ById[id]
  if item and item.IsActive and item.AllowedModes[mode] and not table.find(pool,item.ItemId) then
   table.insert(pool,item.ItemId)
  end
 end
 return pool
end

function Gear.pick(rank,count,pool,exclude)
 local band=count>1 and math.clamp(math.floor((rank-1)/(count-1)*3)+1,1,3) or 2
 local candidates={}
 local total=0
 for _,key in pool do
  if key==exclude then continue end
  local item=config.ById[key]
  if not item or not item.IsActive then continue end
  local weight=item.SpawnWeight*item.RankWeight[band]
  if weight>0 then
   total+=weight
   table.insert(candidates,{key=key,limit=total})
  end
 end
 if total==0 then return nil end
 local ticket=random:NextNumber()*total
 for _,entry in candidates do if ticket<entry.limit then return entry.key end end
 return candidates[#candidates].key
end

function Gear.hold(boat,key)
 local item=key and config.ById[key]
 boat.model:SetAttribute("Item",item and item.IsActive and item.Id or nil)
end
function Gear.item(boat,now,boats,folder,userId)
 if not Effects.racing(boat,now) or now<(boat.model:GetAttribute("ItemReadyAt") or 0) then return false end
 local mode=boat.model:GetAttribute("GameMode")
 local id=boat.model:GetAttribute("Item")
 if not id then return false end

 local item=config.ById[id]
 if not item or not item.IsActive or not item.AllowedModes[mode] then return false end
 local effect=item
 local replacement
 if item.EffectParameters.Options then
  local options={}
  for _,key in item.EffectParameters.Options do
   local candidate=config.ById[key]
   if candidate and candidate.IsActive and candidate.AllowedModes[mode] and not candidate.EffectParameters.Options then table.insert(options,candidate) end
  end
  if #options==0 then return false end
  effect=options[random:NextInteger(1,#options)]
 end
 if effect.TargetType=="Zone" then
  if not Zones.spawn(boat,now,effect,folder) then return false end
 elseif effect.TargetType=="Projectile" then
  Effects.fire(boat,now,effect)
 elseif effect.TargetType=="Opponent" or effect.TargetType=="Area" or effect.TargetType=="Cone" then
  Effects.attack(boat,now,effect,boats)
 elseif effect.Id=="RandomBox" then
  replacement=Gear.pick(boat.model:GetAttribute("Rank") or 1,boat.model:GetAttribute("FieldSize") or 1,boat.itemPool or {},item.ItemId)
  if not replacement then return false end
 elseif Effects.handlers[effect.EffectType](boat,now,effect,boats)==false then return false end
 Gear.hold(boat,replacement)
 boat.model:SetAttribute("ItemReadyAt",now+item.Cooldown)
 boat.model:SetAttribute("ItemUserId",userId)
 boat.model:SetAttribute("ItemUsed",id)
 boat.model:SetAttribute("ItemAimDirection",Effects.direction(boat.hull.CFrame.LookVector,-Vector3.zAxis))
 boat.model:SetAttribute("ItemsUsed",(boat.model:GetAttribute("ItemsUsed") or 0)+1)
 boat.model:SetAttribute("ItemEffectId",effect.Id)
 boat.model:SetAttribute("ItemEffectUntil",now+effect.Duration)
 boat.model:SetAttribute("ItemUsedAt",now)
 return true
end

function Gear.update(boats,now,dt)

 for boat in boats do
  if Effects.racing(boat,now) then
   Effects.update(boat,now,dt,boats)
   if boat.raceZones then Zones.update(boat,boats,now,dt) end
  end
 end
end

function Gear.clear(boat)
 for _,zone in boat.raceZones or {} do zone.model:Destroy() end
 if boat.ghostItem then boat.physics:endGhost(boat,false) end
 for _,field in {"raceZones","raceShots","driveItem","steerItem","slowItem","hoverItem","resistanceItem","recoveryItem","balanceItem","bounceItem","towItem","iceUntil","magnetUntil","autoPaddleUntil","nextAutoStroke","autoRight","itemPool","shieldUntil","shieldCharges","shieldExpires","tubeCharges","itemProtectedUntil"} do
  boat[field]=nil
 end
 for _,attribute in {"Item","ItemUserId","ItemAimDirection","ItemHitBy","BubbleVisionUntil","ItemIsBase","ItemPool","ItemReadyAt","ItemEffectId","ItemEffectUntil","InkUntil","ItemHitAt","ShieldBlockedAt","ShieldCharges","TubeCharges","TubeBlockedAt","ItemUsed","ItemUsedAt"} do
  boat.model:SetAttribute(attribute,nil)
 end
end
return Gear
