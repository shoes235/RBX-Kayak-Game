-- Run on the server of a disposable Studio playtest after InstallDuoReconnect.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsServer())
local Rewards = require(game.ServerScriptService.PaddleRewards)
local Data = require(game.ServerScriptService.PaddleData)
local p = Instance.new("Folder")
local function check()
 local profile = {Coins=0, RaceEarnedCoins=0, Participations=1, Finishes=0, Wins=0, BestTimes={}}
 local data = setmetatable({store=true, profiles={[p]={ready=true, rounds={}, data=profile}}}, {__index=Data})
 -- Skip unrelated replication of inventory/shop attributes in this isolated profile.
 function data:publish() end
 local boat = {roundId="rejoin-test",startsAt=10, mapId="map",race={},rewards={},
  contributions={[p]={strokes=100,seconds=60,syncs=3,rescues=1}}}
 assert(data:participate(p,boat.roundId,true))
 assert(profile.Participations==1)
 local left=Rewards.settle(data,boat,p,true)
 assert(left.reason=="LEFT" and left.credited==profile.Coins)
 assert(Rewards.settle(data,boat,p,true)==left and profile.Finishes==0)
 -- A pre-existing positive partial payout models a season with departure rewards.
 local earnedBefore=math.max(1,left.credited)
 profile.Coins,profile.RaceEarnedCoins=earnedBefore,earnedBefore
 boat.rejoinCredits={[p]=earnedBefore}
 boat.rewards[p]=nil
 data.profiles[p].rounds={}
 assert(data:participate(p,boat.roundId,true))
 boat.race.finished,boat.race.finishRank=40,1
 local finish=Rewards.settle(data,boat,p,false)
 assert(finish.credited==math.max(0,finish.total-earnedBefore))
 assert(profile.Coins==finish.total and profile.RaceEarnedCoins==finish.total)
 assert(profile.Participations==1 and profile.Finishes==1 and profile.Wins==1)
 assert(Rewards.settle(data,boat,p,false)==finish)
 assert(profile.Coins==finish.total and profile.Finishes==1 and profile.Wins==1)
 return {left=left.credited, credited=finish.credited, prior=earnedBefore, total=finish.total,
  participations=profile.Participations, finishes=profile.Finishes, wins=profile.Wins}
end
local ok,result=xpcall(check,debug.traceback)
p:Destroy()
assert(ok,result)
return result
