-- Requires a disposable DUO StudioTestService session and its real client bridge.
return function(ctx)
 local shared=game.ReplicatedStorage.PaddlePanic
 local config=require(shared.ItemConfig)
 local data=ctx.data
 local report={checks={},clients={},contacts={}}
 local function check(name,ok)
  assert(ok,name);table.insert(report.checks,name)
 end
 local function waitFor(name,probe,limit)
  local untilTime=os.clock()+(limit or 15)
  repeat
   local result=probe()
   if result then return result end
   task.wait(.05)
  until os.clock()>untilTime
  error("Timeout "..name.." / "..ctx.round.phase)
 end
 ctx.round.busy=true
 local ok,err=xpcall(function()
  check("session-only and DUO",data.store==nil and shared:GetAttribute("ServerType")=="DUO")
  local players=game.Players:GetPlayers()
  waitFor("two ready clients",function()
   players=game.Players:GetPlayers()
   return #players==2 and #ctx.round.events.candidates()==2 and ctx.ready[players[1]] and ctx.ready[players[2]]
  end,110)
  local chosen={[players[1]]="WaterGun",[players[2]]="PhoenixTube"}
  for _,p in players do
   local draw=config.Draw
   local price=draw.price(draw.ById.BOX_NORMAL,10)*4+draw.price(draw.ById.BOX_NORMAL,1)*2
   check(p.Name.." acquired play coins",data:participate(p,"test42") and data:complete(p,"test42",{total=price},nil,nil,nil))
   local result=shared.Race42MultiProbe:InvokeClient(p,"acquire",chosen[p])
   check(p.Name.." 42 unique client grants + exact debit",result.grants==42 and result.balance==0 and result.userId==p.UserId)
   local deck=data:getRaceLoadout(p)
   check(p.Name.." server accepted own 1-slot deck",#deck==1 and deck[1]==chosen[p])
   table.insert(report.clients,{user=p.UserId,item=chosen[p],grants=result.grants})
  end
  local voting=ctx.voting
  voting.config=table.clone(voting.config)
  local classic
  for _,mode in voting.config.Modes do if mode.Id=="Classic" then classic=mode;break end end
  assert(classic,"Classic test fixture unavailable")
  voting.config.Modes={classic}
  local timing=ctx.round.config
  for _,key in {"Intermission","VoteSeconds","MapVoteSeconds","RevealSeconds","MinimumSeconds","PreviewSeconds","Countdown"} do timing[key]=1 end
  timing.MinimumPlayers=2
  ctx.round.busy=false
  waitFor("normal round entered",function()return ctx.round.phase=="Playing" and next(ctx.active) end,95)
  ctx.round.busy=true
  local boat=next(ctx.active)
  check("one two-seat kayak",next(ctx.active,boat)==nil and boat.members[1] and boat.members[2] and boat.model:GetAttribute("Mode")=="Duo")
  waitFor("both riders seated",function()return ctx.physics:canPaddle(boat.members[1],boat) and ctx.physics:canPaddle(boat.members[2],boat) end,20)
  local used={}
  for seat=1,2 do
   local rider=boat.members[seat]
   local goal=chosen[rider]
   local box
   for _,part in ctx.getMap().ItemBoxes:GetChildren() do
    if part:IsA("BasePart") and part:GetAttribute("RestingTransparency") and not used[part] then box=part;break end
   end
   assert(box,"missing bound race box")
   used[box]=true
   local contacts=0
   local watch=box.Touched:Connect(function(part)if part==boat.hull then contacts+=1 end end)
   box.CFrame=boat.hull.CFrame
   boat.hull:ApplyImpulse(boat.hull.CFrame.LookVector*boat.hull.AssemblyMass*2)
   waitFor("actual box/hull contact and active rider reward: "..goal,function()
    return contacts>0 and box.Transparency==1 and boat.model:GetAttribute("Item")==goal
   end,10)
   watch:Disconnect()
   check("seat "..seat.." pool isolated",boat.model:GetAttribute("ItemPool")==config.ById[goal].ItemId)
   table.insert(report.contacts,{seat=seat,goal=goal,touches=contacts})
   task.wait(config.RouletteDuration+.15)
   check("real client sent use",shared.Race42MultiProbe:InvokeClient(rider,"item")==rider.UserId)
   waitFor("server accepted "..goal,function()return boat.model:GetAttribute("ItemUsed")==goal and boat.model:GetAttribute("ItemUserId")==rider.UserId and boat.model:GetAttribute("Item")==nil end)
   if goal=="WaterGun" then
    waitFor("water projectile ended",function()return not boat.raceShots or #boat.raceShots==0 end,6)
    check("projectile spared own kayak and both paddlers",boat.model:GetAttribute("ItemHitAt")==nil and boat.model.Seat1.Occupant~=nil and boat.model.Seat2.Occupant~=nil)
   else
    check("phoenix recovery armed",boat.tubeCharges==1)
    rider.Character.Humanoid.Sit=false
    waitFor("physical unseat spent charge and reseated rider",function()
     return boat.tubeCharges==0 and boat.model:GetAttribute("TubeBlockedAt") and ctx.physics:canPaddle(rider,boat)
    end,15)
    check("phoenix boost and living teammate after recovery",boat.driveItem and boat.driveItem.item.Id=="PhoenixTube" and boat.model.Seat1.Occupant and boat.model.Seat2.Occupant)
   end
  end
 end,debug.traceback)
 report.ok=ok
 if not ok then report.error=tostring(err) end
 return report
end
