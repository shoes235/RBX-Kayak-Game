return function(c)
 local Players=game.Players;local shared=game.ReplicatedStorage.PaddlePanic
 local remote=shared.VictoryIntegration
 local report={Passed=false,Checks={},Clients=2,FinishMethod="Network paddle input and scripted checkpoint crossings"}
 local ready,replies={},{};local serial=0
 local function check(name,ok) assert(ok,name);table.insert(report.Checks,name) end
 local function waitFor(fn,label,timeout)
  local limit=os.clock()+(timeout or 20);repeat task.wait(.05) until fn() or os.clock()>limit;assert(fn(),"Timeout: "..label)
 end
 remote.OnServerEvent:Connect(function(p,id,result) if id=="ready" then ready[p]=true else replies[p.UserId..":"..id]=result end end)
 local function request(p,action,args)
  serial+=1;local id=tostring(serial);local key=p.UserId..":"..id;remote:FireClient(p,id,action,args)
  waitFor(function()return replies[key]~=nil end,"client "..action,15);local result=replies[key];replies[key]=nil;return result
 end
 c.round.busy=true
 waitFor(function()local ps=Players:GetPlayers();return #ps==2 and ready[ps[1]] and ready[ps[2]] and c.data:ready(ps[1]) and c.data:ready(ps[2]) and #c.round.events.candidates()==2 end,"two clients",70)
 local ps=Players:GetPlayers();table.sort(ps,function(a,b)return a.UserId<b.UserId end);local a,b=ps[1],ps[2]
 check("production DataStore not used",c.data.store==nil)
 for _,p in ps do c.data.profiles[p].data.Coins=10000;c.data:publish(p,c.data.profiles[p].data) end
 local defs=require(shared.VictoryEmoteData);local catalog=require(shared.ShopCatalog)
 for _,id in {"VE_001","VE_003","VE_D001","VE_D006"} do defs.ById[id].IsEnabled=true;defs.ById[id].AssetStatus="Approved";catalog.ById[id].Active=true end
 c.victory.config=table.clone(require(shared.VictoryConfig));c.victory.config.Enabled=true
 local function buy(p,id) task.wait(.4);return request(p,"shop",{"Buy",id,true}) end
 check("purchase equip through remote",buy(a,"VE_001").Ok)
 check("duplicate rejected through remote",buy(a,"VE_001").Code=="Owned")
 local initial=a:GetAttribute("Coins")
 check("unknown product rejected",buy(a,"invalid-victory").Code=="InvalidItem")
 check("invalid request does not debit",a:GetAttribute("Coins")==initial)
 local function reset()
  c.victory:stop();c.round:set("Resetting");c.round.events.reset();c.round:set("WaitingForPlayers")
  waitFor(function()return #c.round.events.candidates()==2 end,"lobby recovery",40)
 end
 local function race(mode)
  c.sessions.serverType=mode;shared:SetAttribute("ServerType",mode)
  if mode=="DUO" then local party={leader=a,members={a,b}};c.sessions.parties[a]=party;c.sessions.parties[b]=party;c.sessions:publish(party) end
  c.voting.mode="Classic";c.voting.map="TropicalIsland";c.modes:choose("Classic")
  c.round:set("Preparing");assert(c.round.events.prepare(c.round.events.candidates(),workspace:GetServerTimeNow()+1))
  c.round:set("Starting");task.wait(1);c.round.events.start(workspace:GetServerTimeNow());c.round:set("Playing",workspace:GetServerTimeNow()+300)
  local boat=c.kayaks[a]
  waitFor(function()return c.physics:occupied(boat)==(mode=="DUO" and 2 or 1)end,"occupied kayak",15)
  for i=1,8 do for _,p in boat.members do request(p,"stroke",i%2==0 and "Left" or "Right") end;task.wait(.5) end
  check(mode.." original paddle input",boat.strokes>=6)
  for _,gate in boat.race.route do
   local before=gate.CFrame:PointToWorldSpace(Vector3.new(0,-8,2));boat.model:PivotTo(CFrame.new(before));boat.hull.AssemblyLinearVelocity=Vector3.zero;boat.race:resetSample(workspace:GetServerTimeNow());boat.model:PivotTo(CFrame.new(before+gate.CFrame.LookVector*4));task.wait(.1)
  end
  waitFor(function()return boat.race.finishRank==1 end,"finish rank",10)
  local coins=a:GetAttribute("Coins")
  c.round:set("Results",workspace:GetServerTimeNow()+30);c.round.events.results()
  waitFor(function()return c.victory.active~=nil end,"victory start",8)
  task.wait(1.5)
  local x=request(a,"inspect");local y=request(b,"inspect")
  check(mode.." both spectators render",x.actors>=1 and y.actors==x.actors and x.caption and y.caption)
  check(mode.." synchronized server start",x.token==y.token and x.startAt==y.startAt)
  check(mode.." fixed podium camera",x.fixed and y.fixed)
  check(mode.." no extra reward from presentation",a:GetAttribute("Coins")==coins)
  waitFor(function()return c.victory.active==nil end,"natural end",10)
  task.wait(.3)
  x=request(a,"inspect");check(mode.." cleanup",x.actors==0 and not x.caption and not x.skip)
  reset()
 end
 race("SOLO")
 check("duo purchase",buy(a,"VE_D001").Ok)
 check("partner does not own duo",not c.data.profiles[b].data.Owned.VE_D001)
 race("DUO")
 c.round:set("Results",workspace:GetServerTimeNow()+30)
 c.victory:start("VE_D001",{a,b},"disconnect-test");task.wait(1.5)
 request(b,"leave")
 waitFor(function()return Players:GetPlayerByUserId(b.UserId)==nil end,"partner leaves",10)
 waitFor(function()return c.victory.active==nil end,"disconnect cleanup",5)
 check("partner disconnect cancels presentation",request(a,"inspect").actors==0)
 c.victory:finish({race={finished=1,finishRank=1},members={a}},"solo-fallback")
 waitFor(function()return c.victory.active~=nil end,"solo fallback",5)
 check("duo falls back for remaining player",c.victory.active.Id=="VE_003" and #c.victory.active.UserIds==1)
 c.victory:stop();report.Passed=true;return report
end
