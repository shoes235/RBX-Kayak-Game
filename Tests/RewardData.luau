return function()
 local Data=require(game.ServerScriptService.PaddleData)
 local Rewards=require(game.ServerScriptService.PaddleRewards)
 local cfg=table.clone(require(game.ReplicatedStorage.PaddlePanic.DataConfig))
 cfg.RetryDelay=0
 local report={}
 local function check(name,ok) assert(ok,name);table.insert(report,name) end
 local function clone(v)
  if type(v)~="table" then return v end
  local c={} for k,x in v do c[k]=clone(x) end return c
 end
 local store={values={},calls=0,fail=0,lostResponse=0}
 function store:UpdateAsync(key,callback)
  self.calls+=1
  if self.fail>0 then self.fail-=1;error("Injected outage") end
  local value=callback(clone(self.values[key]))
  if value==nil then return nil end
  self.values[key]=clone(value)
  if self.lostResponse>0 then self.lostResponse-=1;error("Injected response loss after commit") end
  return clone(value)
 end
 local function player(id)
  local p={UserId=id,Parent=true,attributes={}}
  function p:SetAttribute(k,v) self.attributes[k]=v end
  function p:GetAttribute(k) return self.attributes[k] end
  return p
 end
 local p=player(1001)
 store.values["1001"]=120
 local data=Data.new(store,cfg)
 check("legacy coin migration",data:load(p) and p:GetAttribute("Coins")==120)
 local rival=Data.new(store,cfg)
 check("concurrent session denied",not rival:load(player(1001)))
 local active={strokes=6,seconds=3,syncs=4,rescues=1}
 local win=Rewards.calculate(active,true,1,false)
 check("rank finish and cooperation breakdown",win.total==64 and win.coop==9)
 check("AFK zero",Rewards.calculate({strokes=0,seconds=0},true,1,false).total==0)
 check("left zero",Rewards.calculate(active,true,1,true).total==0)
 check("DNF no finish/rank",Rewards.calculate(active,false,nil,false).total==14)
 check("coop capped",Rewards.calculate({strokes=6,seconds=3,syncs=999,rescues=999},true,1,false).coop==20)
 data:participate(p,"one")
 check("award once",data:complete(p,"one",win,"MapA",20,1))
 check("duplicate rejected",not data:complete(p,"one",win,"MapA",20,1) and p:GetAttribute("Coins")==184)
 store.fail=cfg.Attempts
 check("save failure retained",not data:flush(p) and data:ready(p))
 store.lostResponse=1
 check("ambiguous save retry idempotent",data:flush(p) and store.values["1001"].Coins==184)
 store.lostResponse=1
 check("release retry idempotent",data:release(p) and store.values["1001"].Lock==nil)
 data=Data.new(store,cfg)
 check("rejoin restores stats",data:load(p) and p:GetAttribute("Coins")==184 and p:GetAttribute("Finishes")==1 and p:GetAttribute("Wins")==1)
 data:participate(p,"two");data:complete(p,"two",win,"MapA",25,1)
 data:participate(p,"three");data:complete(p,"three",win,"MapB",18,1)
 check("map records remain independent",data.profiles[p].data.BestTimes.MapA==20 and data.profiles[p].data.BestTimes.MapB==18)
 data:participate(p,"four");data:complete(p,"four",win,"MapA",15,1)
 check("faster record replaces best",data.profiles[p].data.BestTimes.MapA==15)
 data:close()
 check("shutdown saves and releases",store.values["1001"].Participations==4 and store.values["1001"].Lock==nil)
 local failPlayer=player(2002)
 store.values["2002"]=999
 store.fail=cfg.Attempts
 local blocked=Data.new(store,cfg)
 check("load failure blocks participation",not blocked:load(failPlayer) and not blocked:participate(failPlayer,"bad"))
 local calls=store.calls
 blocked:close()
 check("failed load never overwrites existing data",store.calls==calls and store.values["2002"]==999)
 store.values["3003"]={Version=99,Coins=10}
 check("unknown schema protected",not Data.new(store,cfg):load(player(3003)) and store.values["3003"].Version==99)
 local stale=Data.new(store,cfg)
 local s=player(4004);stale:load(s)
 store.values["4004"].Lock={Token="other",Expires=os.time()+180}
 check("stale server cannot overwrite",not stale:flush(s) and not stale:ready(s) and store.values["4004"].Lock.Token=="other")
 return report
end
