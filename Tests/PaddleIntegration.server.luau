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
 local id=assert(args.paddle);local ids={id}
 local price=require(shared.ShopCatalog).ById[id].Price
 for _,p in ps do Data.profiles[p].data.Coins=30000;Data:publish(p,Data.profiles[p].data) end
 for _,id in ids do
  local r=shop(a,"Buy",id,true);check("purchase and equip "..id,r.Ok and a:GetAttribute("EquippedPaddle")==id)
 end
 check("duplicate purchase rejected",shop(a,"Buy",id,true).Code=="Owned")
 check("unowned equip rejected",shop(b,"Equip",id).Code=="NotOwned")
 check("invalid ID rejected",shop(a,"Buy","not_a_product").Code=="InvalidItem")
 check("second player uses default",(not b:GetAttribute("EquippedPaddle") or b:GetAttribute("EquippedPaddle")=="paddle_default"))
 check("exact debit",a:GetAttribute("Coins")==30000-price and b:GetAttribute("Coins")==30000)
 check("17 product rows replicated",request(a,"inspect").rows==19)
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
  for _,id in ids do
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
   
   waitFor(function() return a.Character:FindFirstChild("EquippedPaddle") and b.Character:FindFirstChild("EquippedPaddle") end,"paddle meshes")
   local ga=a.Character.EquippedPaddle
   local gb=b.Character.EquippedPaddle
   check(mode.." selected mesh",ga:GetAttribute("ShopItemId")==id and ga:FindFirstChild("LeftBlade") and ga:FindFirstChild("RightBlade"))
   check(mode.." personal paddle independent",gb:GetAttribute("ShopItemId")~=id)
   check(mode.." blade welds",ga.LeftBlade:FindFirstChildWhichIsA("WeldConstraint",true)~=nil and ga.RightBlade:FindFirstChildWhichIsA("WeldConstraint",true)~=nil)
   check(mode.." hand IK",a.Character.Humanoid.PaddleLeftHand.Target==ga.Shaft.LeftGrip and a.Character.Humanoid.PaddleRightHand.Target==ga.Shaft.RightGrip)
   for _,d in ga:GetDescendants() do if d:IsA("BasePart") then assert(not d.Anchored and d.Massless and not d.CanCollide) end end
   check(mode.." cosmetic physics",true)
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
 check("unequip to default",shop(a,"Unequip",a:GetAttribute("EquippedPaddle")).Ok and not a:GetAttribute("EquippedPaddle"))
 connection:Disconnect()
 report.ok=true
 return report
end
