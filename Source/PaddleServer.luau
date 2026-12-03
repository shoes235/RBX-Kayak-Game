local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local shared = game.ReplicatedStorage.PaddlePanic
local config = require(shared.KayakConfig)
local course = workspace.PaddlePanic
local Race = require(script.Parent.PaddleRace)
local raceConfig = require(shared.RaceConfig)
local finishCount = 0
local Disaster = require(script.Parent.PaddleDisasters)
local disasters
local Maps=require(script.Parent.PaddleMaps)
local MapEvents=require(script.Parent.PaddleMapEvents)
local maps=Maps.new(course,game.ServerStorage.Maps,shared)
local map
local mapEvents
local itemConfig = require(shared.ItemConfig)
local Gear = require(script.Parent.PaddleGear)
local Data = require(script.Parent.PaddleData)
local Rewards = require(script.Parent.PaddleRewards)
local dataConfig = require(shared.DataConfig)
local Victory=require(script.Parent.VictoryService).new(Data,shared)
local roundId
local timing = table.clone(require(shared.RoundConfig))
for key,value in require(shared.LoadingConfig) do timing[key]=value end
local loading=require(script.Parent.PaddleLoading).new(shared)
local modeConfig=require(shared.ModeConfig)
timing.VoteSeconds=modeConfig.VoteSeconds
timing.MapVoteSeconds=modeConfig.MapVoteSeconds
local modes=require(script.Parent.PaddleModes).new(shared,modeConfig)
local voting=require(script.Parent.PaddleVoting).new(shared,modeConfig,game.ServerStorage.Maps)
local matching=require(script.Parent.PaddleMatchmaking).new()
local template = game.ServerStorage.PaddlePanicKayak
local Physics = require(script.Parent.PaddlePhysics)
local physics = Physics.new(course)
local Coop = require(script.Parent.PaddleCoop)
local Drive = require(script.Parent.PaddleDrive)

local Kayak = {}
Kayak.__index = Kayak

function Kayak.new(player, character, lane, startsAt)
 local model = template:Clone()
 model.Name = tostring(player.UserId)
 local start = map.Start.CFrame*CFrame.new(lane,0,0)
 model:PivotTo(start)
 model.Parent = course.Kayaks
 local hull = model.Hull
 hull.Anchored = false
 model.Seat1:Sit(character.Humanoid)
 hull:SetNetworkOwner(nil)
 return setmetatable({model=model, hull=hull, start=start, last={}, strokes=0, startsAt=startsAt, race=Race.new(hull,start,map.Checkpoints)}, Kayak)
end

function Kayak:stroke(player, side, now)
 local alternate = Drive.accept(self,player,side,now)
 if alternate == nil then return end
 physics:paddled(player)
 local multiplier = Coop.stroke(self,player,now,physics:occupied(self))
 local hull = self.hull
 Rewards.stroke(self,player,now)
 local speedScale,thrustScale,_,_,turnScale=modes:tuning(self,workspace:GetServerTimeNow())
 local angular = hull.AssemblyAngularVelocity
 local impulse,yaw = Drive.motion(hull.CFrame.LookVector,hull.AssemblyLinearVelocity,angular.Y,side,alternate,multiplier,speedScale,thrustScale,turnScale)
 hull:ApplyImpulse(impulse*hull.AssemblyMass)
 hull.AssemblyAngularVelocity = Vector3.new(angular.X,yaw,angular.Z)
 self.strokes += 1
 self.model:SetAttribute("Strokes", self.strokes)
 self.model:SetAttribute(side.."StrokeAt", workspace:GetServerTimeNow())
 player:SetAttribute(side.."PaddleAt", workspace:GetServerTimeNow())
end


