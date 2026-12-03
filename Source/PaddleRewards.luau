local config = require(game.ReplicatedStorage.PaddlePanic.RewardConfig)
local Rewards = {}

function Rewards.begin(boat)
 boat.contributions={}
 boat.rewards={}
 for _,player in boat.members do
  boat.contributions[player]={strokes=0,seconds=0,syncs=0,rescues=0}
 end
end

function Rewards.stroke(boat,player,now)
 local c=boat.contributions and boat.contributions[player]
 if not c then return end
 c.strokes+=1
 local second=math.floor(now)
 if c.lastSecond~=second then c.seconds+=1;c.lastSecond=second end
end

function Rewards.sync(boat,a,b)
 for _,player in {a,b} do
  local c=boat.contributions and boat.contributions[player]
  if c then c.syncs+=1 end
 end
end

function Rewards.rescue(boat,player)
 local c=boat.contributions and boat.contributions[player]
 if c then c.rescues+=1 end
end

function Rewards.calculate(c,finished,rank,left)
 local active=c and c.strokes>=config.MinimumStrokes and c.seconds>=config.MinimumActiveSeconds
 local r={participation=0,finish=0,rank=0,coop=0,total=0,eligible=active==true and not left}
 r.reason=left and "LEFT" or not active and "AFK" or finished and "FINISHED" or "DNF"
 if r.eligible then
  r.participation=config.Participation
  r.finish=finished and config.Finish or 0
  r.rank=finished and (config.Rank[rank] or config.OtherRank) or 0
  r.coop=math.min(config.MaxCoop,c.syncs*config.CoinsPerSync+c.rescues*config.CoinsPerRescue)
 end
 r.total=r.participation+r.finish+r.rank+r.coop
 return r
end

function Rewards.settle(data,boat,player,left)
 if boat.rewards[player] then return boat.rewards[player] end
 local r=Rewards.calculate(boat.contributions[player],boat.race.finished,boat.race.finishRank,left)
 local time=boat.race.finished and boat.race.finished-boat.startsAt
 local prior=boat.rejoinCredits and boat.rejoinCredits[player] or 0
 local payment=table.clone(r)
 payment.total=math.max(0,r.total-prior)
 local ok=data:complete(player,boat.roundId,payment,boat.recordKey or boat.mapId,time,boat.race.finishRank)
 r.credited=ok and payment.total or 0
 if not ok then r.total=0;r.participation=0;r.finish=0;r.rank=0;r.coop=0;r.reason="DATA UNAVAILABLE" end
 boat.rewards[player]=r
 return r
end
return Rewards
