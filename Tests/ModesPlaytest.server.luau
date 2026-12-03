return function(c)
 local Players=game:GetService("Players")
 local shared=game.ReplicatedStorage.PaddlePanic
 local remote=shared.ModesTest
 local report={checks={},clients={}}
 local replies,ready={},{}
 c.round.busy=true
 remote.OnServerEvent:Connect(function(p,id,data) if id=="ready" then ready[p]=true else replies[id]=data end end)
 local function check(name,ok) assert(ok,name);table.insert(report.checks,name);shared:SetAttribute("ModesTestStage",name) end
 local function waitFor(fn,label,timeout)
  local deadline=os.clock()+(timeout or 30)
  repeat task.wait(.1) until fn() or os.clock()>deadline
  assert(fn(),label)
 end
 local serial=0
 local function request(player,action,value)
  serial+=1;local id=tostring(serial);remote:FireClient(player,id,action,value)
  waitFor(function()return replies[id]end,"client reply",20)
  return replies[id]
 end
 local function listBoats() local t={} for b in c.active do table.insert(t,b) end return t end
 local function reset()
  c.round:set("Results");c.round.events.results();task.wait(.4)
  c.round:set("Resetting");c.round.events.reset();c.round:set("WaitingForPlayers")
  waitFor(function()return #c.round.events.candidates()==#Players:GetPlayers()end,"players return to lobby",35)
 end
 local function launch(mode,modifier)
  c.voting.mode=mode;c.voting.map="TropicalIsland"
  c.modes:choose(mode);c.modes.modifier=modifier;shared:SetAttribute("Modifier",modifier)
  c.round:set("Preparing")
  assert(c.round.events.prepare(c.round.events.candidates(),workspace:GetServerTimeNow()+1),"prepare "..mode)
  c.round:set("Starting");task.wait(1)
  c.round.events.start(workspace:GetServerTimeNow());c.round:set("Playing",workspace:GetServerTimeNow()+300)
  task.wait(1)
  return listBoats()
 end
 local function run()
  waitFor(function() local count=0 for _ in ready do count+=1 end return count==3 and #c.round.events.candidates()==3 end,"three clients ready",80)
  local ps=Players:GetPlayers();table.sort(ps,function(a,b)return a.UserId<b.UserId end)
  local a,b,d=ps[1],ps[2],ps[3]
  check("default server is SOLO",c.sessions.serverType=="SOLO")
  report.clients.lobby=request(a,"inspect")
  check("lobby UI visible",report.clients.lobby.lobby)
  request(a,"session",{"Switch","DUO"})
  check("Studio teleport safely stays in lobby",not a:GetAttribute("Transferring") and string.find(a:GetAttribute("SessionNotice") or "","StudioServerType",1,true)~=nil)
  c.voting:begin("ModeVote");c.round:set("ModeVote",workspace:GetServerTimeNow()+12)
  c.voting:cast(a,"Classic");c.voting:cast(a,"Chaos");c.voting:cast(b,"ItemRace")
  check("invalid vote rejected",not c.voting:cast(d,"NotAMode"))
  local winner=c.voting:finish()
  check("tie winner belongs to tied candidates",winner=="Chaos" or winner=="ItemRace")
  report.clients.vote=request(a,"inspect")
  check("vote UI visible",report.clients.vote.vote)
  c.round:set("WaitingForPlayers")
  local boats=launch("Classic")
  check("SOLO assigns one kayak per player",#boats==3)
  check("Classic has no disaster controller",c.disasters()==nil)
  check("Classic has no item pickups",c.map().ItemBoxes:GetChildren()[1].CanTouch==false)
  local solo=c.kayaks[a]
  local before=solo.strokes
  request(a,"stroke","Left");task.wait(.3);request(a,"stroke","Right")
  check("SOLO accepts both paddles",solo.strokes>=before+2)
  report.clients.classic=request(a,"inspect")
  check("Classic hides item UI",not report.clients.classic.item)
  check("record key separates server and mode",string.find(solo.recordKey,"SOLO/Classic/",1,true)==1)
  reset()
  local clock=game.Lighting.ClockTime
  boats=launch("ItemRace","Blackout")
  check("Blackout changes lighting",game.Lighting.ClockTime==c.modeConfig.Blackout.ClockTime)
  check("Item Race does not create random disasters",c.disasters()==nil)
  local itemBoat=c.kayaks[a]
  report.clients.item=request(a,"inspect")
  check("Item Race shows item slot",report.clients.item.item)
  for _,id in {"Rocket","WaterShield","WaterBomb","Whirlpool","RepairKit","SuperPaddle"} do
   itemBoat.model:SetAttribute("Item",id);request(a,"stroke","Item")
   check("item consumed: "..id,itemBoat.model:GetAttribute("Item")==nil)
  end
  check("one-shot shield blocks once",itemBoat.shieldCharges==1 and c.physics:blockEffect(itemBoat,workspace:GetServerTimeNow()+4) and itemBoat.shieldCharges==0)
  reset()
  check("lighting restored after round",game.Lighting.ClockTime==clock)
  check("temporary map and item objects removed",c.map()==nil and workspace.PaddlePanic:FindFirstChild("ActiveMap")==nil)
  c.sessions.serverType="DUO";shared:SetAttribute("ServerType","DUO")
  local m=require(game.ServerScriptService.PaddleMatchmaking).new(Random.new(8))
  local t=m:build(ps,"DUO",function()return nil end)
  local firstWait;for _,p in ps do if p~=t[1][1] and p~=t[1][2] then firstWait=p end end
  local nextTeams=m:build(ps,"DUO",function()return nil end)
  check("odd player gets priority next round",table.find(nextTeams[1],firstWait)~=nil)
  c.sessions:invite(a,b.UserId);c.sessions:accept(b)
  check("party invitation accepted",c.sessions:partyOf(a)==c.sessions:partyOf(b) and #c.sessions:partyOf(a).members==2)
  boats=launch("Chaos","Turbo")
  check("friend party takes same kayak and odd player waits",#boats==1 and c.kayaks[a]==c.kayaks[b] and c.kayaks[d]==nil)
  check("Chaos creates disaster controller",c.disasters()~=nil)
  local duo=c.kayaks[a]
  check("DUO record key separated",string.find(duo.recordKey,"DUO/Chaos/",1,true)==1)
  local slot=duo.members[1]==a and 1 or 2
  before=duo.strokes;request(a,"stroke",slot==1 and "Right" or "Left")
  check("DUO rejects the other paddle",duo.strokes==before)
  request(a,"stroke",slot==1 and "Left" or "Right")
  check("DUO accepts assigned paddle",duo.strokes==before+1)
  local speed,thrust=c.modes:tuning(duo,workspace:GetServerTimeNow())
  check("Turbo scales speed and thrust",speed>1 and thrust>1)
  local disaster=c.disasters();disaster.nextAt=math.huge
  local sites=disaster.sites
  if #sites>0 then
   duo.model:PivotTo(sites[1].CFrame*CFrame.new(0,0,40));duo.hull.AssemblyLinearVelocity=Vector3.zero
   disaster:warn(duo,workspace:GetServerTimeNow())
   check("Chaos publishes warning before effect",shared:GetAttribute("DisasterAt") and shared:GetAttribute("DisasterAt")>workspace:GetServerTimeNow())
  end
  local checkpoint=duo.race.index
  remote:FireClient(b,"disconnect","leave")
  waitFor(function()return b.Parent~=Players end,"teammate disconnect",20)
  waitFor(function()return duo.model:GetAttribute("ControlMode")=="Solo" end,"solo fallback")
  check("disconnect preserves kayak progress",c.kayaks[a]==duo and duo.race.index==checkpoint)
  -- Restore to a safe checkpoint before checking both controls after a hazard.
  if disaster.current then disaster.current.startsAt=workspace:GetServerTimeNow()-30;disaster:update(workspace:GetServerTimeNow(),.1,c.active) end
  disaster.nextAt=math.huge
  c.physics:recoverBoat(duo);task.wait(.5)
  c.physics:board(c.physics.players[a],duo,duo.members[1]==a and 1 or 2)
  waitFor(function()return c.physics:canPaddle(a,duo) end,"survivor reboards")
  before=duo.strokes;request(a,"stroke","Left");task.wait(.3);request(a,"stroke","Right")
  check("remaining DUO player controls both paddles",duo.strokes>=before+2)
  reset()
  check("departed party releases survivor for random matching",c.sessions:partyOf(a)==nil)
  boats=launch("Escape","Rapids")
  check("next round randomly matches survivors",#boats==1 and c.kayaks[a]==c.kayaks[d])
  check("Escape wave created",c.modes.wave~=nil)
  local position=c.modes.wave.Position;task.wait(1)
  check("Escape wave advances along route",(c.modes.wave.Position-position).Magnitude>1)
  check("Rapids changes environmental flow",c.modes:current(c.kayaks[a].hull.Position).Magnitude>0)
  c.modes.elapsed=20;c.modes:update(workspace:GetServerTimeNow(),.1,c.active)
  local hit=c.modes.hits[c.kayaks[a]]
  check("Escape gives recovery grace",hit and hit>workspace:GetServerTimeNow())
  reset()
  check("four modes completed cleanup",shared:GetAttribute("Disaster")==nil and c.modes.wave==nil)
  c.modes.modifier="Slippery"
  local _,_,water,angular=c.modes:tuning({},workspace:GetServerTimeNow())
  check("Slippery reduces drag",water<1 and angular<1)
 end
 local ok,err=xpcall(run,debug.traceback)
 report.ok=ok;report.error=not ok and tostring(err) or nil
 shared:SetAttribute("ModesTestReport",game:GetService("HttpService"):JSONEncode(report))
 print("MODES_TEST_REPORT",game:GetService("HttpService"):JSONEncode(report))
 game:GetService("StudioTestService"):EndTest(report)
end
