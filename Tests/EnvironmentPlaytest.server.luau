return function(c)
 local Players=game:GetService('Players')
 local shared=game.ReplicatedStorage.PaddlePanic
 local remote=shared.EnvironmentTest
 local report={checks={},clients={},environments={}}
 local function check(name,ok) assert(ok,name.." REPORT "..game:GetService("HttpService"):JSONEncode(report.clients));table.insert(report.checks,name) end
 local function waitFor(fn,seconds,name)
  local endAt=os.clock()+seconds
  repeat task.wait(.1) until fn() or os.clock()>endAt
  assert(fn(),'Timeout '..name)
 end
 remote.OnServerEvent:Connect(function(p,stage,data) report.clients[stage]=report.clients[stage] or {};report.clients[stage][p.Name]=data end)
 local function ask(stage)
  report.clients[stage]={};remote:FireAllClients(stage)
  waitFor(function()local n=0;for _ in report.clients[stage] do n+=1 end;return n==3 end,20,stage)
 end
 waitFor(function()return #Players:GetPlayers()==3 and #c.round.events.candidates()==3 end,90,'players')
 require(game.ServerScriptService.PaddleMatchmaking).build=function(_,list)
  table.sort(list,function(a,b)return a.UserId<b.UserId end)
  return {{list[1],list[2]},{list[3]}}
 end
 -- Apply/unload every current environment without changing route/physics data.
 local Lighting=game.Lighting
 local targets={{'LightingSettings',Lighting},{'WaterSettings',workspace.Terrain},{'AtmosphereSettings',Lighting.Atmosphere},{'SkySettings',Lighting.Sky},{'ColorSettings',Lighting.RaceColor}}
 local function close(a,b) if typeof(a)=='number' then return math.abs(a-b)<.001 end;if typeof(a)=='Color3' then return (Vector3.new(a.R,a.G,a.B)-Vector3.new(b.R,b.G,b.B)).Magnitude<.001 end;return a==b end
 for _,template in game.ServerStorage.Maps:GetChildren() do
  local previous={}
  for _,pair in targets do
   local settings=template:FindFirstChild(pair[1])
   if settings then for key,value in settings:GetAttributes() do table.insert(previous,{target=pair[2],key=key,value=pair[2][key],expected=value}) end end
  end
  local m=c.maps:load(template.Name)
  for _,v in previous do check(template.Name..' applies '..v.key,close(v.target[v.key],v.expected)) end
  c.maps:unload()
  for _,v in previous do check(template.Name..' restores '..v.key,close(v.target[v.key],v.value)) end
  table.insert(report.environments,template.Name)
 end
 local function prepare(id)
  c.voting.map=id;c.voting.mode='Classic';c.modes:choose('Classic')
  c.round:set('Preparing')
  check('prepare '..id,c.round.events.prepare(c.round.events.candidates(),workspace:GetServerTimeNow()+3))
  c.round:set('Starting',workspace:GetServerTimeNow()+3);task.wait(3)
  local t=workspace:GetServerTimeNow();c.round.events.start(t);c.round:set('Playing',t+300)
 end
 prepare('TropicalIsland')
 task.wait(2)
 ask('drive')
 for name,data in report.clients.drive do
  check(name..' A/D HUD',data.ad)
  report.cameraNeedsVisibleClient=true
  check(name..' wake active',data.wake)
  check(name..' blade splash at water',data.splash)
 end
 local boat=next(c.physics.boats);local p=boat.members[1];local r=c.physics.players[p]
 c.physics:eject(p,Vector3.zero,Vector3.zero,true)
 r.character:PivotTo(CFrame.new(boat.hull.Position+Vector3.new(5,-2,0)));task.wait(.6)
 ask('fall')
 check('ragdoll paddle cleared',not p.Character:FindFirstChild('EquippedPaddle'))
 c.physics:recover(r,true);c.physics:right(boat)
 r.character:PivotTo(boat.model.Seat1.CFrame+Vector3.new(4,0,0));r.root.AssemblyLinearVelocity=Vector3.zero
 check('reboard accepted',c.physics:interact(p,boat,1))
 waitFor(function()return r.state=='Seated' and p.Character:FindFirstChild('EquippedPaddle') end,6,'reboard')
 ask('idle')
 for name,data in report.clients.idle do check(name..' no stationary wake',data.stoppedWake) end
 -- Screenshot window; no teleport during this interval.
 shared:SetAttribute('EnvironmentTestStage','Capture')
 task.wait(1)
 for b in c.physics.boats do
  for _,gate in b.race.route do
   b.model:PivotTo(gate.CFrame*CFrame.new(0,-7,5));b.hull.AssemblyLinearVelocity=Vector3.zero
   b.race:resetSample(workspace:GetServerTimeNow());task.wait(.06)
   b.model:PivotTo(gate.CFrame*CFrame.new(0,-7,-5));b.hull.AssemblyLinearVelocity=Vector3.zero;task.wait(.12)
  end
  check('finish detected',b.race.finished~=nil)
 end
 ask('spectator')
 for name,data in report.clients.spectator do check(name..' FOV restored',data.restored) end
 c.round:set('Results');c.round.events.results();task.wait(.5)
 c.round:set('Resetting');c.round.events.reset();task.wait(1)
 ask('reset')
 for name,data in report.clients.reset do check(name..' wake objects removed',data.boatEffects==0) end
 return {ok=true,checks=#report.checks,maps=#report.environments,clients=3,reset=true,reboard=true,finish=true}
end
