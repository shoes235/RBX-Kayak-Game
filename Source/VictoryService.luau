local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local Shared=game.ReplicatedStorage.PaddlePanic
local Emotes=require(Shared.VictoryEmoteData)
local Config=require(Shared.VictoryConfig)
local Service={}
Service.__index=Service
function Service.new(data,shared,settings,definitions)
 local self=setmetatable({data=data,shared=shared,config=settings or Config,emotes=definitions or Emotes,last={},connections={}},Service)
 table.insert(self.connections,shared.VictoryRequest.OnServerEvent:Connect(function(player,action,token) self:request(player,action,token) end))
 table.insert(self.connections,Players.PlayerRemoving:Connect(function(player)
  self.last[player]=nil
  if self.offer and (self.offer.owner==player or self.offer.partner==player) then local offer=self.offer;self.offer=nil;self:startSolo(offer.owner==player and offer.partner or offer.owner,offer.roundId) end
  if self.active then for _,id in self.active.UserIds do if id==player.UserId then self:stop();break end end end
 end))
 table.insert(self.connections,shared:GetAttributeChangedSignal("Phase"):Connect(function() if shared:GetAttribute("Phase")~="Results" then self:stop() end end))
 return self
end
function Service:select(player,mode)
 if not player or not self.data:ready(player) then return nil end
 local p=self.data.profiles[player].data
 local id=p.Equipped.Victory
 if not p.VictoryRandom and id and p.Owned[id] and not self.emotes.ById[id] then return nil end
 if p.VictoryRandom then
  local choices={}
  for owned in p.Owned do if self.emotes.isAvailable(owned,mode) then table.insert(choices,owned) end end
  table.sort(choices)
  if #choices>0 then id=choices[Random.new():NextInteger(1,#choices)] end
 end
 if id and p.Owned[id] and self.emotes.isAvailable(id,mode) then return id end
 local fallback=self.emotes.DefaultId
 return self.emotes.isAvailable(fallback,"Solo") and fallback or nil
end
function Service:stop()
 self.offer=nil;self.active=nil
 self.shared:SetAttribute("VictoryPresentation",nil)
 self.shared.VictoryEvent:FireAllClients("Stop")
 if self.actorConnections then for _,c in self.actorConnections do c:Disconnect() end end
 self.actorConnections={}
end
function Service:start(id,members,roundId)
 if self.shared:GetAttribute("Phase")~="Results" or not id then return end
 local emote=self.emotes.ById[id];if not emote then return end
 local live={}
 for _,p in members do if p.Parent==Players and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then table.insert(live,p) end end
 if #live==0 then return end
 if emote.Mode=="Duo" and #live<2 then self:startSolo(live[1],roundId);return end
 self:stop()
 local ids={};for _,p in live do table.insert(ids,p.UserId) end
 local packet={Token=Http:GenerateGUID(false),RoundId=roundId,Id=id,UserIds=ids,StartAt=workspace:GetServerTimeNow()+self.config.StartDelay,Duration=math.min(emote.Duration,self.config.MaxDuration)}
 self.active=packet
 for _,p in live do table.insert(self.actorConnections,p.CharacterRemoving:Connect(function() if self.active==packet then self:stop() end end)) end
 self.shared:SetAttribute("VictoryPresentation",Http:JSONEncode(packet))
 self.shared.VictoryEvent:FireAllClients("Start",packet)
 task.delay(packet.Duration+self.config.StartDelay,function() if self.active==packet then self:stop() end end)
end
function Service:startSolo(player,roundId)
 if player and player.Parent==Players then self:start(self:select(player,"Solo"),{player},roundId) end
end
function Service:finish(winner,roundId)
 if roundId and self.lastRoundId==roundId then return end
 self.lastRoundId=roundId
 self:stop()
 if not self.config.Enabled or not winner or not winner.race.finished or winner.race.finishRank~=1 then return end
 local members={};for _,p in winner.members do if p.Parent==Players then table.insert(members,p) end end
 local owner=members[1];if not owner then return end
 local mode=#members>=2 and "Duo" or "Solo"
 local id=self:select(owner,mode)
 -- A partner who owns a duo can offer it when the leader did not select a duo.
 if mode=="Duo" and (not id or self.emotes.ById[id].Mode~="Duo") then
  local partnerId=self:select(members[2],mode)
  if partnerId and self.emotes.ById[partnerId].Mode=="Duo" then owner=members[2];members={owner,members[1]};id=partnerId end
 end
 if id and self.emotes.ById[id].Mode=="Duo" then
  local offer={owner=owner,partner=members[2],id=id,roundId=roundId,token=Http:GenerateGUID(false),expires=workspace:GetServerTimeNow()+self.config.InviteSeconds}
  self.offer=offer
  self.shared.VictoryEvent:FireClient(offer.partner,"Invite",{Token=offer.token,Id=id,Owner=owner.DisplayName,Expires=offer.expires})
  task.delay(self.config.InviteSeconds,function() if self.offer==offer then self.offer=nil;self:startSolo(owner,roundId) end end)
 else self:start(id,members,roundId) end
end
function Service:request(player,action,token)
 if type(action)~="string" or type(token)~="string" or #token>80 then return end
 local now=workspace:GetServerTimeNow()
 if now-(self.last[player] or -math.huge)<self.config.RequestInterval then return end
 self.last[player]=now
 local offer=self.offer
 if (action=="Accept" or action=="Decline") and offer and offer.partner==player and offer.token==token and now<=offer.expires then
  self.offer=nil
  if action=="Accept" then self:start(offer.id,{offer.owner,player},offer.roundId) else self:startSolo(offer.owner,offer.roundId) end
 end
 -- Skip is intentionally local: a spectator cannot cancel everybody else's presentation.
end
function Service:destroy() self:stop();for _,c in self.connections do c:Disconnect() end end
return Service
