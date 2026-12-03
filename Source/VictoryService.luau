local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local Shared=game.ReplicatedStorage.PaddlePanic
local Emotes=require(Shared.VictoryEmoteData)
local Config=require(Shared.VictoryConfig)
local Service={}
Service.__index=Service
function Service.new(data,shared,settings,definitions)
 local self=setmetatable({data=data,shared=shared,config=settings or Config,emotes=definitions or Emotes,last={},connections={},offers={}},Service)
 table.insert(self.connections,shared.VictoryRequest.OnServerEvent:Connect(function(player,action,token) self:request(player,action,token) end))
 table.insert(self.connections,Players.PlayerRemoving:Connect(function(player)
  self.last[player]=nil
  for token,offer in self.offers do
   if offer.owner==player or offer.partner==player then self.offers[token]=nil;offer.entry.Id=self:select(offer.owner==player and offer.partner or offer.owner,"Solo") end
  end
  if self.active then for _,entry in self.active.Entries do for _,id in entry.UserIds do if id==player.UserId then self:stop();return end end end end
 end))
 table.insert(self.connections,shared:GetAttributeChangedSignal("Phase"):Connect(function() if shared:GetAttribute("Phase")~="Results" then self:stop() end end))
 return self
end
-- Only server-finalized finish ranks are eligible. Missing ranks stay empty.
function Service.standings(boats,maxRank)
 local ranks={}
 for _,boat in boats do
  local race=boat.race
  local rank=race and race.finishRank
  if race and race.finished and type(rank)=="number" and rank%1==0 and rank>=1 and rank<=maxRank and not ranks[rank] then ranks[rank]=boat end
 end
 local result={}
 for rank=1,maxRank do if ranks[rank] then table.insert(result,{Rank=rank,Boat=ranks[rank]}) end end
 return result
end
function Service:definition(id)
 return self.emotes.ById[id] or (id==self.config.FallbackEmote.Id and self.config.FallbackEmote)
end
function Service:select(player,mode)
 if not player or not self.data:ready(player) then return nil end
 local p=self.data.profiles[player].data
 local id=p.Equipped.Victory
 if not p.VictoryRandom and id==self.config.FallbackEmote.Id and p.Owned[id] then return id end
 if p.VictoryRandom then
  local choices={}
  for owned in p.Owned do if self.emotes.isAvailable(owned,mode) then table.insert(choices,owned) end end
  table.sort(choices)
  if #choices>0 then id=choices[Random.new():NextInteger(1,#choices)] end
 end
 if id and p.Owned[id] and self.emotes.isAvailable(id,mode) then return id end
 local fallback=self.emotes.DefaultId
 return self.emotes.isAvailable(fallback,"Solo") and fallback or self.config.FallbackEmote.Id
end
function Service:stop()
 self.pending=nil;table.clear(self.offers);self.active=nil
 self.shared:SetAttribute("VictoryPresentation",nil)
 self.shared.VictoryEvent:FireAllClients("Stop")
 if self.actorConnections then for _,c in self.actorConnections do c:Disconnect() end end
 self.actorConnections={}
end
function Service:startEntries(entries,roundId)
 if self.shared:GetAttribute("Phase")~="Results" then return end
 local packets,members={},{}
 local duration=0
 for _,entry in entries do
  local live={}
  for _,p in entry.Members do if p.Parent==Players and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then table.insert(live,p) end end
  local id=entry.Id
  local emote=id and self:definition(id)
  if emote and emote.Mode=="Duo" and #live<2 then id=self:select(live[1],"Solo");emote=id and self:definition(id) end
  if emote and #live>0 then
   local ids={};for _,p in live do table.insert(ids,p.UserId);members[p]=true end
   local length=math.min(emote.Duration,self.config.MaxDuration)
   table.insert(packets,{Rank=entry.Rank,Id=id,UserIds=ids,Duration=length});duration=math.max(duration,length)
  end
 end
 self:stop()
 if #packets==0 then return end
 local packet={Token=Http:GenerateGUID(false),RoundId=roundId,Entries=packets,StartAt=workspace:GetServerTimeNow()+self.config.StartDelay,Duration=duration}
 self.active=packet
 for p in members do table.insert(self.actorConnections,p.CharacterRemoving:Connect(function() if self.active==packet then self:stop() end end)) end
 self.shared:SetAttribute("VictoryPresentation",Http:JSONEncode(packet))
 self.shared.VictoryEvent:FireAllClients("Start",packet)
 task.delay(duration+self.config.StartDelay,function() if self.active==packet then self:stop() end end)
end
function Service:start(id,members,roundId)
 self:startEntries({{Rank=1,Id=id,Members=members}},roundId)
end
function Service:startSolo(player,roundId)
 if player and player.Parent==Players then self:start(self:select(player,"Solo"),{player},roundId) end
end
function Service:finish(boats,roundId)
 if roundId and self.lastRoundId==roundId then return end
 self.lastRoundId=roundId;self:stop()
 if not self.config.Enabled or not boats then return end
 if boats.race then boats={boats} end
 local entries={}
 for _,standing in Service.standings(boats,self.config.MaxRank) do
  local members={}
  for _,p in standing.Boat.members do if p.Parent==Players then table.insert(members,p) end end
  local owner=members[1]
  if not owner then continue end
  local mode=#members>=2 and "Duo" or "Solo"
  local id=self:select(owner,mode)
  if mode=="Duo" and (not id or self:definition(id).Mode~="Duo") then
   local other=self:select(members[2],mode)
   if other and self:definition(other).Mode=="Duo" then owner=members[2];members={owner,members[1]};id=other end
  end
  local entry={Rank=standing.Rank,Members=members,Id=id};table.insert(entries,entry)
  if id and self:definition(id).Mode=="Duo" then
   local token=Http:GenerateGUID(false)
   self.offers[token]={owner=owner,partner=members[2],id=id,entry=entry,expires=workspace:GetServerTimeNow()+self.config.InviteSeconds}
   entry.Id=self:select(owner,"Solo")
   self.shared.VictoryEvent:FireClient(members[2],"Invite",{Token=token,Id=id,Owner=owner.DisplayName,Expires=self.offers[token].expires})
  end
 end
 if next(self.offers) then
  self.pending=entries
  task.delay(self.config.InviteSeconds,function() if self.pending==entries then self:startEntries(entries,roundId) end end)
 else self:startEntries(entries,roundId) end
end
function Service:request(player,action,token)
 if type(action)~="string" or type(token)~="string" or #token>80 then return end
 local now=workspace:GetServerTimeNow()
 if now-(self.last[player] or -math.huge)<self.config.RequestInterval then return end
 self.last[player]=now
 local offer=self.offers[token]
 if (action=="Accept" or action=="Decline") and offer and offer.partner==player and now<=offer.expires then
  self.offers[token]=nil
  if action=="Accept" then offer.entry.Id=offer.id end
 end
end
function Service:destroy() self:stop();for _,c in self.connections do c:Disconnect() end end
return Service
