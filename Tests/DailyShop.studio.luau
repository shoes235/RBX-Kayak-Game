-- Edit-time isolated fixtures only. Never reads/writes production DataStores.
assert(game:GetService("RunService"):IsStudio(),"Studio tests only")
local old=game.ServerStorage:FindFirstChild("DailyShopVerification")
if old then old:Destroy() end
local fixture=Instance.new("Folder");fixture.Name="DailyShopVerification";fixture.Parent=game.ServerStorage
for _,name in {"ShopAssets","VictoryEmoteData","DataConfig","ShopCatalog"} do
 game.ReplicatedStorage.PaddlePanic[name]:Clone().Parent=fixture
end
for _,name in {"ShopRotationConfig","ShopRotationSelector","ShopRotationRepository","DailyShopService","PaddleData"} do
 local module=game.ServerScriptService[name]:Clone()
 if name=="PaddleData" then module.Source=module.Source:gsub("game.ReplicatedStorage.PaddlePanic%.","script.Parent.") end
 module.Parent=fixture
end
local Selector=require(fixture.ShopRotationSelector)
local Repository=require(fixture.ShopRotationRepository)
local Service=require(fixture.DailyShopService)
local Config=require(fixture.ShopRotationConfig)
local Catalog=require(fixture.ShopCatalog)
local Data=require(fixture.PaddleData)
local passed={}
local function check(name,condition) assert(condition,name);table.insert(passed,name) end
local function equal(a,b) return table.concat(a,",")==table.concat(b,",") end
local function copy(v)
 if type(v)~="table" then return v end
 local result={};for k,x in v do result[k]=copy(x) end;return result
end
local function settings()
 local c=copy(Config);c.RetryDelay=0;c.CategoryLimits={};c.CategoryGroups=nil;c.DefaultCategoryMax=100;c.StrictCategoryLimits=false
 return c
end
local function item(id,rarity,category)
 return {Id=id,Rarity=rarity or "Common",Category=category or "Kayak",Active=true,
  IsDailyShopEligible=true,ShopWeight=1,Default=false,Currency="Coins",PaymentType="Coins",Price=100}
end
local function fakeStore()
 local s={values={},calls=0,fail=0,lost=0}
 function s:GetAsync(key)
  self.calls+=1
  if self.fail>0 then self.fail-=1;error("Injected read failure") end
  return copy(self.values[key])
 end
 function s:UpdateAsync(key,fn)
  self.calls+=1
  if self.fail>0 then self.fail-=1;error("Injected write failure") end
  local value=fn(copy(self.values[key]))
  if self.compete then self.values[key]=copy(self.compete);self.compete=nil;value=fn(copy(self.values[key])) end
  if value~=nil then self.values[key]=copy(value) end
  if self.lost>0 then self.lost-=1;error("Injected lost write response") end
  return copy(value)
 end
 return s
