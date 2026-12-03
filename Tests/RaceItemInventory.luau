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
 check("legacy cash excluded and built-ins occupy no equipment slots",initial.Ok and initial.Balance==0 and initial.BoxOdds.BOX_NORMAL.remaining==42 and #data:getRaceLoadout(player)==0)
 for _,box in items.Draw.Boxes do
  local odds=initial.BoxOdds[box.BoxId]
  local total=0
  for _,rarity in items.Draw.Rarities do
   assert(math.abs((odds.rarities[rarity] or 0)-box.RarityWeights[rarity]/100)<1e-9)
  end
  for id,prob in odds.items do assert(not items.ById[id].IsStarterItem);total+=prob end
  check(box.BoxId.." actual probabilities",math.abs(total-1)<1e-9)
 end
 check("unknown box rejected",data:raceDraw(player,http:GenerateGUID(false),{BoxId="BOX_FAKE",Revision=0}).Code=="InvalidDraw")
 local draw=require(game.ServerScriptService.RaceItemDraw)
 local box=items.Draw.ById.BOX_NORMAL
 local candidate=items.ById[box.RewardPool[1]]
 -- Synchronous probe in the isolated test module; restore configuration before asserting.
 candidate.IsActive=false
 local inactive=draw.odds({},box)
 candidate.IsActive=true
 candidate.IsGachaAvailable=false
 local unavailable=draw.odds({},box)
 candidate.IsGachaAvailable=true
 check("inactive and disabled items excluded from effective odds",inactive.items[candidate.Id]==nil and unavailable.items[candidate.Id]==nil
  and inactive.remaining==41 and unavailable.remaining==41)
 local unowned=next(initial.BoxOdds.BOX_NORMAL.items)
 check("unowned equipment rejected",not data:shop(player,"EquipRaceItem",unowned))
 local single={BoxId="BOX_NORMAL",Count=1,Revision=initial.Revision}
 local firstId=http:GenerateGUID(false)
 check("unknown-source money cannot pay",data:raceDraw(player,firstId,single).Code=="InsufficientPlayCoins")
 local paid={PlayerId=player.UserId,ProductId=1,PurchaseId="test-coin-pack"}
 check("premium receipt credits normal wallet only",data:receipt(player,paid,500) and store.saved.Coins==12500 and data:raceDrawOdds(player).Balance==0)
 check("receipt replay cannot fund draws",data:receipt(player,paid,500) and data:raceDraw(player,firstId,single).Code=="InsufficientPlayCoins" and store.saved.Coins==12500)
 check("negative and unsupported batch sizes rejected",data:raceDraw(player,firstId,{BoxId="BOX_NORMAL",Count=-1,Revision=0}).Code=="InvalidDraw" and data:raceDraw(player,firstId,{BoxId="BOX_NORMAL",Count=2,Revision=0}).Code=="InvalidDraw")
 check("invalid request identity rejected",data:raceDraw(player,"",single).Code=="InvalidDraw")
 local singlePrice,tenPrice=items.Draw.price(items.Draw.ById.BOX_NORMAL,1),items.Draw.price(items.Draw.ById.BOX_NORMAL,10)
 local earned=singlePrice*2+tenPrice*4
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
 check("request ID cannot change count",data:raceDraw(player,firstId,{BoxId="BOX_NORMAL",Count=10,Revision=0}).Code=="InvalidDraw")
 check("request ID cannot change box",data:raceDraw(player,firstId,{BoxId="BOX_PREMIUM",Revision=0}).Code=="InvalidDraw")
 check("equip a newly won item",data:shop(player,"EquipRaceItem",first.Items[1]))
 check("duplicate equipped rejected",not data:shop(player,"EquipRaceItem",first.Items[1]))
 local ten={BoxId="BOX_NORMAL",Count=10,Revision=first.Revision}
 local tenId=http:GenerateGUID(false)
 store.fail=settings.Attempts
 local snapshot=player:GetAttribute("ShopInventory")
 check("outage retains pending transaction",data:raceDraw(player,tenId,ten).Code=="SavePending")
 check("pending rewards withheld from inventory",player:GetAttribute("ShopInventory")==snapshot)
 check("second request blocked during outage",data:raceDraw(player,http:GenerateGUID(false),ten).Code=="SavePending")
 local pack=data:raceDraw(player,tenId,ten)
 check("retry commits exactly ten",pack.Ok and #pack.Items==10 and pack.BoxOdds.BOX_NORMAL.remaining==31 and pack.Balance==singlePrice+3*tenPrice)
 assert(data:shop(player,"EquipRaceItem",pack.Items[1]))
 assert(data:shop(player,"EquipRaceItem",pack.Items[2]))
 check("fourth slot available",data:shop(player,"EquipRaceItem",pack.Items[3]) and #data:getRaceLoadout(player)==4)
 local ok,full=data:shop(player,"EquipRaceItem",pack.Items[4])
 check("fifth slot refused",not ok and full=="LoadoutFull")
 local oldSlot=data:getRaceLoadout(player)[1]
 check("replace one slot",data:shop(player,"UnequipRaceItem",oldSlot) and data:shop(player,"EquipRaceItem",pack.Items[4]))
 local seen={[first.Items[1]]=true}
 for _,id in pack.Items do assert(not seen[id] and not items.ById[id].IsStarterItem);seen[id]=true end
 local collection=pack
 for index=1,3 do
  local purchase={BoxId="BOX_NORMAL",Count=10,Revision=collection.Revision}
  collection=data:raceDraw(player,http:GenerateGUID(false),purchase)
  assert(collection.Ok and #collection.Items==10)
  for _,id in collection.Items do assert(not seen[id]);seen[id]=true end
 end
 check("42 catalog rewards deplete without duplicates",collection.BoxOdds.BOX_NORMAL.remaining==1 and collection.Balance==singlePrice)
 check("short pool rejects full pack without charging",data:raceDraw(player,http:GenerateGUID(false),{BoxId="BOX_NORMAL",Count=10,Revision=collection.Revision}).Code=="PoolTooSmall" and store.saved.RaceEarnedCoins==singlePrice)
 local last=data:raceDraw(player,http:GenerateGUID(false),{BoxId="BOX_NORMAL",Count=1,Revision=collection.Revision})
 check("full collection has empty odds",last.Ok and last.BoxOdds.BOX_NORMAL.remaining==0 and next(last.BoxOdds.BOX_NORMAL.items)==nil and last.Balance==0)
 for _,id in data:getRaceLoadout(player) do assert(data:shop(player,"UnequipRaceItem",id)) end
 check("session releases",data:release(player))
 data=Data.new(store,settings,rotation)
 check("empty equipment and full collection persist",data:load(player) and #data:getRaceLoadout(player)==0 and data:raceDrawOdds(player).BoxOdds.BOX_NORMAL.remaining==0)
 local replay=data:raceDraw(player,tenId,ten)
 check("rejoin replay has no charge",replay.Ok and table.concat(replay.Items,",")==table.concat(pack.Items,",") and store.saved.Coins==12500)
 assert(data:release(player))
 for _,box in items.Draw.Boxes do
  store.saved=0
  assert(data:load(player))
  assert(data:participate(player,"box") and data:complete(player,"box",{total=box.Price},nil,nil,nil))
  local req={BoxId=box.BoxId,Revision=0}
  local guid=http:GenerateGUID(false)
  store.fail=settings.Attempts
  check(box.BoxId.." failure before disconnect",data:raceDraw(player,guid,req).Code=="SavePending")
  assert(data:release(player))
  data=Data.new(store,settings,rotation)
  assert(data:load(player))
  local recovered=data:raceDraw(player,guid,req)
  local id=recovered.Items[1]
  check(box.BoxId.." persisted grant after disconnect",recovered.Ok and recovered.Balance==0 and store.saved.Coins==0
   and store.saved.RaceOwned[id] and box.RarityWeights[items.ById[id].Rarity]>0 and not recovered.BoxOdds[box.BoxId].items[id])
  assert(data:release(player))
 end
 local function migrate(legacy,expanded,owned)
  store.saved={Version=2,BestTimes={},Coins=0,Participations=0,Finishes=0,Wins=0,
   LegacyRaceLoadout=legacy,RaceLoadout=expanded,RaceOwned=owned}
  assert(data:load(player))
  local deck=data:getRaceLoadout(player)
  assert(data:release(player))
  return table.concat(deck,",")
 end
 check("seven built-ins occupy no inventory slots",migrate({"RepairKit","Banana","Rocket","SuperPaddle","WaterBomb","WaterShield","Whirlpool"})=="" and next(store.saved.RaceOwned)==nil)
 check("explicit empty expanded selection survives",migrate({"SuperPaddle"},{},{SuperPaddle=true})=="" and store.saved.RaceOwned.SuperPaddle)
 check("previous ownership preserved for newly drawable items",migrate({},{"Banana","Unknown","SuperPaddle","Whirlpool","Whirlpool"},
  {Banana=true,SuperPaddle=true,Whirlpool=true})=="Banana,SuperPaddle,Whirlpool" and store.saved.RaceOwned.Banana)
 local premiumOwned={}
 for _,id in {"Magnet","Duck","SuperPaddle","Ice","Shockwave","AutoPaddle","RandomBox"} do
  local legacy=items.ById[id]
  assert(legacy.IsActive and not legacy.IsGachaAvailable and initial.BoxOdds.BOX_NORMAL.items[id]==nil)
  premiumOwned[id]=true
 end
 check("legacy paid effects remain equipable",migrate(nil,{"Magnet","AutoPaddle","Duck","Ice"},premiumOwned)=="Magnet,AutoPaddle,Duck,Ice")
 for index=1,42 do
  local modelId=string.format("R%02d",index)
  local row=assert(items.ById[modelId])
  assert(row.ModelId==modelId and row.IsActive and row.IsGachaAvailable and row.EffectType==row.Id)
  assert(row.EffectParams==row.EffectParameters and initial.BoxOdds.BOX_NORMAL.items[row.Id]>0)
  assert(row.Icon~="" and row.VFXId~="" and row.SFXId~="" and row.TargetType~="" and row.Category~="")
  assert(type(row.Range)=="number" and type(row.EffectPower)=="number" and type(row.Duration)=="number" and row.Cooldown>0)
 end
 check("all 42 catalog models and gameplay fields mapped",#items.Draw.ById.BOX_NORMAL.RewardPool==42)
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
