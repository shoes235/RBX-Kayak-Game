return function()
 local shared=game.ReplicatedStorage.PaddlePanic
 local items=require(shared.ItemConfig)
 local settings=table.clone(require(shared.DataConfig));settings.RetryDelay=0
 local Data=require(game.ServerScriptService.PaddleData)
 local http=game:GetService("HttpService")
 local checks={}
 local function check(name,condition) assert(condition,name);table.insert(checks,name) end
 local store={saved=12000,fail=0,lost=0}
 function store:UpdateAsync(_,transform)
  if self.fail>0 then self.fail-=1;error("test: unavailable") end
  if self.onWrite then local hook=self.onWrite;self.onWrite=nil;hook() end
  self.saved=assert(transform(self.saved))
  if self.lost>0 then self.lost-=1;error("test: response lost") end
  return self.saved
 end
 local player={UserId=42,Parent=true,attributes={}}
 function player:SetAttribute(key,value) self.attributes[key]=value end
 function player:GetAttribute(key) return self.attributes[key] end
 local rotation={canPurchase=function(_,id)return id=="kayak_racing","NotInDailyShop" end}
 local data=Data.new(store,settings,rotation)
 check("legacy session loads",data:load(player))
 local initial=data:raceDrawOdds(player)
 check("legacy cash excluded and four starters granted",initial.Ok and initial.Balance==0 and initial.Odds.remaining==12 and #data:getRaceLoadout(player)==4)
 local unowned=next(initial.Odds.items)
 check("unowned equipment rejected",not data:shop(player,"EquipRaceItem",unowned))
 local single={Count=1,Revision=initial.Revision}
 local firstId=http:GenerateGUID(false)
 check("unknown-source money cannot pay",data:raceDraw(player,firstId,single).Code=="InsufficientPlayCoins")
 local paid={PlayerId=player.UserId,ProductId=1,PurchaseId="test-coin-pack"}
 check("premium receipt credits normal wallet only",data:receipt(player,paid,500) and store.saved.Coins==12500 and data:raceDrawOdds(player).Balance==0)
 check("receipt replay cannot fund draws",data:receipt(player,paid,500) and data:raceDraw(player,firstId,single).Code=="InsufficientPlayCoins" and store.saved.Coins==12500)
 check("negative and unsupported batch sizes rejected",data:raceDraw(player,firstId,{Count=-1,Revision=0}).Code=="InvalidDraw" and data:raceDraw(player,firstId,{Count=2,Revision=0}).Code=="InvalidDraw")
 check("invalid request identity rejected",data:raceDraw(player,"",single).Code=="InvalidDraw")
 local singlePrice,tenPrice=items.Draw.Prices[1],items.Draw.Prices[10]
 local earned=singlePrice*2+tenPrice
 check("play reward granted",data:participate(player,"r1") and data:complete(player,"r1",{total=earned},nil,nil,nil))
 check("round cannot yield twice",not data:complete(player,"r1",{total=earned},nil,nil,nil))
 store.lost=1
 local concurrent
 store.onWrite=function() concurrent=data:raceDraw(player,http:GenerateGUID(false),single) end
 local first=data:raceDraw(player,firstId,single)
 check("concurrent request during persistent write rejected",concurrent and concurrent.Code=="Busy")
 check("one debit despite lost store acknowledgement",first.Ok and #first.Items==1 and store.saved.RaceEarnedCoins==earned-singlePrice)
 local retry=data:raceDraw(player,firstId,single)
 check("same request returns original item",retry.Ok and retry.Items[1]==first.Items[1] and retry.Revision==first.Revision)
 check("stale revision cannot spend",data:raceDraw(player,http:GenerateGUID(false),single).Code=="StaleDraw")
 check("request ID cannot change count",data:raceDraw(player,firstId,{Count=10,Revision=0}).Code=="InvalidDraw")
 check("loadout limit enforced",not data:shop(player,"EquipRaceItem",first.Items[1]))
 local oldSlot=data:getRaceLoadout(player)[1]
 check("replace one slot",data:shop(player,"UnequipRaceItem",oldSlot) and data:shop(player,"EquipRaceItem",first.Items[1]))
 check("duplicate equipped rejected",not data:shop(player,"EquipRaceItem",first.Items[1]))
 local ten={Count=10,Revision=first.Revision}
 local tenId=http:GenerateGUID(false)
 store.fail=settings.Attempts
 local snapshot=player:GetAttribute("ShopInventory")
 check("outage retains pending transaction",data:raceDraw(player,tenId,ten).Code=="SavePending")
 check("pending rewards withheld from inventory",player:GetAttribute("ShopInventory")==snapshot)
 check("second request blocked during outage",data:raceDraw(player,http:GenerateGUID(false),ten).Code=="SavePending")
 local pack=data:raceDraw(player,tenId,ten)
 check("retry commits exactly ten",pack.Ok and #pack.Items==10 and pack.Odds.remaining==1 and pack.Balance==singlePrice)
 local seen={[first.Items[1]]=true}
 for _,id in pack.Items do assert(not seen[id] and not items.ById[id].IsStarterItem);seen[id]=true end
 check("short pool rejects full pack without charging",data:raceDraw(player,http:GenerateGUID(false),{Count=10,Revision=pack.Revision}).Code=="PoolTooSmall" and store.saved.RaceEarnedCoins==singlePrice)
 local last=data:raceDraw(player,http:GenerateGUID(false),{Count=1,Revision=pack.Revision})
 check("full collection has empty odds",last.Ok and last.Odds.remaining==0 and next(last.Odds.items)==nil and last.Balance==0)
 for _,id in data:getRaceLoadout(player) do assert(data:shop(player,"UnequipRaceItem",id)) end
 check("session releases",data:release(player))
 data=Data.new(store,settings,rotation)
 check("empty equipment and full collection persist",data:load(player) and #data:getRaceLoadout(player)==0 and data:raceDrawOdds(player).Odds.remaining==0)
 local replay=data:raceDraw(player,tenId,ten)
 check("rejoin replay has no charge",replay.Ok and table.concat(replay.Items,",")==table.concat(pack.Items,",") and store.saved.Coins==12500)
 assert(data:release(player))
 store.saved=1
 assert(data:load(player))
 local shop=require(shared.ShopCatalog)
 local item=shop.ById.kayak_racing
 local price=item.Price
 assert(data:participate(player,"r2") and data:complete(player,"r2",{total=price},nil,nil,nil))
 local bought=data:shop(player,"Buy",item.Id)
 check("ordinary spending cannot leave more earned coins than total coins",bought and store.saved.RaceEarnedCoins==1 and store.saved.Coins==1)
 assert(data:release(player))
 return checks
end
