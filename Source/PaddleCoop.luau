local config = require(game.ReplicatedStorage.PaddlePanic.CoopConfig)
local Coop = {}
local Rewards = require(script.Parent.PaddleRewards)

function Coop.reset(boat)
 boat.pending=nil
 boat.combo=0
 boat.model:SetAttribute("Sync","")
 boat.model:SetAttribute("Combo",0)
end

function Coop.stroke(boat,player,time,occupied)
 if occupied~=2 then Coop.reset(boat); return 1 end
 local pending=boat.pending
 local delta=pending and time-pending.time or math.huge
 if pending and pending.player~=player and delta<=config.SyncWindow then
  local perfect=delta<=config.PerfectWindow
  local great=delta<=config.GreatWindow
  local multiplier=perfect and config.PerfectMultiplier or great and config.GreatMultiplier or config.GoodMultiplier
  boat.combo=perfect and (boat.combo or 0)+1 or 0
  boat.model:SetAttribute("Sync",perfect and "PERFECT" or great and "GREAT" or "GOOD")
  boat.model:SetAttribute("Combo",boat.combo)
  if boat.combo>0 and boat.combo%config.ComboEvery==0 then multiplier+=config.ComboBonus end
  boat.pending=nil
  boat.pairedStrokes+=2
  Rewards.sync(boat,player,pending.player)
  boat.model:SetAttribute("SyncAt",workspace:GetServerTimeNow())
  boat.hull.SyncSplash:Emit(config.SplashCount)
  boat.hull.SyncSound:Play()
  return multiplier
 end
 if pending then Coop.reset(boat); boat.model:SetAttribute("Sync","MISS") end
 boat.pending={player=player,time=time}
 return 1
end

function Coop.expire(boat,time,occupied)
 if occupied~=2 then
  if boat.pending or (boat.combo or 0)>0 or boat.model:GetAttribute("Sync")~="" then Coop.reset(boat) end
 elseif boat.pending and time-boat.pending.time>config.SyncWindow then
  Coop.reset(boat)
  boat.model:SetAttribute("Sync","MISS")
 end
end

return Coop
