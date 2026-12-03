-- Run in Edit mode on the 16-item integration place. Validate every source before writing.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local scripts = game.ServerScriptService
local pending = {}
local function replace(object, before, after)
 local source = pending[object] or object.Source:gsub("\r", "")
 if source:find(after, 1, true) then return end
 local first, last = source:find(before, 1, true)
 assert(first and not source:find(before, last + 1, true), "Unexpected source: " .. object:GetFullName())
 pending[object] = source:sub(1, first - 1) .. after .. source:sub(last + 1)
end
local server = scripts.PaddleServer
local physics = scripts.PaddlePhysics
local data = scripts.PaddleData
local setup = "local function setup(player)"
replace(server, setup, [====[
local departedCrew = {}
local releasingProfile = {}
local function rememberDeparture(player,boat,reward)
 if not boat or not active[boat] or boat.race.finished or boat.race.dnf or boat.roundId~=roundId then return false end
 local slot=boat.members[1]==player and 1 or boat.members[2]==player and 2
 if not slot or not boat.members[3-slot] then return false end
 boat.returningCrew=boat.returningCrew or {}
 boat.returningCrew[slot]=player.UserId
 local prior=boat.rejoinCredits and boat.rejoinCredits[player] or 0
 departedCrew[player.UserId]={boat=boat,slot=slot,roundId=roundId,loadout=boat.loadouts[player],
  contribution=boat.contributions[player],counted=round.phase=="Playing",paid=prior+(reward and reward.credited or 0)}
 boat.contributions[player]=nil
 boat.rewards[player]=nil
 if boat.rejoinCredits then boat.rejoinCredits[player]=nil end
 return true
end

local function restoreCrew(player)
 local ticket=departedCrew[player.UserId]
 if not ticket or not round or ticket.roundId~=roundId or player.Parent~=Players or not Data:ready(player) then return false end
 if round.phase~="Preparing" and round.phase~="Loading" and round.phase~="Preview"
  and round.phase~="Starting" and round.phase~="Playing" then return false end
 local boat,slot=ticket.boat,ticket.slot
 local r=physics.players[player]
 if not r or r.character~=player.Character or r.humanoid.Health<=0 or kayaks[player] or not active[boat]
  or boat.race.finished or boat.race.dnf or not boat.members[3-slot] or boat.members[slot]
  or not boat.returningCrew or boat.returningCrew[slot]~=player.UserId then return false end
 local seat=boat.model:FindFirstChild("Seat"..slot)
 if not seat or seat.Occupant or boat.reservations[slot] then return false end
 -- All conditions above are non-yielding. Consume this claim before restoring crew state.
 departedCrew[player.UserId]=nil
 boat.returningCrew[slot]=nil
 boat.members[slot]=player
 boat.loadouts[player]=ticket.loadout
 boat.contributions[player]=ticket.contribution
 boat.rejoinCredits=boat.rejoinCredits or {}
 boat.rejoinCredits[player]=ticket.paid
 kayaks[player]=boat
 player:SetAttribute("Boat",boat.model.Name)
 spectators:set(player,false)
 r.humanoid.JumpHeight=0
 r.humanoid.JumpPower=0
 physics:assign(player,boat)
 if not physics:board(r,boat,slot) then physics:recover(r,true) end
 boat.model:SetAttribute("PartnerConnected",true)
 if round.phase=="Playing" then Data:participate(player,roundId,ticket.counted) end
 return true
end

local function setup(player)]====])
replace(server, [====[   physics:assign(player,boat)
   physics:recoverBoat(boat)
  else
   dock(player)]====], [====[   physics:assign(player,boat)
   local slot=boat.members[1]==player and 1 or 2
   if not physics:board(physics.players[player],boat,slot) then physics:recover(physics.players[player],true) end
  elseif not restoreCrew(player) then
   dock(player)]====])
replace(server, " task.spawn(function() Data:load(player) end)", [====[ task.spawn(function()
  while releasingProfile[player.UserId] and player.Parent==Players do task.wait(.1) end
  if player.Parent==Players and Data:load(player) then restoreCrew(player) end
 end)]====])
replace(server, [====[Players.PlayerRemoving:Connect(function(player)
 local boat=kayaks[player]
 if boat and boat.contributions then Rewards.settle(Data,boat,player,not boat.race.finished) end]====], [====[Players.PlayerRemoving:Connect(function(player)
 local boat=kayaks[player]
 if boat and boat.contributions then
  local reward=Rewards.settle(Data,boat,player,not boat.race.finished)
  rememberDeparture(player,boat,reward)
 end
 -- A reconnect must wait until the outgoing session has released the datastore lease.
 local ownsProfile=Data:ready(player)
 if ownsProfile then releasingProfile[player.UserId]=player end]====])
replace(server, " Data:release(player)\nend)\nfor _,player in Players:GetPlayers() do setup(player) end", [====[ local ok,result=pcall(function() return Data:release(player) end)
 if releasingProfile[player.UserId]==player then releasingProfile[player.UserId]=nil end
 if not ok or not result then warn("Profile release failed",player.UserId,result) end
end)
for _,player in Players:GetPlayers() do setup(player) end]====])
replace(server, "   old.members[slot] = nil\n   local occupant", "   old.members[slot] = nil\n   old.model[\"Seat\"..slot]:SetAttribute(\"CrewUserId\",nil)\n   local occupant")
replace(server, "  table.clear(active)\n  unbindBoxes()", "  table.clear(active)\n  table.clear(departedCrew)\n  unbindBoxes()")
replace(physics, " if boat.capsized or target.Occupant or boat.reservations[slot] then return false end",
 " if boat.capsized or target.Occupant or boat.reservations[slot] or (boat.returningCrew and boat.returningCrew[slot] and boat.returningCrew[slot]~=player.UserId) then return false end")
replace(physics, 'boat.model["Seat"..i].BoardPrompt.Enabled=not boat.capsized and boat.model["Seat"..i].Occupant==nil end',
 'boat.model["Seat"..i].BoardPrompt.Enabled=not boat.capsized and boat.model["Seat"..i].Occupant==nil and not (boat.returningCrew and boat.returningCrew[i]) end')
replace(data, "function Data:participate(player,id)", "function Data:participate(player,id,alreadyCounted)")
replace(data, ' e.rounds={[id]="Started"}\n e.data.Participations+=1\n self:publish(player,e.data)',
 ' e.rounds={[id]="Started"}\n if not alreadyCounted or not self.store then e.data.Participations+=1 end\n self:publish(player,e.data)')
replace(scripts.PaddleRewards,
 ' local ok=data:complete(player,boat.roundId,r,boat.recordKey or boat.mapId,time,boat.race.finishRank)',
 [====[ local prior=boat.rejoinCredits and boat.rejoinCredits[player] or 0
 local payment=table.clone(r)
 payment.total=math.max(0,r.total-prior)
 local ok=data:complete(player,boat.roundId,payment,boat.recordKey or boat.mapId,time,boat.race.finishRank)
 r.credited=ok and payment.total or 0]====])

local changed = 0
for object, source in pending do object.Source = source; changed += 1 end
return changed