end
local c=settings()
local midnight=1796223600 -- 2026-12-03 00:00 KST / 2026-12-02 15:00 UTC
local period=Selector.period(midnight,c)
check("KST midnight starts rotation",period.StartsAt==midnight and period.EndsAt==midnight+86400)
check("one second before midnight uses previous day",Selector.period(midnight-1,c).EndsAt==midnight)
check("restart within day keeps rotation ID",Selector.period(midnight+86399,c).RotationID==period.RotationID)
local later=copy(c);later.ResetHour=6
check("configured reset hour",Selector.period(midnight+6*3600,later).StartsAt==midnight+6*3600)
local pool={}
for i=1,24 do table.insert(pool,item(string.format("item%02d",i),c.RarityOrder[(i-1)%5+1],i%2==0 and "Paddle" or "Kayak")) end
local first=Selector.select(pool,c,42,{})
local ids={};for _,id in first do ids[id]=true end
check("eight unique items",#first==8 and #first==(function()local n=0;for _ in ids do n+=1 end;return n end)())
local reverse={};for i=#pool,1,-1 do table.insert(reverse,pool[i]) end
check("same seed independent of DT order",equal(first,Selector.select(reverse,c,42,{})))
local second=Selector.select(pool,c,43,first)
local repeatCount=0;for _,id in second do if ids[id] then repeatCount+=1 end end
check("no repeats when enough fresh items",#second==8 and repeatCount==0)
check("empty catalog safe",#Selector.select({},c,1,{})==0)
check("short catalog fills without duplicates",#Selector.select({pool[1],pool[2]},c,1,{pool[1].Id,pool[2].Id})==2)
local excluded=copy(pool[1]);excluded.Active=false
check("inactive excluded",#Selector.select({excluded},c,1,{})==0)
excluded.Active=true;excluded.IsDailyShopEligible=false
check("event or reward opt-out excluded",#Selector.select({excluded},c,1,{})==0)
excluded.IsDailyShopEligible=true;excluded.Default=true
check("default rewards excluded",#Selector.select({excluded},c,1,{})==0)
local restricted=copy(c);restricted.DefaultCategoryMax=1
check("category caps relax when pool is short",#Selector.select(pool,restricted,4,{})==8)
restricted.CategoryLimits={Kayak={Min=2,Max=4},Paddle={Min=2,Max=4}}
local limited=Selector.select(pool,restricted,3,{})
local byId={};for _,v in pool do byId[v.Id]=v end
local counts={Kayak=0,Paddle=0};for _,id in limited do counts[byId[id].Category]+=1 end
check("category minimum and maximum honored",counts.Kayak==4 and counts.Paddle==4)
local priorKayaks={};for _,v in pool do if v.Category=="Kayak" then table.insert(priorKayaks,v.Id) end end
local withPrior=Selector.select(pool,restricted,3,priorKayaks)
local kayakCount=0;for _,id in withPrior do if byId[id].Category=="Kayak" then kayakCount+=1 end end
check("category minimum can reuse previous stock when required",kayakCount>=2)
local rareOnly=copy(c);rareOnly.RarityWeights={Rare=1};rareOnly.RarityOrder={"Rare"}
local rare=Selector.select(pool,rareOnly,9,{})
check("specific rarity simulation",#rare>0 and (function()for _,id in rare do if byId[id].Rarity~="Rare" then return false end end;return true end)())
-- 100 Common entries must not outweigh one Legendary when rarity weights are equal.
local unbiased=copy(c);unbiased.ItemCount=1;unbiased.RarityWeights={Common=1,Legendary=1}
local unequal={item("legend","Legendary")};for i=1,100 do table.insert(unequal,item("common"..i)) end
local legendary=0
for seed=1,2000 do
 if Selector.select(unequal,unbiased,seed,{})[1]=="legend" then legendary+=1 end
 if seed%200==0 then task.wait() end
end
check("rarity probability independent of item count",legendary>850 and legendary<1150)
local weighted=copy(unbiased);weighted.RarityWeights={Common=1}
local a,b=item("a"),item("b");a.ShopWeight=9
local selectedA=0
for seed=1,1000 do if Selector.select({a,b},weighted,seed,{})[1]=="a" then selectedA+=1 end end
check("individual item weight honored within rarity",selectedA>830 and selectedA<970)
local store=fakeStore()
local repo=Repository.new(store,c,function()end)
local previous=Selector.period(midnight-1,c)
store.lost=1
local resolved=repo:resolve(period,previous,function()return first end)
check("lost update response retains confirmed list",equal(resolved.ItemIds,first))
local restarted=Repository.new(store,c,function()end)
check("restart or changed catalog does not reroll",equal(restarted:resolve(period,previous,function()error("must not reroll")end).ItemIds,first))
local contested=fakeStore()
contested.compete={Version=1,RotationID=period.RotationID,StartsAt=period.StartsAt,EndsAt=period.EndsAt,ItemIds=second}
check("concurrent servers adopt first committed list",equal(Repository.new(contested,c,function()end):resolve(period,previous,function()return first end).ItemIds,second))
local failed=fakeStore();failed.fail=100
check("repository outage never returns unconfirmed list",not pcall(function()Repository.new(failed,c,function()end):resolve(period,previous,function()return first end)end))
local clock=midnight
local service=Service.new({Items=pool,ById=byId},c,repo,function()return clock end)
check("service loads confirmed rotation",service:refresh())
local calls=store.calls
check("cached refresh avoids DataStore requests",service:refresh() and calls==store.calls)
check("current item allowed",service:canPurchase(first[1]))
local outside;for _,v in pool do if not ids[v.Id] then outside=v.Id;break end end
local allowed,reason=service:canPurchase(outside)
check("out-of-rotation buy blocked",not allowed and reason=="NotInDailyShop")
check("unknown ID blocked",not service:canPurchase("fake"))
byId[first[1]].Active=false
check("disabled item blocked without reroll",not service:canPurchase(first[1]) and equal(service.rotation.ItemIds,first))
byId[first[1]].Active=true
clock=midnight+86399
check("buy just before expiry allowed",service:canPurchase(first[1]))
clock+=1
allowed,reason=service:canPurchase(first[1])
check("buy exactly at expiry blocked",not allowed and reason=="RotationExpired")
check("next day refresh succeeds",service:refresh() and service.rotation.StartsAt==clock)
local tomorrow=copy(service.rotation.ItemIds)
local secondServer=Service.new({Items=pool,ById=byId},c,Repository.new(store,c,function()end),function()return clock end)
check("second server gets same next-day rotation",secondServer:refresh() and equal(tomorrow,secondServer.rotation.ItemIds))
local unavailable=Service.new({Items=pool,ById=byId},c,Repository.new(failed,c,function()end),function()return clock end)
check("service outage fails closed",not unavailable:refresh() and not unavailable:canPurchase(first[1]))
calls=failed.calls;unavailable:refresh()
check("outage retries are throttled",failed.calls==calls)
failed.fail=0;clock+=c.FailureRetrySeconds
check("service recovers after outage",unavailable:refresh())
-- Existing coin/ownership transaction under the real DailyShopService policy.
local saleIds={"kayak_racing","paddle_wood","paddle_glow","kayak_pirate"}
local sale={RotationID="fixture",StartsAt=midnight,EndsAt=midnight+86400,ItemIds=saleIds}
clock=midnight
local policy=Service.new(Catalog,c,repo,function()return clock end);policy.rotation=sale
local profiles=fakeStore();profiles.values["9011"]=10000
local player={UserId=9011,Parent=true,attrs={}}
function player:SetAttribute(k,v)self.attrs[k]=v end
function player:GetAttribute(k)return self.attrs[k] end
local options={Attempts=3,RetryDelay=0,LeaseSeconds=180,ShutdownSeconds=2}
local data=Data.new(profiles,options,policy)
check("legacy profile loads without migration loss",data:load(player) and player:GetAttribute("Coins")==10000)
check("non-sale purchase cannot debit coins",not data:shop(player,"Buy","kayak_log",true) and player:GetAttribute("Coins")==10000)
profiles.lost=1
check("purchase persists debit and ownership together",data:shop(player,"Buy","kayak_racing",true) and profiles.values["9011"].Coins==9500 and profiles.values["9011"].Owned.kayak_racing)
check("duplicate purchase cannot double debit",not data:shop(player,"Buy","kayak_racing",true) and player:GetAttribute("Coins")==9500)
check("purchase does not replace daily item",equal(policy.rotation.ItemIds,saleIds))
profiles.fail=options.Attempts
local ok,code=data:shop(player,"Buy","paddle_wood",true)
check("uncertain profile save remains pending",not ok and code=="SavePending" and player:GetAttribute("ShopSavePending"))
check("pending purchase blocks further mutation",not data:shop(player,"Buy","paddle_glow",true))
check("retry persists both debit and item",data:flush(player) and profiles.values["9011"].Coins==9250 and profiles.values["9011"].Owned.paddle_wood)
check("profile release",data:release(player))
local joined=Data.new(profiles,options,policy)
check("rejoin keeps purchase receipt and equipment",joined:load(player) and joined.profiles[player].data.Purchases.paddle_wood.Price==250 and joined.profiles[player].data.Equipped.Paddle=="paddle_wood")
joined.profiles[player].data.Coins=0
check("insufficient funds blocked",not joined:shop(player,"Buy","kayak_pirate",false))
clock=midnight+86400
check("expired rotation cannot charge",not joined:shop(player,"Buy","paddle_glow",false))
check("owned equipment still works after rotation",joined:shop(player,"Equip","kayak_racing",false))
local noPolicy=Data.new(nil,options);noPolicy:load(player);noPolicy.profiles[player].data.Coins=99999
check("missing rotation policy fails closed",not noPolicy:shop(player,"Buy","kayak_pirate",false))
return {Passed=#passed,Checks=passed,LegendaryEqualWeightSamples=legendary,SampleCount=2000,Storage="isolated in-memory failure simulation"}