function Kayak:update()
 Coop.expire(self,os.clock(),physics:occupied(self))
 local hull = self.hull
 local p = hull.Position
 local v = hull.AssemblyLinearVelocity
 local angular = hull.AssemblyAngularVelocity
 local current = physics:current(p)+modes:current(p)
 local _,_,waterScale,angularScale=modes:tuning(self,workspace:GetServerTimeNow())
 local flat = v * Vector3.new(1,0,1)
 local mass = hull.AssemblyMass
 local lift = 0
 local waterHeight = physics:waterHeight(p)
 if p.Y < waterHeight + 1.8 then
  lift = math.max(0, workspace.Gravity + (waterHeight-p.Y)*config.VerticalSpring-v.Y*config.VerticalDrag)
 end
 hull.WaterForce.Force = mass*((current-flat)*config.WaterDrag*waterScale+Vector3.yAxis*lift)
 local righting = hull.CFrame.UpVector:Cross(Vector3.yAxis)*config.UprightStrength
 local balance=self.balanceItem
 if balance and workspace:GetServerTimeNow()<balance.expires then
  righting*=1+balance.item.EffectParameters.Resistance
  angularScale*=1+balance.item.EffectParameters.Resistance
 end
 hull.WaterTorque.Torque = mass*((self.capsized and Vector3.zero or righting)-angular*config.AngularDrag*angularScale)
end


local kayaks = {}
local active = {}
local round
local lobby=workspace.PaddleLobby
local function dock(player)
 local char=player.Character
 if not char or not char:FindFirstChild("HumanoidRootPart") then return end
 char:PivotTo(lobby.LobbySpawn.CFrame+Vector3.new(0,5,0))
 char.HumanoidRootPart.AssemblyLinearVelocity=Vector3.zero
end
local spectators = require(script.Parent.PaddleSpectators).new(shared,require(shared.SpectatorConfig),dock)
local lastModeChange = {}
local sessions=require(script.Parent.PaddleSessions).new(shared,require(shared.SessionConfig),function(player)
 local phase=shared:GetAttribute("Phase")
 return not kayaks[player] and (phase=="WaitingForPlayers" or phase=="Intermission" or phase=="ModeVote" or phase=="MapVote")
end)
if sessions.serverType=="DUO" then timing.MinimumPlayers=2 end
shared.SessionAction.OnServerEvent:Connect(function(player,action,value)
 if action=="Vote" then
  if voting.kind==round.phase and not player:GetAttribute("Transferring") and os.clock()-(lastModeChange[player] or -math.huge)>.2 then
   lastModeChange[player]=os.clock();voting:cast(player,value)
  end
 else sessions:request(player,action,value) end
end)

local function remove(player)
 spectators:remove(player)
 physics:clear(player)
 player:SetAttribute("Boat",nil)
 local old = kayaks[player]
 if not old then return end
 kayaks[player] = nil
 for slot,member in old.members do
  if member == player then
   old.members[slot] = nil
   old.model["Seat"..slot]:SetAttribute("CrewUserId",nil)
   local occupant = old.model["Seat"..slot].Occupant
   if occupant then occupant.Sit = false end
  end
 end
 old.loadouts[player] = nil
 old.last[player] = nil
 old.balanceLast[player] = nil
 old.model:SetAttribute("ControlMode","Solo")
 old.pending = nil
 old.combo = 0
 old.model:SetAttribute("PartnerConnected",false)
 old.model:SetAttribute("Combo",0)
 old.model:SetAttribute("Sync","")
 if not next(old.members) then
  old.race.dnf=not old.race.finished
  old.model:SetAttribute("RaceStatus",old.race.finished and "Finished" or "DNF")
  Gear.clear(old)
  physics:removeBoat(old)
  old.hull.Anchored=true
 end
end

