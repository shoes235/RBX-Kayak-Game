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

local baseItems={}
for _,item in config.Legacy.Items do baseItems[item.Id]=item end

local function allowed(item,mode)
 return item.AllowedModes[mode] or (config.LegacyModes[mode] and baseItems[item.Id]~=nil)
end

-- Base IDs and persisted ITEM_ IDs stay distinct even for items sharing an effect name.
function Gear.pool(mode,loadout)
 local pool={}
 if not Gear.enabled(mode) then return pool end
 for _,item in config.Legacy.Items do table.insert(pool,item.Id) end
 for _,id in loadout or {} do
  local item=config.ById[id]
  if item and item.IsGachaAvailable and allowed(item,mode) and not table.find(pool,item.ItemId) then
   table.insert(pool,item.ItemId)
  end
 end
 return pool
end

function Gear.pick(rank,count,pool,exclude)
 local baseBand,extraBand=2,2
 if count>1 then
  baseBand=if count==2 and rank==1 then 1 else math.clamp(math.ceil(rank/count*3),1,3)
  extraBand=math.clamp(math.floor((rank-1)/(count-1)*3)+1,1,3)
 end
 local candidates={}
 local total=0
 for _,key in pool do
  if key==exclude then continue end
  local base=baseItems[key]
  local item=base or config.ById[key]
  local weight=if base then base.Weights[baseBand] else item.SpawnWeight*item.RankWeight[extraBand]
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
 local base=key and baseItems[key]
 local item=base or (key and config.ById[key])
 boat.model:SetAttribute("ItemIsBase",base~=nil)
 boat.model:SetAttribute("Item",item and item.Id)
end

function Gear.item(boat,now,boats,folder)
 if not Effects.racing(boat,now) or now<(boat.model:GetAttribute("ItemReadyAt") or 0) then return false end
 local mode=boat.model:GetAttribute("GameMode")
 local id=boat.model:GetAttribute("Item")
 if not id then return false end
 if boat.model:GetAttribute("ItemIsBase") then
  Legacy.item(boat,now,boats,folder)
  return boat.model:GetAttribute("Item")==nil
 end
 local item=config.ById[id]
 if not item or not allowed(item,mode) then return false end
 local replacement
 if areaItems[id] then
  if not Zones.spawn(boat,now,item,folder) then return false end
 elseif id=="RandomBox" then
  replacement=Gear.pick(boat.model:GetAttribute("Rank") or 1,boat.model:GetAttribute("FieldSize") or 1,boat.itemPool,item.ItemId)
  if not replacement then return false end
 else
  Effects.handlers[id](boat,now,item,boats)
 end
 Gear.hold(boat,replacement)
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
 for _,field in {"raceZones","itemZones","legacyTraps","boostUntil","superUntil","slowUntil","iceUntil","magnetUntil","autoPaddleUntil","nextAutoStroke","autoRight","itemPool","baseBoostUntil","baseSuperUntil","baseSlowUntil","shieldUntil","shieldCharges","shieldExpires","tubeCharges","itemProtectedUntil"} do
  boat[field]=nil
 end
 for _,attribute in {"Item","ItemIsBase","ItemPool","ItemReadyAt","ItemEffectId","ItemEffectUntil","InkUntil","ItemHitAt","ShieldBlockedAt","ShieldCharges","TubeCharges","TubeBlockedAt","ItemUsed","ItemUsedAt"} do
  boat.model:SetAttribute(attribute,nil)
 end
end
return Gear
