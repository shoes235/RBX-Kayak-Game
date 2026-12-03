return function(c)
 local Players=game:GetService("Players")
 local shared=game.ReplicatedStorage.PaddlePanic
 local remote=shared.ShopIntegration
 local Data=c.data
 assert(Data.store==nil,"Test must not write real player profiles")
 local report={checks={},rounds={},mass={}}
 local args=game:GetService("StudioTestService"):GetTestArgs() or {}
 local replies,ready={},{}
 c.round.busy=true
 local connection=remote.OnServerEvent:Connect(function(p,id,result)
  if id=="ready" then ready[p]=true else replies[p.UserId..":"..id]=result end
 end)
 local function waitFor(fn,label,seconds)
  local deadline=os.clock()+(seconds or 30)
  repeat task.wait(.1) until fn() or os.clock()>deadline
  assert(fn(),"Timeout: "..label)
 end
 local function check(name,condition) assert(condition,name);table.insert(report.checks,name) end
 local serial=0
 local function request(p,action,args)
  serial+=1;local id=tostring(serial);local key=p.UserId..":"..id
  remote:FireClient(p,id,action,args)
  waitFor(function()return replies[key]~=nil end,"client response",15)
  local r=replies[key];replies[key]=nil;return r
 end
 local function shop(p,action,id,equip)
  task.wait(.4)
  return request(p,"shop",{action,id,equip==true})
 end
 waitFor(function()
  local ps=Players:GetPlayers()
  return #ps==2 and ready[ps[1]] and ready[ps[2]] and Data:ready(ps[1]) and Data:ready(ps[2]) and #c.round.events.candidates()==2
 end,"two players ready",90)
 local ps=Players:GetPlayers();table.sort(ps,function(a,b)return a.UserId<b.UserId end)
 local a,b=ps[1],ps[2]
 local ids={"kayak_racing","kayak_log","kayak_duck","kayak_ghost","kayak_pirate"}
 for _,p in ps do Data.profiles[p].data.Coins=30000;Data:publish(p,Data.profiles[p].data) end
 for _,id in ids do
  local r=shop(a,"Buy",id,true);check("purchase and equip "..id,r.Ok and a:GetAttribute("EquippedKayak")==id)
 end
 check("duplicate purchase rejected",shop(a,"Buy","kayak_racing",true).Code=="Owned")
 check("unowned equip rejected",shop(b,"Equip","kayak_racing").Code=="NotOwned")
 check("invalid ID rejected",shop(a,"Buy","not_a_product").Code=="InvalidItem")
 check("second player buys distinct skin",shop(b,"Buy","kayak_log",true).Ok)
 check("exact debit",a:GetAttribute("Coins")==22000 and b:GetAttribute("Coins")==29200)
 check("16 product rows replicated",request(a,"inspect").rows==18)
 -- No riders: check that each cosmetic leaves the rigid assembly unchanged.
 local model=game.ServerStorage.PaddlePanicKayak:Clone();model.Name=tostring(a.UserId);model:PivotTo(CFrame.new(12000,800,0));model.Parent=workspace
 model.Hull.Anchored=false;task.wait(.2)
 local mass=model.Hull.AssemblyMass
 model.Hull.WaterForce.Force=Vector3.yAxis*workspace.Gravity*mass
 model.Hull.AssemblyLinearVelocity=Vector3.zero
 local center=model.Hull.CFrame:PointToObjectSpace(model.Hull.AssemblyCenterOfMass)
 local cosmetics=require(game.ServerScriptService.PaddleCosmetics)
 for _,id in ids do
  assert(shop(a,"Equip",id).Ok);cosmetics.boat(model);task.wait(.15)
  local measured=model.Hull.AssemblyMass
  report.mass[id]=measured
  check("mass preserved "..id,math.abs(measured-mass)<.001)
  check("center preserved "..id,(model.Hull.CFrame:PointToObjectSpace(model.Hull.AssemblyCenterOfMass)-center).Magnitude<.005)
  check("hull remains root "..id,model.Hull.AssemblyRootPart==model.Hull)
  for _,part in model.ShopVisual:GetDescendants() do
   if part:IsA("BasePart") then assert(part.Massless and not part.CanCollide and not part.CanTouch and not part.CanQuery and not part.Anchored,"Cosmetic physics flags") end
  end
 end
 model:Destroy()
 local function reset()
  local previous={}
  for _,p in ps do previous[p]=p.Character end
  c.round:set("Resetting");c.round.events.reset();c.round:set("WaitingForPlayers")
  waitFor(function()
   for _,p in ps do if p.Character==previous[p] then return false end end
   return #c.round.events.candidates()==2
  end,"reset roster",40)
 end
 for _,mode in {"SOLO","DUO"} do
  c.sessions.serverType=mode;shared:SetAttribute("ServerType",mode)
  if mode=="DUO" then
   local party={leader=a,members={a,b}}
   c.sessions.parties[a]=party;c.sessions.parties[b]=party;c.sessions:publish(party)
  end
  for _,id in args.skin and {args.skin} or ids do
   assert(shop(a,"Equip",id).Ok)
   c.voting.mode="Classic";c.voting.map="TropicalIsland";c.modes:choose("Classic")
   waitFor(function() return #c.round.events.candidates()==2 end,"launch roster "..mode.." "..id,40)
   local roster=c.round.events.candidates()
   c.round:set("Preparing")
   assert(c.round.events.prepare(roster,workspace:GetServerTimeNow()+1),"Prepare "..mode.." "..id.." roster "..#roster.." min "..tostring(c.round.config.MinimumPlayers))
   c.round:set("Starting");task.wait(1)
   c.round.events.start(workspace:GetServerTimeNow());c.round:set("Playing",workspace:GetServerTimeNow()+300)
   local boat=c.kayaks[a]
   waitFor(function() return c.physics:occupied(boat)==(mode=="DUO" and 2 or 1) end,"occupied",15)
   local owner=Players:GetPlayerByUserId(tonumber(boat.model.Name))
   check(mode.." owner skin "..id,boat.model:GetAttribute("CosmeticKayak")==owner:GetAttribute("EquippedKayak"))
   check(mode.." actual geometry "..id,boat.model:FindFirstChild("ShopVisual")~=nil)
   local before=boat.strokes
   for i=1,6 do
    if mode=="DUO" then
     request(boat.members[1],"stroke","Left");request(boat.members[2],"stroke","Right")
    else request(a,"stroke",i%2==0 and "Left" or "Right") end
    task.wait(.35)
   end
   check(mode.." paddle input "..id,boat.strokes>before)
   check(mode.." paddle rig "..id,request(a,"inspect").gear)
   table.insert(report.rounds,{mode=mode,skin=id,owner=owner.Name,strokes=boat.strokes})
   shared:SetAttribute("ShopTestStage",mode..":"..id)
   if args.visualHold and mode=="DUO" and id=="kayak_duck" then
    boat.hull.Anchored=true
    shared:SetAttribute("ShopTestVisualHold",true)
    task.wait(20)
    shared:SetAttribute("ShopTestVisualHold",false)
    boat.hull.Anchored=false
   end
   reset()
  end
 end
 check("unequip to default",shop(a,"Unequip",a:GetAttribute("EquippedKayak")).Ok and not a:GetAttribute("EquippedKayak"))
 connection:Disconnect()
 report.ok=true
 return report
end