local function launch(player, partner, startsAt, lane)
 local character = player.Character
 if not character or not character:FindFirstChild("HumanoidRootPart") then return end
 character:PivotTo(map.Start.CFrame*CFrame.new(lane,3,1.8))
 local boat = Kayak.new(player, character, lane, startsAt)
 active[boat] = true
 boat.peakSpeed=0
 boat.capsizes=0
 boat.pairedStrokes=0
 physics:attachBoat(boat)
 boat.model:SetAttribute("StartsAt",boat.startsAt)
 boat.members = {player,partner}
 boat.loadouts = {}
 boat.nextItemSeat = 1
 for _,member in boat.members do
  boat.loadouts[member] = Gear.pool(modes.mode,Data:getRaceLoadout(member))
 end
 boat.roundId=roundId
 boat.mapId=shared:GetAttribute("MapId")
 boat.recordKey=table.concat({sessions.serverType,modes.mode,boat.mapId,modes.modifier or "None"},"/")
 boat.model:SetAttribute("GameMode",modes.mode)
 boat.model:SetAttribute("Modifier",modes.modifier)
 local names={player.DisplayName};if partner then table.insert(names,partner.DisplayName) end
 boat.model:SetAttribute("TeamNames",table.concat(names," + "))
 Rewards.begin(boat)
 boat.model:SetAttribute("RaceStatus","Racing")
 boat.hull.Anchored=true
 for _,member in boat.members do
  member.Character.Humanoid.JumpHeight=0
  member.Character.Humanoid.JumpPower=0
 end
 boat.model:SetAttribute("PartnerConnected",partner~=nil)
 boat.model:SetAttribute("Mode",partner and "Duo" or "Solo")
 kayaks[player] = boat
 player:SetAttribute("Boat",boat.model.Name)
 physics:assign(player,boat)
 if partner then
  partner.Character:PivotTo(map.Start.CFrame*CFrame.new(lane,3,-1.8))
  boat.model.Seat2:Sit(partner.Character.Humanoid)
  kayaks[partner] = boat
  partner:SetAttribute("Boat",boat.model.Name)
  physics:assign(partner,boat)
 end
end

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

local function setup(player)
 player.RespawnLocation=lobby.LobbySpawn
 sessions:added(player)
 if round and (round.phase=="Playing" or round.phase=="Starting") then spectators:set(player,true) end
 local function characterAdded(character)
  local humanoid = character:WaitForChild("Humanoid")
  character:WaitForChild("HumanoidRootPart")
  if player.Character ~= character or not player.Parent then return end
  physics:register(player,character)
  local boat=kayaks[player]
  if boat and not boat.race.finished and not boat.race.dnf then
   physics:assign(player,boat)
   local slot=boat.members[1]==player and 1 or 2
   if not physics:board(physics.players[player],boat,slot) then physics:recover(physics.players[player],true) end
  elseif not restoreCrew(player) then
   dock(player)
  end
 end
 task.spawn(function()
  while releasingProfile[player.UserId] and player.Parent==Players do task.wait(.1) end
  if player.Parent==Players and Data:load(player) then restoreCrew(player) end
 end)
 player.CharacterAdded:Connect(characterAdded)
 if player.Character then task.spawn(characterAdded,player.Character) end
end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(player)
 local boat=kayaks[player]
 if boat and boat.contributions then
  local reward=Rewards.settle(Data,boat,player,not boat.race.finished)
  rememberDeparture(player,boat,reward)
 end
 -- A reconnect must wait until the outgoing session has released the datastore lease.
 local ownsProfile=Data:ready(player)
 if ownsProfile then releasingProfile[player.UserId]=player end
 remove(player)
 physics:unregister(player)
 lastModeChange[player] = nil
 sessions:remove(player);matching:remove(player);voting:remove(player)
 local ok,result=pcall(function() return Data:release(player) end)
 if releasingProfile[player.UserId]==player then releasingProfile[player.UserId]=nil end
 if not ok or not result then warn("Profile release failed",player.UserId,result) end
end)
for _,player in Players:GetPlayers() do setup(player) end
game:BindToClose(function() Data:close() end)
task.spawn(function()
 while not Data.closing do
  task.wait(dataConfig.AutosaveSeconds)
  if not Data.closing then Data:flushAll() end
 end
end)
shared.Action.OnServerEvent:Connect(function(player, side, direction)
 local now = os.clock()
 if spectators:request(player,side,kayaks[player],round.phase,now) then return end
 if player:GetAttribute("Spectating") and side~="AFK" then return end

 if side=="AFK" then
  if not kayaks[player] and now-(lastModeChange[player] or -math.huge)>.35 then
   lastModeChange[player]=now
   player:SetAttribute("AFK",not player:GetAttribute("AFK"))
  end
  return
 end
 if side ~= "Left" and side ~= "Right" and side~="Item" and side~="Balance" then return end
 local kayak = kayaks[player]
 if not kayak or not physics:canPaddle(player,kayak) then return end
 local slot = kayak.members[1]==player and 1 or 2
 local occupant = kayak.model["Seat"..slot].Occupant
 if not occupant or occupant.Parent ~= player.Character or occupant.Health <= 0 then return end
 
 if round.phase~="Playing" or workspace:GetServerTimeNow() < kayak.startsAt or kayak.race.finished or kayak.race.dnf or workspace:GetServerTimeNow()<(kayak.penaltyUntil or 0) then return end
 local raceNow=workspace:GetServerTimeNow()
 if side=="Balance" then physics:balance(player,kayak); return end
 if side=="Item" then Gear.item(kayak,raceNow,active,map.ItemBoxes,player.UserId);return end
 if physics:occupied(kayak)==2 and ((slot==1 and side~="Left") or (slot==2 and side~="Right")) then return end
 kayak:stroke(player,side,now)
end)


