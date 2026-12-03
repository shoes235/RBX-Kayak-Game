local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local RunService=game:GetService("RunService")
local Directory={}
Directory.__index=Directory

function Directory.serverType(studio,studioType,privateId,ownerId)
 if studio then return studioType end
 return privateId~="" and ownerId==0 and "DUO" or "SOLO"
end

-- Expiring admission leases include players still in transit, not only occupants.
function Directory.occupancy(row,now)
 local users={}
 for _,id in row.players do users[tostring(id)]=true end
 for token,claim in row.claims do
  if claim.expires<=now then row.claims[token]=nil
  else for _,id in claim.ids do users[tostring(id)]=true end end
 end
 local count=0;for _ in users do count+=1 end
 return count,users
end
function Directory.claim(row,ids,token,now,lifetime)
 if not row or row.expires<=now then return nil end
 local count,users=Directory.occupancy(row,now)
 for _,id in ids do if not users[tostring(id)] then count+=1;users[tostring(id)]=true end end
 if count>row.capacity then return nil end
 row.claims[token]={ids=ids,expires=now+lifetime}
 return row,count
end
function Directory.new(config)
 assert(config.DuoCapacity>=2 and config.DuoCapacity<=Players.MaxPlayers,"Invalid DuoCapacity")
 assert(config.DirectoryLifetime>config.DirectoryHeartbeat*2,"Directory lifetime too short")
 return setmetatable({config=config,closed=false},Directory)
end
function Directory:store()
 return game:GetService("MemoryStoreService"):GetSortedMap("PaddleDuoV2_"..self.config.PlaceId)
end
function Directory:admit(ids,route)
 local map=self:store()
 local token=Http:GenerateGUID(false)
 local function claim(key)
  local row=map:UpdateAsync(key,function(old)
   return Directory.claim(old,ids,token,os.time(),self.config.AdmissionLifetime)
  end,self.config.DirectoryLifetime)
  if row and row.claims[token] then return {route=key,token=token} end
 end
 if route then return claim(route) end
 -- Fill existing servers first; atomic claims prevent simultaneous overbooking.
 for _,item in map:GetRangeAsync(Enum.SortDirection.Descending,100) do
  local count=Directory.occupancy(item.value,os.time())
  if item.value.expires>os.time() and count+#ids<=item.value.capacity then
   local result=claim(item.key)
   if result then return result end
  end
 end
 local key=Http:GenerateGUID(false)
 local now=os.time()
 local row={players={},claims={},capacity=self.config.DuoCapacity,expires=now+self.config.DirectoryLifetime}
 local result,count=Directory.claim(row,ids,token,now,self.config.AdmissionLifetime)
 assert(result,"Party exceeds DUO capacity")
 map:SetAsync(key,result,self.config.DirectoryLifetime,count)
 return {route=key,token=token}
end
function Directory:heartbeat()
 local ids={};for _,player in Players:GetPlayers() do table.insert(ids,player.UserId) end
 local now=os.time()
 self:store():UpdateAsync(game.PrivateServerId,function(row)
  row=row or {claims={}}
  row.players=ids;row.capacity=self.config.DuoCapacity
  row.expires=now+self.config.DirectoryLifetime
  return row,Directory.occupancy(row,now)
 end,self.config.DirectoryLifetime)
end
function Directory:start(serverType)
 if RunService:IsStudio() or serverType~="DUO" or game.PlaceId~=self.config.PlaceId then return end
 task.spawn(function()
  while not self.closed do
   local ok,err=pcall(function() self:heartbeat() end)
   if not ok then warn("DUO directory heartbeat: "..tostring(err)) end
   task.wait(self.config.DirectoryHeartbeat)
  end
 end)
 game:BindToClose(function()
  self.closed=true
  local ok,err=pcall(function() self:store():RemoveAsync(game.PrivateServerId) end)
  if not ok then warn("DUO directory cleanup: "..tostring(err)) end
 end)
end
return Directory
