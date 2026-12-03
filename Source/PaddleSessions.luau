local Players=game:GetService("Players")
local Teleport=game:GetService("TeleportService")
local Http=game:GetService("HttpService")
local Messaging=game:GetService("MessagingService")
local RunService=game:GetService("RunService")
local Directory=require(script.Parent.PaddleServerDirectory)
local Sessions={}
Sessions.__index=Sessions
local function notice(player,message) if player.Parent then player:SetAttribute("SessionNotice",message) end end
local function validId(id) return type(id)=="number" and id==id and id%1==0 and id>0 end

function Sessions.new(shared,config,inLobby)
 local serverType=Directory.serverType(RunService:IsStudio(),config.StudioServerType,game.PrivateServerId,game.PrivateServerOwnerId)
 assert(serverType=="SOLO" or serverType=="DUO","Invalid server type")
 local self=setmetatable({shared=shared,config=config,inLobby=inLobby,serverType=serverType,parties={},invites={},outgoing={},pending={},last={},processing={}},Sessions)
 shared:SetAttribute("ServerType",serverType)
 self.directory=Directory.new(config)
 self.directory:start(serverType)
 -- MemoryStore is acquired lazily; unpublished Studio games can still race.
 Teleport.TeleportInitFailed:Connect(function(player,_,message,_,options)
  local transfer=self.pending[player]
  local data=options and options:GetTeleportData()
  if transfer and type(data)=="table" and data.SessionTransfer==transfer.token then self:clearTransfer(player,"Move failed: "..tostring(message)) end
 end)
 if config.CrossServerInvites and not RunService:IsStudio() then
  task.spawn(function()
   local ok,connection=pcall(function()
    return Messaging:SubscribeAsync("PaddlePartyInvitesV1",function(message)
     local data=message.Data
     if type(data)~="table" or data.job==game.JobId then return end
     local target=Players:GetPlayerByUserId(data.target)
     if target and self:available(target) and type(data.token)=="string" and data.expires>os.time() then
      self.invites[target]=data;self:showInvite(target,data)
     end
    end)
   end)
   if ok then self.subscription=connection else warn("Cross-server invitations unavailable: "..tostring(connection)) end
  end)
 end
 return self
end
function Sessions:partyOf(player) return self.parties[player] end
function Sessions:available(player)
 return player.Parent==Players and self.inLobby(player) and not self.pending[player]
end
function Sessions:publish(party)
 for _,p in party.members do
  p:SetAttribute("PartyLeader",party.leader.UserId)
  local names={};for _,member in party.members do table.insert(names,member.DisplayName) end
  p:SetAttribute("PartyMembers",table.concat(names," + "))
 end
end
function Sessions:create(player)
 if self.parties[player] then return self.parties[player] end
 local party={leader=player,members={player}}
 self.parties[player]=party;self:publish(party)
 return party
end
function Sessions:leave(player)
 local party=self.parties[player]
 if not party then return end
 -- A departing member dissolves the pair so the survivor can be matched next round.
 for _,member in party.members do
  self.parties[member]=nil;member:SetAttribute("PartyLeader",nil);member:SetAttribute("PartyMembers",nil)
 end
end
function Sessions:showInvite(target,data)
 target:SetAttribute("InviteFrom",data.sender)
 target:SetAttribute("InviteName",data.name)
 target:SetAttribute("InviteExpires",data.expires)
 notice(target,"Party invitation from "..data.name)