local boxReady={}
local boxConnections={}
local boxThreads={}
local function unbindBoxes()
 for _,connection in boxConnections do connection:Disconnect() end
 for _,thread in boxThreads do task.cancel(thread) end
 table.clear(boxConnections)
 table.clear(boxThreads)
 table.clear(boxReady)
end
local function collectBox(boat,box,now)
 if boxReady[box] and now<boxReady[box] then return false end
 if round.phase~="Playing" or now<boat.startsAt or boat.race.finished or boat.race.dnf or boat.model:GetAttribute("Item") then return false end
 -- The hull touches the box for both seats. Alternate eligible riders without pooling their inventories.
 for offset=0,1 do
  local seat=(boat.nextItemSeat-1+offset)%2+1
  local rider=boat.members[seat]
  if not rider or rider:GetAttribute("Spectating") or not physics:canPaddle(rider,boat) then continue end
  local occupant=boat.model["Seat"..seat].Occupant
  if not occupant or occupant.Parent~=rider.Character or occupant.Health<=0 then continue end
  local pool=boat.loadouts[rider]
  local id=Gear.pick(boat.model:GetAttribute("Rank") or 1,boat.model:GetAttribute("FieldSize") or 1,pool)
  if not id then continue end
  boat.itemPool=pool
  boat.nextItemSeat=seat%2+1
  boat.model:SetAttribute("ItemPool",table.concat(pool,","))
  boat.model:SetAttribute("ItemReadyAt",math.max(boat.model:GetAttribute("ItemReadyAt") or 0,now+itemConfig.RouletteDuration))
  Gear.hold(boat,id)
  boxReady[box]=now+itemConfig.BoxRespawnTime
  box.Transparency=1
  boxThreads[box]=task.delay(itemConfig.BoxRespawnTime,function()
   boxThreads[box]=nil
   if box.Parent then box.Transparency=box:GetAttribute("RestingTransparency") end
  end)
  return true
 end
 return false
end

local function bindBoxes()
 for _,box in map.ItemBoxes:GetChildren() do
  if not box:IsA("BasePart") then continue end
  if not Gear.enabled(modes.mode) then box:Destroy();continue end
  box:SetAttribute("RestingTransparency",box.Transparency)
  table.insert(boxConnections,box.Touched:Connect(function(part)
   for boat in active do
    if boat.hull==part then collectBox(boat,box,workspace:GetServerTimeNow());return end
   end
  end))
 end
end
local function eligible(player)
 if not Data:ready(player) or player:GetAttribute("Transferring") or player:GetAttribute("PartyArriving") then return false end
 local char=player.Character
 local h=char and char:FindFirstChildOfClass("Humanoid")
 local root=char and char:FindFirstChild("HumanoidRootPart")
 if player.Parent~=Players or not root or not h or h.Health<=0 or kayaks[player] or player:GetAttribute("AFK") then return false end
 local delta=lobby.Deck.CFrame:PointToObjectSpace(root.Position)
 return math.abs(delta.X)<=lobby.Deck.Size.X/2+1 and math.abs(delta.Z)<=lobby.Deck.Size.Z/2+1 and delta.Y>0 and delta.Y<25
end
local function candidates()
 local list={}
 for _,player in Players:GetPlayers() do if eligible(player) then table.insert(list,player) end end
 return list
