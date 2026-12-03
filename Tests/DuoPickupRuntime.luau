-- Test-only ServerStorage module, called after both riders have paddled.
return function(ctx,boat,check,waitFor)
 local model=boat.model
 local first,second=boat.members[1],boat.members[2]
 local humanoid=first.Character.Humanoid
 local seat=model.Seat1
 local originalMode=ctx.modes.mode
 local oldFirst,oldSecond=boat.loadouts[first],boat.loadouts[second]
 local oldNext,oldPool=boat.nextItemSeat,boat.itemLoadout
 local attributes={}
 for _,name in {"Item","ItemPool","ItemReadyAt"} do attributes[name]=model:GetAttribute(name) end
 local box=Instance.new("Part")
 box.Name="DuoPickupProbe"
 box.Anchored=true
 box.CanTouch=false
 box:SetAttribute("RestingTransparency",0)
 -- Use independent boxes so normal respawn cooldown remains active.
 local function draw(id)
  local probe=box:Clone()
  probe.Parent=game.ServerStorage
  model:SetAttribute("Item",nil)
  local now=workspace:GetServerTimeNow()
  local granted=ctx.collectBox(boat,probe,now)
  local consumed=probe.Transparency==1
  probe:Destroy()
  check("collect "..id.." from eligible rider",granted and consumed
   and model:GetAttribute("Item")==id and model:GetAttribute("ItemPool")==id
   and model:GetAttribute("ItemReadyAt")>now)
 end
 local ok,err=xpcall(function()
  ctx.modes.mode="ItemRace"
  boat.loadouts[first]={"Rocket"}
  boat.loadouts[second]={"WaterShield"}
  boat.nextItemSeat=1
  draw("Rocket")
  draw("WaterShield")
  check("pickup alternates back to first seat",boat.nextItemSeat==1)
  humanoid.Sit=false
  waitFor("first physical seat empty",function() return seat.Occupant==nil end,4)
  draw("WaterShield")
 end,debug.traceback)
 ctx.modes.mode=originalMode
 boat.loadouts[first],boat.loadouts[second]=oldFirst,oldSecond
 boat.nextItemSeat,boat.itemLoadout=oldNext,oldPool
 for _,name in {"Item","ItemPool","ItemReadyAt"} do model:SetAttribute(name,attributes[name]) end
 box:Destroy()
 if seat.Occupant~=humanoid then
  waitFor("restore first rider after pickup test",function()
   if seat.Occupant==humanoid then return ctx.physics:canPaddle(first,boat) end
   seat:Sit(humanoid)
   return false
  end,12)
 end
 assert(ok,err)
end
