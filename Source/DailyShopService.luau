local Selector=require(script.Parent.ShopRotationSelector)
local Service={}
Service.__index=Service

function Service.new(catalog,config,repository,clock,onChanged)
 assert(config.ItemCount>0 and config.ItemCount%1==0,"Invalid daily item count")
 assert(config.PeriodSeconds>0 and config.ResetHour>=0 and config.ResetHour<24,"Invalid shop schedule")
 local minimum=0
 for _,limit in config.CategoryLimits do
  assert((limit.Min or 0)>=0 and limit.Max>=(limit.Min or 0),"Invalid category limits")
  minimum+=limit.Min or 0
 end
 assert(minimum<=config.ItemCount,"Category minimums exceed daily item count")
 return setmetatable({catalog=catalog,config=config,repository=repository,
  clock=clock or os.time,onChanged=onChanged,rotation=nil,refreshing=false,retryAt=0},Service)
end

function Service:refresh()
 local now=self.clock()
 local period=Selector.period(now,self.config)
 if self.rotation and self.rotation.RotationID==period.RotationID then return true end
 if self.refreshing or now<self.retryAt then return false end
 self.refreshing=true
 local ok,result=pcall(function()
  return self.repository:resolve(period,Selector.period(period.StartsAt-1,self.config),function(previous)
   return Selector.select(self.catalog.Items,self.config,period.Index+self.config.SeedSalt,previous)
  end)
 end)
 self.refreshing=false
 if not ok then
  self.retryAt=self.clock()+self.config.FailureRetrySeconds
  self.lastError=tostring(result)
  return false
 end
 -- A slow write crossing midnight must not publish expired inventory.
 if self.clock()>=result.EndsAt then return false end
 self.rotation=result;self.lastError=nil;self.retryAt=0
 if self.onChanged then self.onChanged(result) end
 return true
end

function Service:canPurchase(id)
 local item=self.catalog.ById[id]
 if not item then return false,"InvalidItem" end
 if not Selector.eligible(item) then return false,"Unavailable" end
 local now=self.clock()
 local rotation=self.rotation
 if not rotation then return false,"ShopUnavailable" end
 if now<rotation.StartsAt or now>=rotation.EndsAt then return false,"RotationExpired" end
 if not table.find(rotation.ItemIds,id) then return false,"NotInDailyShop" end
 return true
end
return Service
