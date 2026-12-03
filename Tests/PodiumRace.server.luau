return function(c)
 local shared=game.ReplicatedStorage.PaddlePanic
 local remote=shared.PodiumRaceTest
 local ready,replies={},{}
 remote.OnServerEvent:Connect(function(p,action,value)if action=="ready" then ready[p]=true elseif action=="inspect" then replies[p]=value end end)
 local function waitFor(fn,label,seconds)
  local limit=os.clock()+(seconds or 20);repeat task.wait(.05) until fn() or os.clock()>limit;assert(fn(),label)
 end
 c.round.busy=true
 waitFor(function()
  local ps=game.Players:GetPlayers();if #ps~=3 then return false end
  for _,p in ps do if not ready[p] or not c.data:ready(p) then return false end end
  return #c.round.events.candidates()==3
 end,"three clients ready",75)
 assert(c.data.store==nil,"Keep production data untouched")
 local ps=game.Players:GetPlayers();table.sort(ps,function(a,b)return a.UserId<b.UserId end)
 c.sessions.serverType="SOLO";shared:SetAttribute("ServerType","SOLO")
 c.voting.mode="Classic";c.voting.map="TropicalIsland";c.modes:choose("Classic")
 c.round:set("Preparing");assert(c.round.events.prepare(c.round.events.candidates(),workspace:GetServerTimeNow()+1))
 c.round:set("Starting");task.wait(1);c.round.events.start(workspace:GetServerTimeNow());c.round:set("Playing",workspace:GetServerTimeNow()+300)
 for _,p in ps do
  local boat=c.kayaks[p];assert(boat,"boat spawned")
  waitFor(function()return c.physics:occupied(boat)==1 end,"occupied")
  remote:FireClient(p,"stroke");task.wait(.2)
  for _,gate in boat.race.route do
   local before=gate.CFrame:PointToWorldSpace(Vector3.new(0,-8,2))
   boat.model:PivotTo(CFrame.new(before));boat.hull.AssemblyLinearVelocity=Vector3.zero;boat.race:resetSample(workspace:GetServerTimeNow())
   boat.model:PivotTo(CFrame.new(before+gate.CFrame.LookVector*4));task.wait(.1)
  end
  waitFor(function()return boat.race.finishRank~=nil end,"finish")
 end
 for rank,p in ps do assert(c.kayaks[p].race.finishRank==rank,"authoritative finish order") end
 c.round:set("Results",workspace:GetServerTimeNow()+30);c.round.events.results()
 waitFor(function()return c.victory.active~=nil end,"podium packet")
 local packet=c.victory.active;assert(#packet.Entries==3,"all finishers in packet")
 for rank,e in packet.Entries do assert(e.Rank==rank and e.UserIds[1]==ps[rank].UserId,"rank mapped to player") end
 local coins={};for _,p in ps do coins[p]=p:GetAttribute("Coins") end
 task.wait(2.5)
 for _,p in ps do remote:FireClient(p,"inspect") end
 waitFor(function()return replies[ps[1]] and replies[ps[2]] and replies[ps[3]] end,"client report")
 for _,p in ps do local r=replies[p];assert(r.count==3 and r.tracks==3 and r.fixed and r.viewing and not r.hud,"all clients see three animated ranks") end
 waitFor(function()return c.victory.active==nil end,"end",10);task.wait(.3)
 table.clear(replies);for _,p in ps do remote:FireClient(p,"inspect") end
 waitFor(function()return replies[ps[1]] and replies[ps[2]] and replies[ps[3]] end,"cleanup reports")
 for _,p in ps do assert(replies[p].count==0 and replies[p].hud and not replies[p].viewing,"restored");assert(p:GetAttribute("Coins")==coins[p],"no extra reward") end
 c.round:set("Resetting");c.round.events.reset();c.round:set("WaitingForPlayers")
 return {Passed=true,Clients=3,PodiumRanks=3,FinishMethod="scripted checkpoint crossings",Checks={"authoritative ranks","three real player avatars on all clients","approved animations loaded","fixed camera","HUD restore","model cleanup","no extra rewards","lobby reset"}}
end