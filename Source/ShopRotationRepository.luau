local Repository={}
Repository.__index=Repository

function Repository.new(store,config,waitFn)
 return setmetatable({store=store,config=config,wait=waitFn or task.wait},Repository)
end

function Repository:retry(callback)
 local message
 for attempt=1,self.config.Attempts do
  local ok,value=pcall(callback)
  if ok then return value end
  message=value
  if attempt<self.config.Attempts then self.wait(self.config.RetryDelay*2^(attempt-1)) end
 end
 error(tostring(message),0)
end

function Repository:validate(record,period)
 assert(type(record)=="table" and record.Version==self.config.DataVersion,"Unsupported daily shop data")
 assert(record.RotationID==period.RotationID and record.StartsAt==period.StartsAt and record.EndsAt==period.EndsAt,"Invalid rotation period")
 assert(type(record.ItemIds)=="table","Invalid daily shop items")
 local seen={}
 for _,id in record.ItemIds do
  assert(type(id)=="string" and not seen[id],"Invalid or duplicate daily shop ID")
  seen[id]=true
 end
 return record
end

function Repository:resolve(period,previousPeriod,build)
 local key="Rotation:"..period.RotationID
 local existing=self:retry(function() return self.store:GetAsync(key) end)
 if existing then return self:validate(existing,period) end
 local previous=self:retry(function() return self.store:GetAsync("Rotation:"..previousPeriod.RotationID) end)
 if previous then self:validate(previous,previousPeriod) end
 local candidate={
  Version=self.config.DataVersion,RotationID=period.RotationID,
  StartsAt=period.StartsAt,EndsAt=period.EndsAt,
  ItemIds=build(previous and previous.ItemIds or {}),
 }
 self:validate(candidate,period)
 -- The callback may run repeatedly. Never re-roll or replace an existing record.
 local confirmed=self:retry(function()
  return self.store:UpdateAsync(key,function(old)
   if old then self:validate(old,period);return old end
   return candidate
  end)
 end)
 return self:validate(confirmed,period)
end
return Repository
