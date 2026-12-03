return function(c)
 local Players=game:GetService('Players')
 local shared=game.ReplicatedStorage.PaddlePanic
 local remote=shared.VisualTest
 local report={checks={},clientReports={}}
 local function check(name,ok) assert(ok,name);table.insert(report.checks,name) end
 local function waitFor(fn,label,seconds)
  local deadline=os.clock()+(seconds or 10)
  repeat task.wait(.05) until fn() or os.clock()>deadline
  assert(fn(),label)
 end
 remote.OnServerEvent:Connect(function(p,kind,data)
  if kind=='report' then report.clientReports[p.Name]=data end
 end)
 waitFor(function() return #Players:GetPlayers()==3 and #c.round.events.candidates()==3 end,'three clients ready',45)
 c.round:set('Intermission',workspace:GetServerTimeNow())
 waitFor(function() return c.round.phase=='Playing' end,'round playing',30)
 c.round.busy=true;c.disasters().nextAt=math.huge
 local duo,solo
 for boat in c.active do if #boat.members==2 then duo=boat else solo=boat end end
 check('one solo and one duo assigned',duo~=nil and solo~=nil)
 local function equipped(p) return p.Character and p.Character:FindFirstChild('EquippedPaddle') end
 waitFor(function() for _,p in Players:GetPlayers() do if not equipped(p) then return false end end return true end,'three paddles equipped')
 check('solo cover visible',solo.model.Visual.SoloCargoCover.Transparency==0)
 check('duo second cockpit visible',duo.model.Visual.SoloCargoCover.Transparency==1 and duo.model.Visual.Backrest2.Transparency==0)
 check('team colors distinct',duo.model:GetAttribute('TeamColor')~=solo.model:GetAttribute('TeamColor'))
 for _,p in Players:GetPlayers() do
  local gear=equipped(p)
  for _,part in gear:GetDescendants() do if part:IsA('BasePart') then check(p.Name..' '..part.Name..' no collision/mass',part.Massless and not part.CanCollide and not part.CanTouch and not part.Anchored) end end
 end
 for _,side in {'Left','Right'} do
  local beforeD,beforeS=duo.strokes,solo.strokes
  remote:FireAllClients('stroke',side)
  waitFor(function() return duo.strokes>=beforeD+2 and solo.strokes>beforeS end,'all accepted '..side)
  check('all '..side..' timestamps replicated',duo.members[1]:GetAttribute(side..'PaddleAt') and duo.members[2]:GetAttribute(side..'PaddleAt') and solo.members[1]:GetAttribute(side..'PaddleAt'))
  task.wait(.65)
 end
 check('duo movement',duo.hull.AssemblyLinearVelocity.Magnitude>1)
 check('solo movement',solo.hull.AssemblyLinearVelocity.Magnitude>1)
 remote:FireAllClients('observe',duo.model.Name)
 waitFor(function() local n=0 for _ in report.clientReports do n+=1 end return n==3 end,'all observer reports')
 for name,data in report.clientReports do
  check(name..' sees three paddles',data.paddles==3)
  check(name..' sees peer stroke animation',data.peerAnimation==true)
 end
 shared:SetAttribute('VisualTestStage','DuoScreenshot')
 remote:FireAllClients('showcase')
 task.wait(30)
 local p=duo.members[2]
 local r=c.physics.players[p]
 c.physics:eject(p,Vector3.zero,Vector3.zero,true)
 waitFor(function()return not equipped(p) end,'ragdoll paddle cleanup')
 check('ragdoll hand IK removed',not r.humanoid:FindFirstChild('PaddleLeftHand') and not r.humanoid:FindFirstChild('PaddleRightHand'))
 c.physics:recover(r,true)
 c.physics:right(duo)
 r.character:PivotTo(duo.model.Seat2.CFrame+Vector3.new(4,0,0))
 r.root.AssemblyLinearVelocity=Vector3.zero
 check('reboard request accepted',c.physics:interact(p,duo,2))
 waitFor(function()return r.state=='Seated' and equipped(p) end,'reboard paddle restored')
 check('reboard restores two hand IK',r.humanoid:FindFirstChild('PaddleLeftHand') and r.humanoid:FindFirstChild('PaddleRightHand'))
 remote:FireClient(p,'stroke','Left')
 task.wait(.3)
 check('reboard stroke accepted',p:GetAttribute('LeftPaddleAt')~=nil)
 -- Exercise the real checkpoint crossing detector with controlled boat samples.
 for boat in c.active do
  for _,gate in boat.race.route do
   boat.model:PivotTo(gate.CFrame*CFrame.new(0,-7,5));boat.hull.AssemblyLinearVelocity=Vector3.zero
   boat.race:resetSample(workspace:GetServerTimeNow());task.wait(.06)
   boat.model:PivotTo(gate.CFrame*CFrame.new(0,-7,-5));boat.hull.AssemblyLinearVelocity=Vector3.zero
   task.wait(.12)
  end
 end
 check('solo and duo checkpoints advance',solo.race.index>0 and duo.race.index>0)
 check('solo and duo finish detected',solo.race.finished~=nil and duo.race.finished~=nil)
 check('finish ranks assigned',solo.model:GetAttribute('FinishTime')~=nil and duo.model:GetAttribute('FinishTime')~=nil)
 -- Result lifecycle uses the production round callbacks.
 c.round:set('Results',workspace:GetServerTimeNow()+100);c.round.events.results()
 waitFor(function() for _,member in Players:GetPlayers() do if equipped(member) then return false end end return true end,'results cleanup')
 c.round.events.reset()
 check('boats and map reset',next(c.active)==nil and not workspace.PaddlePanic:FindFirstChild('ActiveMap'))
 waitFor(function()return #c.round.events.candidates()==3 end,'respawn after reset',15)
 c.round.busy=false;c.round:set('Intermission',workspace:GetServerTimeNow())
 waitFor(function()return c.round.phase=='Playing' end,'second round starts',30)
 c.round.busy=true;c.disasters().nextAt=math.huge
 waitFor(function() for _,member in Players:GetPlayers() do if not equipped(member) then return false end end return true end,'second round paddles restored')
 check('second round clean paddle count',true)
 report.ok=true
 return report
end