end
local function finishRound(now)
 modes:finish()
 spectators:refresh(active,"Results",Players:GetPlayers())
 if disasters then disasters:destroy();disasters=nil end
 if mapEvents then mapEvents:destroy();mapEvents=nil end
 unbindBoxes()
 for _,obj in map.ItemBoxes:GetChildren() do
  if obj.Name=="Banana" then obj:Destroy() end
 end
 local boats={}
 for kayak in active do table.insert(boats,kayak) end
 Race.sort(boats)
 for rank,kayak in boats do
  Gear.clear(kayak)
  if not kayak.race.finished then kayak.race.dnf=true end
  kayak.model:SetAttribute("RaceStatus",kayak.race.finished and "Finished" or "DNF")
  kayak.model:SetAttribute("Rank",kayak.race.finishRank or rank)
  for _,member in table.clone(kayak.members) do
   local finished=kayak.race.finished
   local reward=Rewards.settle(Data,kayak,member,false)
   task.spawn(function() Data:flush(member) end)
   local time=finished and string.format("%.1fs",finished-kayak.startsAt) or "DNF"
   local sync=kayak.strokes>0 and math.floor(kayak.pairedStrokes/kayak.strokes*100) or 0
   member:SetAttribute("Result",string.format("#%d • %s • %s • +%d coins\nParticipation %d + Finish %d + Rank %d + Coop %d\n%d strokes • %d top speed • %d capsizes • %d items%s",
    kayak.race.finishRank or rank,time,reward.reason,reward.total,reward.participation,reward.finish,reward.rank,reward.coop,
    kayak.strokes,kayak.peakSpeed,kayak.capsizes,kayak.model:GetAttribute("ItemsUsed") or 0,kayak.model:GetAttribute("Mode")=="Duo" and string.format(" • %d%% synced",sync) or ""))
   if sessions.serverType=="DUO" then member:SetAttribute("Result",(kayak.model:GetAttribute("TeamNames") or "").."\n"..member:GetAttribute("Result")) end
   physics:clear(member)
   if kayak.race.dnf then spectators:set(member,true) end
   dock(member)
   kayak.hull.Anchored=true
  end
  physics:removeBoat(kayak)
 end
 task.defer(function()
  local ok,err=pcall(function() Victory:finish(boats,roundId) end)
  if not ok then warn("Victory presentation failed: "..tostring(err)) end
 end)
end