end
function Sessions:invite(player,id)
 for token,data in self.outgoing do if data.expires<os.time() then self.outgoing[token]=nil end end
 if (not validId(id) and not (RunService:IsStudio() and type(id)=="number" and Players:GetPlayerByUserId(id))) or id==player.UserId then return end
 local party=self.parties[player]
 if party and (party.leader~=player or #party.members>=2) then return notice(player,"Party is full, or you are not the leader.") end
 local target=Players:GetPlayerByUserId(id)
 if target and (not self:available(target) or self.parties[target]) then return notice(player,"Player is busy or already in a party.") end
 -- Local random teammates may become a party; remote invitations require friendship.
 if not target then
  local ok,friends=pcall(function() return player:IsFriendsWithAsync(id) end)
  if not ok or not friends then return notice(player,"Remote invitations require an online friend.") end
 end
 if not self:available(player) then return end
 party=self.parties[player]
 if party and (party.leader~=player or #party.members>=2) then return end
 local key="InvitePending_"..id
 if (player:GetAttribute(key) or 0)>os.time() then return notice(player,"Invitation already pending.") end
 local data={sender=player.UserId,target=id,name=player.DisplayName,token=Http:GenerateGUID(false),job=game.JobId,place=game.PlaceId,expires=os.time()+self.config.InviteSeconds}
 if game.PrivateServerId~="" then
  if game.PrivateServerOwnerId==0 then data.reserved=game.PrivateServerId else data.vip=game.PrivateServerId end
 end
 if target then
  if not self:available(target) or self.parties[target] then return end
  self:create(player);self.invites[target]=data;self:showInvite(target,data)
 else
  if RunService:IsStudio() or not self.config.CrossServerInvites then return notice(player,"Cross-server invitations require a published server.") end
  player:SetAttribute(key,data.expires)
  self:create(player);self.outgoing[data.token]=data
  local ok,err=pcall(function() Messaging:PublishAsync("PaddlePartyInvitesV1",data) end)
  if not ok then player:SetAttribute(key,nil);self.outgoing[data.token]=nil;warn(err);return notice(player,"Invitation service unavailable.") end
 end
 player:SetAttribute(key,data.expires)
 task.delay(self.config.InviteSeconds,function()
  if player.Parent and player:GetAttribute(key)==data.expires then player:SetAttribute(key,nil) end
 end)
 notice(player,"Invitation sent. Waiting for acceptance.")
end
function Sessions:join(player,data)
 local leader=Players:GetPlayerByUserId(data.sender)
 local party=leader and self.parties[leader]
 if data.target~=player.UserId or data.expires<os.time() or not party or #party.members~=1 or party.leader~=leader
  or not self:available(leader) or not self:available(player) or self.parties[player] then return notice(player,"Invitation expired or party unavailable.") end
 leader:SetAttribute("InvitePending_"..player.UserId,nil)
 table.insert(party.members,player);self.parties[player]=party
 self:publish(party);notice(player,"Party joined.");notice(leader,"Party ready.")
end
function Sessions:clearTransfer(player,message)
 local transfer=self.pending[player]
 if not transfer then return end
 for _,member in transfer.members do
  if self.pending[member]==transfer then self.pending[member]=nil;member:SetAttribute("Transferring",nil);notice(member,message) end
 end
end
function Sessions:teleport(members,placeId,options)
 local transfer={members=members,token=Http:GenerateGUID(false)}
 local data=options:GetTeleportData() or {}
 data.SessionTransfer=transfer.token;options:SetTeleportData(data)
 for _,member in members do
  if not self:available(member) then return notice(members[1],"All party members must be in the lobby.") end
 end
 for _,member in members do self.pending[member]=transfer;member:SetAttribute("Transferring",true);notice(member,"Moving server...") end
 task.delay(self.config.TransferTimeout,function()
  for _,member in members do if self.pending[member]==transfer then self:clearTransfer(member,"Move timed out. Please retry.");break end end
 end)
 local ok,err=pcall(function() Teleport:TeleportAsync(placeId,members,options) end)
 if not ok then warn("Teleport failed: "..tostring(err));self:clearTransfer(members[1],"Move failed. You remain in this server.") end
end
function Sessions:accept(player)
 local data=self.invites[player];self.invites[player]=nil
 player:SetAttribute("InviteFrom",nil)
 if not data or data.expires<os.time() or self.parties[player] then return notice(player,"Invitation expired.") end
 if data.job==game.JobId then self:join(player,data)
 else
  if data.place~=self.config.PlaceId then return notice(player,"Friend is using an old place. Rejoin the main game.") end
  local options=Instance.new("TeleportOptions")
  if data.reserved then
   local ok,admission=pcall(function() return self.directory:admit({player.UserId},data.reserved) end)
   if not ok then warn(admission) end
   if not ok or not admission then return notice(player,"Friend's DUO server is full or unavailable.") end
   options.ReservedServerId=data.reserved
  elseif data.vip then options.VipServerId=data.vip
  else options.ServerInstanceId=data.job end
  options:SetTeleportData({PartyInvite=data.token})
  self:teleport({player},data.place,options)
 end
end
function Sessions:switch(player,target)
 if target~="SOLO" and target~="DUO" then return end
 if target==self.serverType then return notice(player,"Already in "..target..".") end
 local placeId=self.config.PlaceId
 if not placeId or placeId<=0 then return notice(player,"Set SessionConfig.PlaceId to the published start place.") end
 if RunService:IsStudio() then return notice(player,"Test server travel in the published Roblox game; StudioServerType selects local mode.") end
 local party=self.parties[player]
 if party and party.leader~=player then return notice(player,"Only the party leader can move the party.") end
 local members=party and table.clone(party.members) or {player}
 for _,member in members do if not self:available(member) then return notice(player,"All party members must be in the lobby.") end end
 local options=Instance.new("TeleportOptions")
 if target=="DUO" then
  local ids={};for _,member in members do table.insert(ids,member.UserId) end
  local ok,admission=pcall(function() return self.directory:admit(ids) end)
  if not ok then warn(admission);return notice(player,"DUO matchmaking unavailable. Please retry.") end
  options.ReservedServerId=admission.route
 else options.ForcePublicServer=true end
 if party then
  local token=Http:GenerateGUID(false);local ids={}
  for _,member in members do table.insert(ids,member.UserId) end
  local ok,err=pcall(function() game:GetService("MemoryStoreService"):GetHashMap("PaddlePartyTransfersV1"):SetAsync(token,{ids=ids,leader=player.UserId,place=placeId},self.config.TransferTimeout+self.config.PartyArrivalSeconds) end)
  if not ok then warn(err);return notice(player,"Cannot safely transfer party; try again later.") end
  options:SetTeleportData({PartyTicket=token})
 end
 if self.parties[player]~=party or not self:available(player) then return end
 self:teleport(members,placeId,options)
end
function Sessions:added(player)
 task.spawn(function()
  local data=player:GetJoinData().TeleportData
  if type(data)~="table" then return end
  if type(data.PartyInvite)=="string" then
   local invite=self.outgoing[data.PartyInvite]
   if invite and invite.target==player.UserId then self.outgoing[data.PartyInvite]=nil;self:join(player,invite) end
  elseif type(data.PartyTicket)=="string" then
   player:SetAttribute("PartyArriving",true)
   local ok,ticket=pcall(function() return game:GetService("MemoryStoreService"):GetHashMap("PaddlePartyTransfersV1"):GetAsync(data.PartyTicket) end)
   if not ok then warn(ticket) end
   if not ok or type(ticket)~="table" or ticket.place~=game.PlaceId or not table.find(ticket.ids,player.UserId) then player:SetAttribute("PartyArriving",nil);return end
   local deadline=os.clock()+self.config.PartyArrivalSeconds
   repeat
    local members={}
    for _,id in ticket.ids do local p=Players:GetPlayerByUserId(id);if p then table.insert(members,p) end end
    if #members==#ticket.ids then
     local leader=Players:GetPlayerByUserId(ticket.leader)
     if leader and not self.parties[leader] then
      local party={leader=leader,members=members}
      for _,p in members do self.parties[p]=party;p:SetAttribute("PartyArriving",nil) end
      self:publish(party)
     end
     player:SetAttribute("PartyArriving",nil);return
    end
    task.wait(.25)
   until not player.Parent or os.clock()>=deadline
   player:SetAttribute("PartyArriving",nil);notice(player,"Party arrival incomplete; available for matching.")
  end
 end)
end
function Sessions:request(player,action,value)
 if type(action)~="string" or self.processing[player] or not self:available(player) then return end
 local now=os.clock()
 if now-(self.last[player] or -math.huge)<self.config.RequestInterval then return end
 self.last[player]=now
 self.processing[player]=true
 local ok,err=pcall(function()
 if action=="Switch" then self:switch(player,value)
 elseif action=="Create" then self:create(player)
 elseif action=="Invite" then self:invite(player,value)
 elseif action=="Accept" then self:accept(player)
 elseif action=="Decline" then
  local invite=self.invites[player]
  local sender=invite and Players:GetPlayerByUserId(invite.sender)
  if sender then sender:SetAttribute("InvitePending_"..player.UserId,nil) end
  self.invites[player]=nil;player:SetAttribute("InviteFrom",nil)
 elseif action=="Leave" then self:leave(player) end
 end)
 self.processing[player]=nil
 if not ok then warn("Session request failed: "..tostring(err));notice(player,"Request failed. Please retry.") end
end
function Sessions:remove(player)
 self:leave(player);self.invites[player]=nil;self.last[player]=nil;self.pending[player]=nil
 for token,data in self.outgoing do if data.sender==player.UserId or data.expires<os.time() then self.outgoing[token]=nil end end
end
return Sessions
