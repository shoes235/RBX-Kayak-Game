local config=require(game.ReplicatedStorage.PaddlePanic.DataConfig)
local HttpService=game:GetService("HttpService")
local Catalog=require(game.ReplicatedStorage.PaddlePanic.ShopCatalog)
local Victory=require(game.ReplicatedStorage.PaddlePanic.VictoryEmoteData)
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
 for _,item in Catalog.Items do if item.Default then result.Owned[item.Id]=true end end
 if value.Version==1 then
  for _,category in Catalog.Categories do result.Equipped[category.Id]=category.Default end
 end
 return result
end

function Data.new(store,settings,dailyShop)
 return setmetatable({store=store,config=settings or config,profiles={},closing=false,dailyShop=dailyShop},Data)
end

function Data:publish(player,p)
 for _,key in {"Coins","Participations","Finishes","Wins"} do player:SetAttribute(key,p[key]) end
 player:SetAttribute("BestTimes",HttpService:JSONEncode(p.BestTimes))
 player:SetAttribute("ShopInventory",HttpService:JSONEncode({Owned=p.Owned,Equipped=p.Equipped,VictoryRandom=p.VictoryRandom}))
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
 if not item then return false,"InvalidItem" end
 if item.VictoryId and action~="Unequip" then
  local emote=Victory.ById[item.VictoryId]
  if not emote or not emote.IsEnabled or emote.AssetStatus~="Approved" then return false,"AssetPending" end
 end
 if action=="Buy" then
  if not self.dailyShop then return false,"ShopUnavailable" end
  local allowed,reason=self.dailyShop:canPurchase(id)
  if not allowed then return false,reason end
  if p.Owned[id] then return false,"Owned" end
  if not item.Active then return false,"Unavailable" end
  if item.Currency~="Coins" or item.PaymentType~="Coins" then return false,"PaymentUnavailable" end
  if not natural(item.Price) then return false,"InvalidPrice" end
  if p.Coins<item.Price then return false,"InsufficientCoins" end
  p.Coins-=item.Price
  p.Owned[id]=true
  p.Purchases[id]={Price=item.Price,Currency=item.Currency,At=os.time()}
  if equipAfter==true then p.Equipped[item.Category]=id end
 elseif action=="Equip" or action=="Unequip" then
  if not p.Owned[id] then return false,"NotOwned" end
  if action=="Equip" then p.Equipped[item.Category]=id
  elseif p.Equipped[item.Category]==id then p.Equipped[item.Category]=nil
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

