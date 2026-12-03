if game:GetService("RunService"):IsStudio() then
 local args=game:GetService("StudioTestService"):GetTestArgs()
 if type(args)=="table" and args.name=="MapIntroduction" then
  task.spawn(function()
   local ok,result=pcall(function()
    local report={mode=args.timeout and "timeout" or "duo",phases={},checks={},clients={}}
    local function check(name,value) assert(value,name);table.insert(report.checks,name) end
    local function waitFor(fn,seconds)
     local deadline=os.clock()+seconds
     repeat task.wait(.05) until fn() or os.clock()>=deadline
     assert(fn(),"timeout at "..round.phase)
    end
    local testRemote=shared.IntroTest
    testRemote.OnServerEvent:Connect(function(p,data) report.clients[p.Name]=data end)
    sessions.serverType="DUO";shared:SetAttribute("ServerType","DUO");timing.MinimumPlayers=2
    timing.Intermission=0;timing.VoteSeconds=.5;timing.MapVoteSeconds=.5;timing.ReadyTimeout=args.timeout and 6 or 15
    waitFor(function()return #candidates()==2 end,40)
    shared:GetAttributeChangedSignal("Phase"):Connect(function()
     table.insert(report.phases,{phase=round.phase,time=workspace:GetServerTimeNow(),ready=shared:GetAttribute("LoadingReadyPlayers")})
    end)
    round:set("Intermission",workspace:GetServerTimeNow())
    waitFor(function()return round.phase=="Loading" end,45)
    local began=workspace:GetServerTimeNow()
    check("two participants",shared:GetAttribute("LoadingPlayers")==2)
    local boat=next(active)
    check("shared duo kayak",boat and #boat.members==2 and boat.model:GetAttribute("Mode")=="Duo")
    while round.phase=="Loading" do
     check("anchored during loading",boat.hull.Anchored)
     task.wait(.2)
    end
    check("preview after loading",round.phase=="Preview")
    check("minimum three seconds",workspace:GetServerTimeNow()-began>=2.5)
    check("timeout policy",shared:GetAttribute("LoadingTimedOut")==args.timeout)
    check("readiness count",shared:GetAttribute("LoadingReadyPlayers")== (args.timeout and 1 or 2))
    waitFor(function()return round.phase=="Starting" end,5)
    check("anchored in countdown",boat.hull.Anchored)
    waitFor(function()return round.phase=="Playing" end,5)
    check("released only in playing",not boat.hull.Anchored)
    check("race clock reset",math.abs(boat.startsAt-workspace:GetServerTimeNow())<.2)
    waitFor(function()return report.clients.Player1 and report.clients.Player2 end,6)
    check("both clients entered playing",report.clients.Player1.phase=="Playing" and report.clients.Player2.phase=="Playing")
    check("camera returned",report.clients.Player1.camera=="Custom")
    check("intro hidden",not report.clients.Player1.visible)
    return report
   end)
   game:GetService("StudioTestService"):EndTest(ok and result or {error=tostring(result)})
  end)
 end
end
