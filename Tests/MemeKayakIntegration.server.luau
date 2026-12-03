return function(c)
 local shared=game.ReplicatedStorage.PaddlePanic
 local Players=game:GetService("Players")
 local Http=game:GetService("HttpService")
 local args=game:GetService("StudioTestService"):GetTestArgs()
 local skins=require(shared.MemeKayakCatalog)
 local cosmetics=require(game.ServerScriptService.PaddleCosmetics)
 local remote=shared.MemeKayakTest
 local Data=c.data
 assert(Data.store==nil,"Never write actual player profiles in integration tests")
 c.round.busy=true
 local report={mode=args.mode,checks={},skins={}}
 if args.dataTest then report.data=require(game.ServerStorage.MemeKayakData)() end
 local replies,ready={},{}
 local conn=remote.OnServerEvent:Connect(function(p,id,result)
  if id=="ready" then ready[p]=true else replies[p.UserId..":"..id]=result end
 end)
 local function check(name,value) assert(value,name);table.insert(report.checks,name) end
 local function waitFor(fn,label,seconds)
  local deadline=os.clock()+(seconds or 20)
  repeat task.wait(.05) until fn() or os.clock()>deadline
  assert(fn(),"Timeout: "..label)
 end
 local serial=0
 local function request(p,action,payload)
  serial+=1;local id=tostring(serial);local key=p.UserId..":"..id
  remote:FireClient(p,id,action,payload)
  waitFor(function() return replies[key]~=nil end,"client "..action)
  local result=replies[key];replies[key]=nil;return result
 end
 local function shop(p,action,id,equip)
  task.wait(.36);return request(p,"shop",{action,id,equip==true})
 end
 waitFor(function()
  local ps=Players:GetPlayers()
  for _,player in ps do if not ready[player] or not Data:ready(player) then return false end end
  return #ps==(args.players or 2) and #c.round.events.candidates()==#ps and Data.dailyShop and Data.dailyShop.rotation
 end,"two clients and daily shop",90)
 local ps=Players:GetPlayers();table.sort(ps,function(a,b)return a.UserId<b.UserId end)
 local a,b=ps[1],ps[2]
 for _,p in ps do Data.profiles[p].data.Coins=100000;Data:publish(p,Data.profiles[p].data) end
 c.sessions.serverType=args.mode;shared:SetAttribute("ServerType",args.mode)
 if args.mode=="DUO" then local party={leader=a,members={a,b}};c.sessions.parties[a]=party;c.sessions.parties[b]=party;c.sessions:publish(party) end
 c.voting.mode="Classic";c.voting.map="TropicalIsland";c.modes:choose("Classic")
 c.round:set("Preparing")
 check("prepare race",c.round.events.prepare(c.round.events.candidates(),workspace:GetServerTimeNow()+1))
 c.round:set("Starting");task.wait(1)
 c.round.events.start(workspace:GetServerTimeNow());c.round:set("Playing",workspace:GetServerTimeNow()+600)
 local boat=c.kayaks[a]
 waitFor(function() return c.physics:occupied(boat)==(args.mode=="DUO" and 2 or 1) end,"seated crew")
 a=Players:GetPlayerByUserId(tonumber(boat.model.Name))
 b=(ps[1]==a and ps[2] or ps[1]) or a
 if args.load then
  local ids={"KAYAK_BATHTUB","KAYAK_CROCODILE","KAYAK_CARDBOARD","KAYAK_UFO"}
  for index,player in ps do player:SetAttribute("EquippedKayak",ids[index]);cosmetics.boat(c.kayaks[player].model) end
 end
 local hull=boat.hull
 local start=boat.start
 local size=hull.Size
 local seats={hull.CFrame:ToObjectSpace(boat.model.Seat1.CFrame),hull.CFrame:ToObjectSpace(boat.model.Seat2.CFrame)}
 local function compareDrive()
  local clones={}
  for index=1,2 do
   local clone=boat.model:Clone();clone.Name="MemeDriveVerification"
   for _,v in clone:GetDescendants() do
    if v.Name=="SeatWeld" then v:Destroy()
    elseif v:IsA("BasePart") then v.Anchored=false
    elseif v:IsA("VectorForce") or v:IsA("Torque") or v:IsA("AlignOrientation") then v.Enabled=false end
   end
   if index==1 then clone.ShopVisual:Destroy() end
   clone:PivotTo(CFrame.new(30000+index*30,500,0));clone.Parent=workspace;table.insert(clones,clone)
  end
  game:GetService("RunService").Heartbeat:Wait()
  local cfg=require(shared.KayakConfig)
  for _,clone in clones do
   clone.Hull:SetNetworkOwner(nil)
   clone.Hull.AssemblyLinearVelocity=Vector3.zero
   clone.Hull.AssemblyAngularVelocity=Vector3.new(0,cfg.StrokeYaw,0)
   clone.Hull:ApplyImpulse(Vector3.new(0,0,-cfg.StrokeSpeed)*clone.Hull.AssemblyMass)
  end
  game:GetService("RunService").Heartbeat:Wait()
  local result={}
  for _,clone in clones do table.insert(result,{linear=clone.Hull.AssemblyLinearVelocity*Vector3.new(1,0,1),angular=clone.Hull.AssemblyAngularVelocity});clone:Destroy() end
  return result[1],result[2]
 end
 local originalCoins=a:GetAttribute("Coins")
 local spent=0
 for _,skin in skins.Items do
  if args.skin and args.skin~=skin.Id then continue end
  local rotation=Data.dailyShop.rotation
  rotation.ItemIds={skin.Id};rotation.StartsAt=os.time()-10;rotation.EndsAt=os.time()+3600
  shared:SetAttribute("DailyShopRotation",Http:JSONEncode(rotation))
  check("unowned equip "..skin.Id,shop(b,"Equip",skin.Id).Code=="NotOwned")
  -- Baseline and cosmetic share the same actual seated characters and physical parts.
  a:SetAttribute("EquippedKayak","kayak_classic");cosmetics.boat(boat.model);task.wait(.1)
  local mass=hull.AssemblyMass
  local center=hull.CFrame:PointToObjectSpace(hull.AssemblyCenterOfMass)
  local buy=shop(a,"Buy",skin.Id,true);check("buy "..skin.Id,buy.Ok)
  spent+=skin.Price;check("exact debit "..skin.Id,a:GetAttribute("Coins")==originalCoins-spent)
  check("duplicate rejected "..skin.Id,shop(a,"Buy",skin.Id,true).Code=="Owned")
  check("no duplicate debit "..skin.Id,a:GetAttribute("Coins")==originalCoins-spent)
  waitFor(function()return boat.model:GetAttribute("CosmeticKayak")==skin.Id end,"skin applied")
  check("mass unchanged "..skin.Id,math.abs(hull.AssemblyMass-mass)<.001)
  local centerError=(hull.CFrame:PointToObjectSpace(hull.AssemblyCenterOfMass)-center).Magnitude
  check("seated center unchanged "..skin.Id,centerError<.08)
  check("hull unchanged "..skin.Id,hull.Size==size and hull.AssemblyRootPart==hull)
  for i=1,2 do check("physical seat "..i.." "..skin.Id,(hull.CFrame:ToObjectSpace(boat.model["Seat"..i].CFrame).Position-seats[i].Position).Magnitude<.001) end
  for _,p in boat.model.ShopVisual:GetDescendants() do
   if p:IsA("BasePart") then assert(p.Massless and not p.EnableFluidForces and not p.CanCollide and not p.CanTouch and not p.CanQuery and not p.Anchored,"Cosmetic physics flags") end
  end
  local config=args.mode=="DUO" and skin.DuoSeatConfig or skin.SoloSeatConfig
  local asset=shared.ShopAssets[skin.ModelReference]
  local reference=asset:FindFirstChildWhichIsA("BasePart",true)
  local applied=boat.model.ShopVisual:FindFirstChild(reference.Name,true)
  local visualPivot=applied.CFrame*(asset:GetPivot():ToObjectSpace(reference.CFrame)):Inverse()
  for slot,cf in config do
   check("model seat anchor "..slot.." "..skin.Id,(visualPivot*cf).Position:FuzzyEq(boat.model["Seat"..slot].Position,.01))
  end
  local baselineDrive,skinDrive=compareDrive()
  check("identical paddle acceleration "..skin.Id,baselineDrive.linear.Magnitude>0 and skinDrive.linear:FuzzyEq(baselineDrive.linear,.001))
  check("identical paddle rotation "..skin.Id,baselineDrive.angular.Magnitude>0 and skinDrive.angular:FuzzyEq(baselineDrive.angular,.001))
  local inspection=request(a,"inspect",skin.ModelReference)
  check("paddle rig "..skin.Id,inspection.gear)
  check("daily 3D preview "..skin.Id,inspection.preview)
  boat.model:PivotTo(start);hull.AssemblyLinearVelocity=Vector3.zero;hull.AssemblyAngularVelocity=Vector3.zero
  local before=boat.strokes
  request(boat.members[1],"stroke","Left");task.wait(.2)
  request(args.mode=="DUO" and boat.members[2] or a,"stroke","Right");task.wait(.2)
  check("actual paddle inputs "..skin.Id,boat.strokes>=before+2)
  check("finite movement "..skin.Id,hull.AssemblyLinearVelocity.Magnitude<200 and hull.AssemblyLinearVelocity.Magnitude>0)
  -- Controlled weak contact exercises the actual collision entry point without random ejection.
  if skin.CosmeticEffect=="ToiletPlop" then check("impact sound loaded",request(a,"watchImpact").loaded) end
  local obstacle=Instance.new("Part");obstacle.Anchored=true;obstacle.Size=Vector3.one
  obstacle.CFrame=CFrame.new(hull.Position+Vector3.xAxis*8);obstacle.Parent=workspace
  boat.startsAt=0;boat.collisionUntil=0;boat.shieldUntil=0;boat.previousVelocity=Vector3.xAxis*12
  c.physics:collision(boat,obstacle)
  if skin.CosmeticEffect=="ToiletPlop" then
   waitFor(function()return request(a,"impactCount").count>=1 end,"first impact audio acknowledgement",10)
   task.wait(1.5);obstacle.CFrame=CFrame.new(hull.Position+Vector3.xAxis*8)
   boat.collisionUntil=0;boat.previousVelocity=Vector3.xAxis*12;c.physics:collision(boat,obstacle)
   waitFor(function()return request(a,"impactCount").count>=2 end,"second impact audio acknowledgement",10)
   local soundReport=request(a,"impactCount");check("equal strength repeated impact sound "..Http:JSONEncode(soundReport),soundReport.count>=2)
  end
  obstacle:Destroy()
  check("collision recognized "..skin.Id,(boat.model:GetAttribute("LastImpact") or 0)>=12)
  local fall=args.fall and require(game.ServerStorage.MemeKayakFall)(c,boat,skin.Id)
  table.insert(report.skins,{speed=skinDrive.linear.Magnitude,yaw=skinDrive.angular.Y,visual=args.capturePose and inspection.visual or nil,fall=fall,id=skin.Id,mass=mass,centerError=centerError,strokes=boat.strokes-before,motion=inspection.motion})
 end
 if args.load then
  task.wait(10)
  report.load={}
  for _,player in ps do table.insert(report.load,request(player,"measure")) end
  local equipped=a:GetAttribute("EquippedKayak")
  for _,player in ps do player:SetAttribute("EquippedKayak","kayak_classic");cosmetics.boat(c.kayaks[player].model) end
  task.wait(5);report.baselineLoad={}
  for _,player in ps do table.insert(report.baselineLoad,request(player,"measure")) end
  a:SetAttribute("EquippedKayak",equipped);cosmetics.boat(boat.model)
 end
 check("unequip",shop(a,"Unequip",a:GetAttribute("EquippedKayak")).Ok)
 waitFor(function()return not boat.model:FindFirstChild("ShopVisual") end,"visual removed")
 check("original restored",boat.model:GetAttribute("CosmeticKayak")=="kayak_classic")
 conn:Disconnect();report.ok=true;return report
end
