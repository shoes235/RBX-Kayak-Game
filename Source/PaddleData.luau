local config=require(game.ReplicatedStorage.PaddlePanic.DataConfig)
local HttpService=game:GetService("HttpService")
local Catalog=require(game.ReplicatedStorage.PaddlePanic.ShopCatalog)
local Victory=require(game.ReplicatedStorage.PaddlePanic.VictoryEmoteData)
local PaddleAnimations=require(game.ReplicatedStorage.PaddlePanic.PaddleAnimationData)
local RaceItems=require(game.ReplicatedStorage.PaddlePanic.ItemConfig)
local RaceDraw=require(script.Parent.RaceItemDraw)
local Data={}
Data.__index=Data

local function natural(n)
 return type(n)=="number" and n==n and n>=0 and n<math.huge and n%1==0
end
local function profile(value)
 if value==nil then value=0 end
 if natural(value) then
  value={Version=1,Coins=value,Participations=0,Finishes=0,Wins=0,BestTimes={}}
 end
 assert(type(value)=="table" and (value.Version==1 or value.Version==2),"Unsupported profile")
 for _,key in {"Coins","Participations","Finishes","Wins"} do assert(natural(value[key]),"Invalid "..key) end
 assert(type(value.BestTimes)=="table","Invalid BestTimes")
 for key,time in value.BestTimes do
  assert(type(key)=="string" and type(time)=="number" and time>0 and time<math.huge,"Invalid record")
 end
 local result=table.clone(value)
 result.BestTimes=table.clone(value.BestTimes)
 result.Version=2
 result.VictoryRandom=value.VictoryRandom==true
 result.Owned=table.clone(value.Owned or {})
 result.Equipped=table.clone(value.Equipped or {})
 result.Purchases={}
 result.RobuxReceipts={}
 for id,receipt in value.RobuxReceipts or {} do
  assert(type(id)=="string" and type(receipt)=="table" and natural(receipt.ProductId) and natural(receipt.Coins) and natural(receipt.At),"Invalid Robux receipt")
  result.RobuxReceipts[id]=table.clone(receipt)
 end
 for id,receipt in value.Purchases or {} do
  assert(type(id)=="string" and type(receipt)=="table" and natural(receipt.Price) and natural(receipt.At),"Invalid purchase")
  result.Purchases[id]=table.clone(receipt)
 end
 for id,owned in result.Owned do assert(type(id)=="string" and owned==true,"Invalid ownership") end
 for category,id in result.Equipped do
  assert(type(category)=="string" and type(id)=="string","Invalid equipment")
  local item=Catalog.ById[id]
  if not item or item.Category~=category or not result.Owned[id] then result.Equipped[category]=nil end
 end
 -- Old coin balances have no source ledger. Only recorded play rewards qualify for draws.
 result.RaceEarnedCoins=value.RaceEarnedCoins or 0
 assert(natural(result.RaceEarnedCoins),"Invalid play coin balance")
 -- Older servers can spend ordinary coins without updating the source ledger.
 result.RaceEarnedCoins=math.min(result.RaceEarnedCoins,result.Coins)
 result.RaceDrawRevision=value.RaceDrawRevision or 0
 assert(natural(result.RaceDrawRevision),"Invalid race draw revision")
 result.RaceDrawReceipts={}
 for requestId,receipt in value.RaceDrawReceipts or {} do
  assert(type(requestId)=="string" and type(receipt)=="table" and natural(receipt.Revision)
   and type(receipt.Items)=="table" and #receipt.Items==receipt.Count,"Invalid race draw receipt")
  result.RaceDrawReceipts[requestId]={Revision=receipt.Revision,Count=receipt.Count,BoxId=receipt.BoxId,Items=table.clone(receipt.Items)}
 end
 result.RaceOwned=table.clone(value.RaceOwned or {})
 for id,owned in pairs(result.RaceOwned) do assert(type(id)=="string" and owned==true,"Invalid race ownership") end
 -- Former free starters are now always available through the built-in race pool.
 -- Purchased expanded variants such as Whirlpool retain their original ownership IDs.
 for _,gear in RaceItems.Items do
  if gear.IsStarterItem then result.RaceOwned[gear.Id]=nil end
 end
 -- A missing field denotes a legacy profile. An empty array is an intentional loadout.
 result.RaceLoadout={}
 local source=value.RaceLoadout
 if source==nil then source=RaceItems.DefaultLoadout end
 assert(type(source)=="table","Invalid race loadout")
 for _,id in ipairs(source) do
  local item=RaceItems.ById[id]
  if item and item.IsGachaAvailable and result.RaceOwned[item.Id] and not table.find(result.RaceLoadout,item.Id) then
   table.insert(result.RaceLoadout,item.Id)
   if #result.RaceLoadout==RaceItems.LoadoutLimit then break end
  end
 end
 for _,item in Catalog.Items do if item.Default then result.Owned[item.Id]=true end end
 -- Existing version-2 profiles predate this category. Preserve every other selection.
 result.Equipped.PaddleAnimation=result.Equipped.PaddleAnimation or PaddleAnimations.DefaultId
 if value.Version==1 then
  for _,category in Catalog.Categories do result.Equipped[category.Id]=category.Default end
 end
 return result
end

function Data.new(store,settings,dailyShop)
 return setmetatable({store=store,config=settings or config,profiles={},closing=false,dailyShop=dailyShop},Data)
end

function Data:publish(player,p)
 local e=self.profiles[player]
 if e and e.drawPending then return end
 for _,key in {"Coins","Participations","Finishes","Wins"} do player:SetAttribute(key,p[key]) end
 player:SetAttribute("BestTimes",HttpService:JSONEncode(p.BestTimes))
 player:SetAttribute("RaceEarnedCoins",p.RaceEarnedCoins)
 player:SetAttribute("ShopInventory",HttpService:JSONEncode({
  Owned=p.Owned,Equipped=p.Equipped,VictoryRandom=p.VictoryRandom,RaceOwned=p.RaceOwned,RaceLoadout=p.RaceLoadout,RaceDrawRevision=p.RaceDrawRevision,
 }))
 player:SetAttribute("VictoryRandom",p.VictoryRandom)
 for _,category in Catalog.Categories do player:SetAttribute("Equipped"..category.Id,p.Equipped[category.Id]) end
end

function Data:retry(callback)
 local err
 for attempt=1,self.config.Attempts do
  local ok,result=pcall(callback)
  if ok then return true,result end
  err=result
  if attempt<self.config.Attempts then task.wait(self.config.RetryDelay*2^(attempt-1)) end
 end
 return false,err
end

function Data:load(player)
 if self.profiles[player] or self.closing then return false end
 local entry={token=HttpService:GenerateGUID(false),loading=true,rounds={}}
 self.profiles[player]=entry
 player:SetAttribute("DataStatus","Loading")
 local ok,p=self:retry(function()
  if not self.store then return profile(nil) end
  local result=self.store:UpdateAsync(tostring(player.UserId),function(old)
   local current=profile(old)
   local lock=current.Lock
   if lock and lock.Token~=entry.token and lock.Expires>os.time() then error("Profile in use") end
   current.Lock={Token=entry.token,Expires=os.time()+self.config.LeaseSeconds}
   return current
  end)
  assert(result and result.Lock and result.Lock.Token==entry.token,"Load cancelled")
  return profile(result)
 end)
 entry.loading=false
 if not ok then
  player:SetAttribute("DataStatus","LoadFailed")
  warn("Paddle data load blocked",player.UserId,p)
  self.profiles[player]=nil
  return false
 end
 entry.data=p
 entry.ready=true
 self:publish(player,p)
 player:SetAttribute("DataStatus",self.store and "Ready" or "SessionOnly")
 if entry.leaving or self.closing or not player.Parent then self:release(player) end
 return true
end

function Data:ready(player)
 local e=self.profiles[player]
 return not self.closing and e~=nil and e.ready==true and not e.leaving
end

function Data:getRaceLoadout(player)
 if not self:ready(player) then return {} end
 return table.clone(self.profiles[player].data.RaceLoadout)
end

local function drawSnapshot(profile)
 local all={}
 for _,box in RaceItems.Draw.Boxes do all[box.BoxId]=RaceDraw.odds(profile.RaceOwned,box) end
 return {Ok=true,Code="Ready",BoxOdds=all,Balance=profile.RaceEarnedCoins,Revision=profile.RaceDrawRevision}
end

function Data:raceDrawOdds(player)
 if not self:ready(player) then return {Ok=false,Code="NotReady"} end
 local e=self.profiles[player]
 if e.shopPending or e.saving then return {Ok=false,Code="Busy"} end
 return drawSnapshot(e.data)
end

function Data:raceDraw(player,requestId,request)
 if not self:ready(player) then return {Ok=false,Code="NotReady"} end
 if type(requestId)~="string" or #requestId~=36 or not requestId:match("^[%x%-]+$")
  or type(request)~="table" or not natural(request.Revision) then return {Ok=false,Code="InvalidDraw"} end
 local e=self.profiles[player]
 if e.saving then return {Ok=false,Code="Busy"} end
 local p=e.data
 local count=if request.Count==nil then 1 else request.Count
 local receipt=p.RaceDrawReceipts[requestId]
 if receipt then
  if receipt.Revision~=request.Revision or receipt.Count~=count or receipt.BoxId~=request.BoxId then return {Ok=false,Code="InvalidDraw"} end
 elseif e.shopPending then return {Ok=false,Code="SavePending"}
 elseif request.Revision~=p.RaceDrawRevision then return {Ok=false,Code="StaleDraw"}
 else
  local box=RaceItems.Draw.ById[request.BoxId]
  if not box or not box.IsActive then return {Ok=false,Code="InvalidDraw"} end
  local price=RaceItems.Draw.price(box,count)
  if not price then return {Ok=false,Code="InvalidDraw"} end
  if RaceDraw.odds(p.RaceOwned,box).remaining<count then return {Ok=false,Code="PoolTooSmall"} end
  if p.RaceEarnedCoins<price or p.Coins<price then return {Ok=false,Code="InsufficientPlayCoins"} end
  local items=RaceDraw.roll(p.RaceOwned,box,count,Random.new())
  if not items then return {Ok=false,Code="PoolTooSmall"} end
  receipt={Revision=request.Revision,Count=count,BoxId=box.BoxId,Items=items}
  for _,id in items do p.RaceOwned[id]=true end
  p.RaceDrawReceipts[requestId]=receipt
  p.Coins-=price;p.RaceEarnedCoins-=price;p.RaceDrawRevision+=1
  e.shopPending=true
  e.drawPending=true
  player:SetAttribute("ShopSavePending",true)
 end
 if e.shopPending and not self:flush(player) then return {Ok=false,Code="SavePending"} end
 local result=drawSnapshot(p)
 result.Code=self.store and "Saved" or "SessionOnly"
 result.Items=table.clone(receipt.Items)
 result.BoxId=receipt.BoxId
 return result
end

function Data:shop(player,action,id,equipAfter)
 if not self:ready(player) then return false,"NotReady" end
 local e=self.profiles[player]
 if e.saving or e.shopPending then return false,"Busy" end
 if type(id)~="string" or #id>80 then return false,"InvalidItem" end
 local item=Catalog.ById[id]
 local p=e.data
 if action=="Random" and id=="Victory" and type(equipAfter)=="boolean" then
  p.VictoryRandom=equipAfter
  e.shopPending=true;player:SetAttribute("ShopSavePending",true);self:publish(player,p)
  local saved=self:flush(player)
  return saved,saved and (self.store and "Saved" or "SessionOnly") or "SavePending"
 end
 if action=="EquipRaceItem" or action=="UnequipRaceItem" then
  if player:GetAttribute("Boat") then return false,"InRace" end
  local gear=RaceItems.ById[id]
  if not gear or not gear.IsGachaAvailable then return false,"InvalidItem" end
  if not p.RaceOwned[gear.Id] then return false,"NotOwned" end
  local slot=table.find(p.RaceLoadout,gear.Id)
  if action=="EquipRaceItem" then
   if slot then return false,"AlreadyEquipped" end
   if #p.RaceLoadout>=RaceItems.LoadoutLimit then return false,"LoadoutFull" end
   table.insert(p.RaceLoadout,gear.Id)
  else
   if not slot then return false,"NotEquipped" end
   table.remove(p.RaceLoadout,slot)
  end
 elseif not item then return false,"InvalidItem"
 elseif item.PaddleAnimationId and not item.Default and action~="Unequip"
  and not PaddleAnimations.isReady(PaddleAnimations.ById[id]) then return false,"AssetPending"
 elseif item.VictoryId and action~="Unequip" and (not Victory.ById[item.VictoryId] or not Victory.ById[item.VictoryId].IsEnabled or Victory.ById[item.VictoryId].AssetStatus~="Approved") then return false,"AssetPending"
 elseif action=="Buy" then
  if not self.dailyShop then return false,"ShopUnavailable" end
  local allowed,reason=self.dailyShop:canPurchase(id)
  if not allowed then return false,reason end
  if p.Owned[id] then return false,"Owned" end
  if not item.Active then return false,"Unavailable" end
  if item.Currency~="Coins" or item.PaymentType~="Coins" then return false,"PaymentUnavailable" end
  if not natural(item.Price) then return false,"InvalidPrice" end
  if p.Coins<item.Price then return false,"InsufficientCoins" end
  p.Coins-=item.Price
  p.RaceEarnedCoins=math.min(p.RaceEarnedCoins,p.Coins)
  p.Owned[id]=true
  p.Purchases[id]={Price=item.Price,Currency=item.Currency,At=os.time()}
  if equipAfter==true then p.Equipped[item.Category]=id end
 elseif action=="Equip" or action=="Unequip" then
  if not p.Owned[id] then return false,"NotOwned" end
  if action=="Equip" then p.Equipped[item.Category]=id
  elseif p.Equipped[item.Category]==id then
   p.Equipped[item.Category]=item.Category=="PaddleAnimation" and PaddleAnimations.DefaultId or nil
  else return false,"NotEquipped" end
 else return false,"InvalidAction" end
 -- No yield between validation and mutation. Save coin debit and ownership together.
 -- An uncertain write keeps the transaction pending; never refund and risk a free item.
 e.shopPending=true
 player:SetAttribute("ShopSavePending",true)
 self:publish(player,p)
 local saved=self:flush(player)
 return saved,saved and (self.store and "Saved" or "SessionOnly") or "SavePending"
end

-- Called only by the server's MarketplaceService.ProcessReceipt handler.
function Data:receipt(player,receipt,coins)
 if not self.store then return false,"SessionOnly" end
 if type(receipt)~="table" or receipt.PlayerId~=player.UserId or not natural(receipt.ProductId)
  or type(receipt.PurchaseId)~="string" or #receipt.PurchaseId==0 or #receipt.PurchaseId>128
  or not natural(coins) or coins==0 then return false,"InvalidReceipt" end
 if not self:ready(player) then return false,"NotReady" end
 local e=self.profiles[player]
 if e.saving then return false,"Busy" end
 local p=e.data
 local previous=p.RobuxReceipts[receipt.PurchaseId]
 if previous then
  if previous.ProductId~=receipt.ProductId then return false,"ReceiptConflict" end
  if not e.shopPending then return true,"AlreadyGranted" end
  return self:flush(player),"SavePending"
 end
 if e.shopPending then return false,"Busy" end
 -- Receipt ID and coins share one profile write under the existing session lock.
 p.Coins+=coins
 p.RobuxReceipts[receipt.PurchaseId]={ProductId=receipt.ProductId,Coins=coins,At=os.time()}
 e.shopPending=true;player:SetAttribute("ShopSavePending",true)
 self:publish(player,p)
 local saved=self:flush(player)
 return saved,saved and "Saved" or "SavePending"
end

function Data:participate(player,id)
 if not self:ready(player) then return false end
 local e=self.profiles[player]
 if e.rounds[id] then return false end
 e.rounds={[id]="Started"}
 e.data.Participations+=1
 self:publish(player,e.data)
 return true
end

function Data:complete(player,id,reward,mapId,time,rank)
 if not self:ready(player) then return false end
 local e=self.profiles[player]
 if e.rounds[id]~="Started" then return false end
 e.rounds[id]="Completed"
 local p=e.data
 p.Coins+=reward.total
 p.RaceEarnedCoins+=reward.total
 if reward.eligible and reward.reason=="FINISHED" then
  p.Finishes+=1
  if rank==1 then p.Wins+=1 end
  if time and time>0 and (not p.BestTimes[mapId] or time<p.BestTimes[mapId]) then p.BestTimes[mapId]=time end
 end
 self:publish(player,p)
 return true
end

function Data:flush(player,release)
 local e=self.profiles[player]
 if not e or not e.ready or e.saving then return false end
 e.saving=true
 local snapshot=profile(e.data)
 local ownershipLost=false
 local ok,result=self:retry(function()
  if not self.store then return snapshot end
  local saved=self.store:UpdateAsync(tostring(player.UserId),function(old)
   if type(old)~="table" then ownershipLost=true;return nil end
   -- A release can commit even when its response is lost.
   if release and old.ReleasedBy==e.token and not old.Lock then return old end
   if not old.Lock or old.Lock.Token~=e.token then ownershipLost=true;return nil end
   local nextValue=profile(snapshot)
   nextValue.Lock=not release and {Token=e.token,Expires=os.time()+self.config.LeaseSeconds} or nil
   nextValue.ReleasedBy=release and e.token or nil
   return nextValue
  end)
  assert(saved,"Session ownership lost")
  return saved
 end)
 e.saving=false
 if not ok then
  if ownershipLost then e.ready=false end
  player:SetAttribute("DataStatus",ownershipLost and "SessionLost" or "SaveFailed")
  warn("Paddle data save failed",player.UserId,result)
  return false
 end
 e.shopPending=nil
 if e.drawPending then
  e.drawPending=nil
  self:publish(player,e.data)
 end
 player:SetAttribute("ShopSavePending",false)
 player:SetAttribute("DataStatus",self.store and "Ready" or "SessionOnly")
 if release then self.profiles[player]=nil end
 return true
end

function Data:release(player)
 local e=self.profiles[player]
 if not e then return true end
 e.leaving=true
 while e.loading or e.saving do task.wait(.05) end
 if self.profiles[player]~=e then return true end
 return self:flush(player,true)
end

function Data:flushAll()
 local pending=0
 for player,e in self.profiles do
  pending+=1
  task.spawn(function()
   if e.leaving then self:release(player) else self:flush(player) end
   pending-=1
  end)
 end
 local deadline=os.clock()+self.config.ShutdownSeconds
 while pending>0 and os.clock()<deadline do task.wait(.05) end
 if pending>0 then warn("Paddle data save deadline exceeded",pending) end
end

function Data:close()
 self.closing=true
 for _,e in self.profiles do e.leaving=true end
 self:flushAll()
end

local sessionOnly=game:GetService("RunService"):IsStudio() and config.StudioSessionOnly
local store=not sessionOnly and game:GetService("DataStoreService"):GetDataStore(config.StoreName) or nil
return Data.new(store)