round=require(script.Parent.RoundManager).new(timing,{
 publish=function(phase,deadline)
  shared:SetAttribute("PhaseUntil",deadline)
  shared:SetAttribute("Phase",phase)
 end,
 candidates=candidates,
 voteBegin=function(kind)
  for _,p in Players:GetPlayers() do p:SetAttribute("VoteChoice",nil) end
  voting:begin(kind)
 end,
 voteEnd=function()
  voting:finish()
  if voting.map and shared:GetAttribute("Phase")=="MapVote" then modes:choose(voting.mode) end
 end,
 reveal=function()
  local selected=assert(game.ServerStorage.Maps:FindFirstChild(voting.map),"Selected map missing")
  loading:begin(selected)
 end,
 ready=function() return loading:complete() end,
 preview=function(expired) shared:SetAttribute("LoadingTimedOut",expired) end,
 loadFailed=function(reason)
  warn("Round preparation failed: "..reason)
  shared:SetAttribute("LoadingError","맵을 준비하지 못했어요. 잠시 후 로비로 돌아갑니다.")
 end,
 prepare=function(roster,start)
  local players={}
  for _,p in roster do if eligible(p) then table.insert(players,p) end end
  if #players<timing.MinimumPlayers then return false end
  local teams=matching:build(players,sessions.serverType,function(p)return sessions:partyOf(p) end)
  if #teams==0 then return false end
  for _,p in Players:GetPlayers() do spectators:set(p,false) end
  finishCount=0
  roundId=game:GetService("HttpService"):GenerateGUID(false)
  map=maps:load(voting.map)
  modes:begin(map)
  physics:setMap(map)
  if modes.mode=="NaturalDisaster" then disasters=Disaster.new(map,map.Checkpoints,shared,map) end
  mapEvents=MapEvents.new(map)
  bindBoxes()
  local boatCount=#teams
  local spacing=math.min(10,130/math.max(1,boatCount-1))
  for i,team in teams do
   local lane=(i-1-(boatCount-1)/2)*spacing
   if eligible(team[1]) and (not team[2] or eligible(team[2])) then launch(team[1],team[2],start,lane) end
  end
  if not next(active) then
   modes:finish();unbindBoxes()
   if disasters then disasters:destroy();disasters=nil end
   if mapEvents then mapEvents:destroy();mapEvents=nil end
   physics:setMap(nil);maps:unload();map=nil
   return false
  end
  loading:prepared(map,active)
  return true
 end,
 start=function(now)
  for boat in active do
   boat.startsAt=now
   for _,member in boat.members do Data:participate(member,boat.roundId) end
   boat.model:SetAttribute("StartsAt",now)
   boat.race:resetSample(now)
   boat.hull.Anchored=false
   boat.hull:SetNetworkOwner(nil)
  end
  for _,p in Players:GetPlayers() do if not kayaks[p] then spectators:set(p,true) end end
  if disasters then disasters.nextAt=now+map:GetAttribute("DisasterMinInterval") end
 end,
 done=function()
  for boat in active do if not boat.race.finished and not boat.race.dnf then return false end end
  return true
 end,
 results=finishRound,
 reset=function()
  loading:clear()
  modes:finish()
  for _,p in Players:GetPlayers() do
   if kayaks[p] then
    remove(p)
    task.spawn(function() if p.Parent==Players then p:LoadCharacterAsync() end end)
   end
   p:SetAttribute("Result",nil)
   spectators:set(p,false)
   p:SetAttribute("FinishRank",nil)
   p:SetAttribute("FinishTime",nil)
  end
  for boat in active do
   physics:removeBoat(boat)
   boat.model:Destroy()
  end
  table.clear(active)
  table.clear(departedCrew)
  unbindBoxes()
  if disasters then disasters:destroy();disasters=nil end
  if mapEvents then mapEvents:destroy();mapEvents=nil end
  physics:setMap(nil)
  maps:unload()
  map=nil
 end,
})
local boardDisplay=lobby.RoundBoard.Display
local board=boardDisplay.Status
local departureClock=boardDisplay:FindFirstChild("DepartureClock")
local racerCount=boardDisplay:FindFirstChild("RacerCount")
local departureTitle=boardDisplay:FindFirstChild("DepartureTitle")
local phaseNames={
 WaitingForPlayers="WAITING FOR RACERS",Intermission="BOARDING",ModeVote="MODE VOTE",MapVote="COURSE VOTE",
 Revealing="COURSE REVEAL",Preparing="PREPARING COURSE",Loading="LOADING COURSE",Preview="COURSE PREVIEW",
 Starting="STARTING",Playing="RACE IN PROGRESS",Results="RACE RESULTS",Resetting="RESETTING",LoadFailed="COURSE UNAVAILABLE",
}

