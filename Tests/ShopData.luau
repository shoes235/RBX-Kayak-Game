return function()
 local Data=require(game.ServerScriptService.PaddleData)
 local cfg=table.clone(require(game.ReplicatedStorage.PaddlePanic.DataConfig));cfg.RetryDelay=0
 local report={}
 local function check(name,ok) assert(ok,name);table.insert(report,name) end
 local function clone(v) if type(v)~="table" then return v end local c={} for k,x in v do c[k]=clone(x) end return c end
 local store={values={["9001"]=10000},fail=0,lost=0}
 function store:UpdateAsync(key,fn)
  if self.fail>0 then self.fail-=1;error("Injected outage") end
  local result=fn(clone(self.values[key]));if result==nil then return nil end
  self.values[key]=clone(result)
  if self.lost>0 then self.lost-=1;error("Injected lost response") end
  return clone(result)
 end
 local p={UserId=9001,Parent=true,attributes={}}
 function p:SetAttribute(k,v) self.attributes[k]=v end
 function p:GetAttribute(k) return self.attributes[k] end
 local rotation={canPurchase=function()return true end}
 local data=Data.new(store,cfg,rotation)
 check("legacy coins migrate",data:load(p) and p:GetAttribute("Coins")==10000)
 check("defaults granted",data.profiles[p].data.Owned.kayak_classic and data.profiles[p].data.Equipped.Paddle=="paddle_default")
 check("invalid ID rejected",not data:shop(p,"Buy","fake",true))
 check("unowned equip rejected",not data:shop(p,"Equip","kayak_pirate"))
 store.lost=1
 check("purchase and equip survive ambiguous write",data:shop(p,"Buy","kayak_racing",true) and store.values["9001"].Coins==9500)
 check("duplicate never charges",not data:shop(p,"Buy","kayak_racing",true) and p:GetAttribute("Coins")==9500)
 check("unequip succeeds",data:shop(p,"Unequip","kayak_racing") and not data.profiles[p].data.Equipped.Kayak)
 check("owned equip succeeds",data:shop(p,"Equip","kayak_racing"))
 store.fail=cfg.Attempts
 local ok,code=data:shop(p,"Buy","paddle_wood",true)
 check("failed save stays pending",not ok and code=="SavePending" and p:GetAttribute("ShopSavePending"))
 check("pending transaction blocks another purchase",not data:shop(p,"Buy","paddle_glow",true))
 check("retry persists debit and inventory together",data:flush(p) and store.values["9001"].Coins==9250 and store.values["9001"].Owned.paddle_wood)
 check("release succeeds",data:release(p))
 local rejoin=Data.new(store,cfg,rotation)
 check("rejoin restores purchases and loadout",rejoin:load(p) and rejoin.profiles[p].data.Equipped.Kayak=="kayak_racing" and rejoin.profiles[p].data.Equipped.Paddle=="paddle_wood" and rejoin.profiles[p].data.Purchases.paddle_wood.Price==250)
 rejoin.profiles[p].data.Coins=0
 check("insufficient funds rejected",not rejoin:shop(p,"Buy","kayak_pirate"))
 local cat=require(game.ReplicatedStorage.PaddlePanic.ShopCatalog)
 local item=cat.ById.kayak_pirate;item.Active=false
 check("inactive purchase rejected",not rejoin:shop(p,"Buy",item.Id));item.Active=true
 local currency=item.Currency;item.Currency="Robux"
 check("Robux never uses coin path",not rejoin:shop(p,"Buy",item.Id));item.Currency=currency
 rejoin:release(p)
 return report
end