local function updateMarinaBoard(now)
 local phase=round.phase
 local seconds=round.deadline and math.max(0,math.ceil(round.deadline-now))
 if not departureClock or not racerCount or not departureTitle then
  board.Text=string.format("%s\n%d players · %s%s",shared:GetAttribute("MapName") or "PADDLE PANIC!",#Players:GetPlayers(),phase,seconds and " · "..seconds.."s" or "")
  return
 end
 -- Preparation and client loading can finish early or late. Only the preview and
 -- start phases have a fixed departure time; mark earlier projections as estimates.
 local c=round.config
 local estimate=false
 local startIn
 local afterVotes=c.RevealSeconds+c.MinimumSeconds+c.PreviewSeconds+c.Countdown
 if phase=="Intermission" then startIn=seconds+c.VoteSeconds+c.MapVoteSeconds+afterVotes;estimate=true
 elseif phase=="ModeVote" then startIn=seconds+c.MapVoteSeconds+afterVotes;estimate=true
 elseif phase=="MapVote" then startIn=seconds+afterVotes;estimate=true
 elseif phase=="Revealing" then startIn=seconds+c.MinimumSeconds+c.PreviewSeconds+c.Countdown;estimate=true
 elseif phase=="Preview" then startIn=seconds+c.Countdown
 elseif phase=="Starting" then startIn=seconds end
 local riders=0
 if next(kayaks) then
  for _ in kayaks do riders+=1 end
 else
  riders=#candidates()
 end
 board.Text=phaseNames[phase] or phase
 departureTitle.Text=estimate and "EST. START" or "NEXT RACE"
 if startIn then
  startIn=math.ceil(startIn)
  departureClock.Text=string.format("%02d:%02d",math.floor(startIn/60),startIn%60)
 else
  departureClock.Text=(phase=="Playing" or phase=="Results") and "NEXT ROUND" or "--:--"
 end
 racerCount.Text=tostring(riders)
end
local nextRank = 0
RunService.Heartbeat:Connect(function(dt)
 local now = workspace:GetServerTimeNow()
 round:update(now)
 if round.phase=="Playing" or round.phase=="WaitingForPlayers" or round.phase=="Intermission" or round.phase=="ModeVote" or round.phase=="MapVote" then physics:update(dt) end
 local rank = now >= nextRank
 local rankedFields = {{}}
 local finishedNow = {}
 for kayak in active do
  if round.phase=="Playing" and not kayak.race.finished and not kayak.race.dnf then kayak:update() end
  if round.phase=="Playing" and now >= kayak.startsAt and not kayak.race.finished and not kayak.race.dnf then
   if round.phase=="Playing" then kayak.race:update(now) end
   local speed=(kayak.hull.AssemblyLinearVelocity*Vector3.new(1,0,1)).Magnitude
   kayak.peakSpeed=math.max(kayak.peakSpeed,math.floor(speed))
   if kayak.race.finished then
    table.insert(finishedNow,kayak)
   end
  end
  if rank then table.insert(rankedFields[1],kayak) end
 end
 Race.sort(finishedNow)
 for _,boat in finishedNow do
  Gear.clear(boat)
  finishCount+=1
  boat.race.finishRank=finishCount
  boat.model:SetAttribute("Rank",finishCount)
  boat.model:SetAttribute("FinishTime",boat.race.finished-boat.startsAt)
  boat.model:SetAttribute("RaceStatus","Finished")
  for _,member in boat.members do
   Rewards.settle(Data,boat,member,false)
   task.spawn(function() Data:flush(member) end)
   physics:clear(member)
   spectators:set(member,true)
   member:SetAttribute("FinishRank",finishCount)
   member:SetAttribute("FinishTime",boat.race.finished-boat.startsAt)
   dock(member)
  end
  physics:removeBoat(boat)
  boat.hull.Anchored=true
  for _,part in boat.model:GetDescendants() do
   if part:IsA("BasePart") then part.CanCollide=false;part.CanTouch=false end
   if part:IsA("ProximityPrompt") then part.Enabled=false end
  end
 end
 if round.phase=="Playing" then
  mapEvents:update(dt,active,physics)
  if disasters then disasters:update(now,dt,active) end
  modes:update(now,dt,active)
  Gear.update(active,now,dt)
  if rank then
   for boat in active do
    if now<(boat.magnetUntil or 0) and not boat.model:GetAttribute("Item") then
     for _,box in map.ItemBoxes:GetChildren() do
      if box:GetAttribute("RestingTransparency") and (boat.hull.Position-box.Position).Magnitude<=itemConfig.ById.Magnet.EffectParameters.Radius and collectBox(boat,box,now) then break end
     end
    end
   end
  end
 end
 if not rank then return end
 nextRank = now+raceConfig.RankInterval
 local deck=lobby.Deck
 for _,p in Players:GetPlayers() do
  local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
  if (not kayaks[p] or p:GetAttribute("Spectating")) and root then
   local offset=deck.CFrame:PointToObjectSpace(root.Position)
   if math.abs(offset.X)>deck.Size.X/2+1 or math.abs(offset.Z)>deck.Size.Z/2+1 or offset.Y<0 or offset.Y>32 then
    dock(p)
    root.AssemblyAngularVelocity=Vector3.zero
   end
  end
 end
 updateMarinaBoard(now)
 for _,boats in rankedFields do
  Race.sort(boats)
  for i,kayak in boats do
   kayak.model:SetAttribute("Rank",kayak.race.finishRank or i)
   kayak.model:SetAttribute("Checkpoint",kayak.race.index)
   kayak.model:SetAttribute("CheckpointCount",#kayak.race.route)
   kayak.model:SetAttribute("FieldSize",#boats)
   kayak.model:SetAttribute("Progress",math.floor(kayak.race.progress*100))
  end
 end
 spectators:refresh(active,round.phase,Players:GetPlayers())
end)
