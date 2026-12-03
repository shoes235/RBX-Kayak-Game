-- Memory stores only: this verifies serialization and reload, not Roblox DataStore persistence.
return function()
 assert(game:GetService("RunService"):IsStudio(),"Studio verification only")
 local shared=game.ReplicatedStorage.PaddlePanic
 local server=game.ServerScriptService
 local dataConfig=table.clone(require(shared.DataConfig))
 assert(dataConfig.StudioSessionOnly,"Keep the default Data module isolated from production storage")
 dataConfig.RetryDelay=0
 local Data=require(server.PaddleData)
 local Catalog=require(shared.ShopCatalog)
 local Skins=require(shared.MemeKayakCatalog)
 local Selector=require(server.ShopRotationSelector)
 local Repository=require(server.ShopRotationRepository)
 local DailyShop=require(server.DailyShopService)
 local rotationConfig=require(server.ShopRotationConfig)
 local report={Storage="MemoryFakeStore",Checks={},SelectionSeeds={},Purchased={},Reloaded={}}
 local function check(name,condition)
  assert(condition,name)
  table.insert(report.Checks,name)
 end
 local function copy(value)
  if type(value)~="table" then return value end
  local result={}
  for key,item in value do result[key]=copy(item) end
  return result
 end
 local function memoryStore()
  local store={values={},writes=0}
  function store:GetAsync(key) return copy(self.values[key]) end
  function store:UpdateAsync(key,transform)
   local value=transform(copy(self.values[key]))
   if value==nil then return nil end
   self.values[key]=copy(value)
   self.writes+=1
   return copy(value)
  end
  return store
 end
 local function player(id)
  local p={UserId=id,Parent=true,attributes={}}
  function p:SetAttribute(key,value) self.attributes[key]=value end
  function p:GetAttribute(key) return self.attributes[key] end
  return p
 end

 local expected={
  KAYAK_BANANA="Rare",KAYAK_BATHTUB="Rare",KAYAK_HOTDOG="Epic",KAYAK_TOILET="Epic",
  KAYAK_CARDBOARD="Common",KAYAK_CROCODILE="Rare",KAYAK_WATERMELON="Rare",KAYAK_COFFIN="Epic",
  KAYAK_SUSHI="Epic",KAYAK_SLIPPER="Rare",KAYAK_SHOPPING_CART="Epic",KAYAK_BREAD="Common",
  KAYAK_BANANA_GOLD="Legendary",KAYAK_UFO="Legendary",
 }
 local prices={Common=300,Rare=800,Epic=1200,Legendary=2500}
 check("exactly fourteen new skins",#Skins.Items==14)
 local seen={}
 for _,item in Catalog.Items do
  check("unique catalog ID "..item.Id,not seen[item.Id])
  seen[item.Id]=true
 end
 for _,skin in Skins.Items do
  local id=skin.Id
  local item=Catalog.ById[id]
  check("expected rarity and price "..id,expected[id]==skin.Rarity and skin.Price==prices[skin.Rarity])
  check("catalog registration "..id,item and item.Category=="Kayak" and item.Asset==skin.ModelReference
   and item.Name==skin.DisplayName and item.Price==skin.Price and item.Rarity==skin.Rarity)
  check("descriptive fields "..id,type(skin.DisplayName)=="string" and #skin.DisplayName>0
   and type(skin.Description)=="string" and #skin.Description>0 and type(skin.IconAsset)=="string"
   and type(skin.CosmeticEffect)=="string" and #skin.CosmeticEffect>0)
  check("solo and duo seat configuration "..id,#skin.SoloSeatConfig==1 and #skin.DuoSeatConfig==2
   and typeof(skin.SoloSeatConfig[1])=="CFrame" and typeof(skin.DuoSeatConfig[1])=="CFrame"
   and typeof(skin.DuoSeatConfig[2])=="CFrame")
  local asset=shared.ShopAssets:FindFirstChild(skin.ModelReference)
  check("approved model available for 3D preview "..id,asset and asset:IsA("Model")
   and asset:GetAttribute("Approved")==true and asset:FindFirstChildWhichIsA("BasePart",true)~=nil)
  check("rotation eligibility "..id,skin.ShopRotationEligible==true and Selector.eligible(item))
 end
 local duck=Catalog.ById.kayak_duck
 check("existing duck preserved",duck and duck.Asset=="DuckKayak" and duck.Rarity=="Epic" and duck.Price==1200
  and Catalog.ById.KAYAK_DUCK==nil and Skins.ById.KAYAK_DUCK==nil)
 check("one daily kayak policy retained",rotationConfig.CategoryLimits.Kayak.Min==1
  and rotationConfig.CategoryLimits.Kayak.Max==1 and rotationConfig.StrictCategoryLimits==true)

 -- Use the complete live catalog and unchanged rarity/category rules; retain actual selected days.
 local selections,found={},0
 for seed=1,4096 do
  local selected=Selector.select(Catalog.Items,rotationConfig,seed,{})
  local kayaks=0
  for _,id in selected do
   if Catalog.ById[id].Category=="Kayak" then kayaks+=1 end
   if expected[id] and not selections[id] then
    selections[id]=table.clone(selected)
    report.SelectionSeeds[id]=seed
    found+=1
   end
  end
  assert(kayaks==1,"Daily kayak limit violated at seed "..seed)
  assert(#selected<=rotationConfig.ItemCount,"Daily capacity exceeded")
  report.SelectionSamples=seed
  if found==14 and seed>=128 then break end
  if seed%64==0 then task.wait() end
 end
 check("all fourteen skins appear in actual selector output",found==14)
 check("daily kayak limit holds across sampled rotations",report.SelectionSamples>=128)

 local clock=1796223600 -- 2026-12-03 00:00 KST, controlled test time.
 local rotationStore=memoryStore()
 local daily=DailyShop.new(Catalog,rotationConfig,Repository.new(rotationStore,rotationConfig),function()return clock end)
 local profileStore=memoryStore()
 local initialCoins=100000
 profileStore.values["99001401"]=initialCoins
 profileStore.values["99001402"]=initialCoins
 local owner,other=player(99001401),player(99001402)
 local data=Data.new(profileStore,dataConfig,daily)
 check("fake profiles loaded",data:load(owner) and data:load(other))
 check("tests use memory storage only",data.store==profileStore and daily.repository.store==rotationStore)
 local spent=0
 for index,skin in Skins.Items do
  local id=skin.Id
  clock+=rotationConfig.PeriodSeconds
  local period=Selector.period(clock,rotationConfig)
  rotationStore.values["Rotation:"..period.RotationID]={Version=rotationConfig.DataVersion,
   RotationID=period.RotationID,StartsAt=period.StartsAt,EndsAt=period.EndsAt,ItemIds=selections[id]}
  check("real repository and service accept selected rotation "..id,daily:refresh() and daily:canPurchase(id))
  local offSale=Skins.Items[index==1 and 2 or 1].Id
  local ok,code=data:shop(owner,"Buy",offSale,true)
  check("off-sale purchase denied without debit "..id,not ok and code=="NotInDailyShop"
   and owner:GetAttribute("Coins")==initialCoins-spent and not data.profiles[owner].shopPending)
  ok,code=data:shop(other,"Equip",id)
  check("unowned equip denied "..id,not ok and code=="NotOwned")
  ok,code=data:shop(owner,"Buy",id,true)
  spent+=skin.Price
  local saved=profileStore.values[tostring(owner.UserId)]
  check("purchase debit and ownership saved together "..id,ok and code=="Saved"
   and saved.Coins==initialCoins-spent and saved.Owned[id]==true
   and saved.Equipped.Kayak==id and saved.Purchases[id].Price==skin.Price)
  ok,code=data:shop(owner,"Buy",id,true)
  check("duplicate purchase never charges "..id,not ok and code=="Owned"
   and owner:GetAttribute("Coins")==initialCoins-spent
   and profileStore.values[tostring(owner.UserId)].Coins==initialCoins-spent)
  check("unequip persists "..id,data:shop(owner,"Unequip",id)
   and owner:GetAttribute("EquippedKayak")==nil
   and profileStore.values[tostring(owner.UserId)].Equipped.Kayak==nil)
  check("owned re-equip persists "..id,data:shop(owner,"Equip",id)
   and owner:GetAttribute("EquippedKayak")==id
   and profileStore.values[tostring(owner.UserId)].Equipped.Kayak==id)
  table.insert(report.Purchased,id)
 end
 local lastId=Skins.Items[#Skins.Items].Id
 check("owner profile released",data:release(owner) and not data.profiles[owner]
  and profileStore.values[tostring(owner.UserId)].Lock==nil)
 check("unowned profile released",data:release(other))
 local rejoined=player(owner.UserId)
 local reloaded=Data.new(profileStore,dataConfig,daily)
 check("new session reload succeeds",reloaded:load(rejoined))
 local restored=reloaded.profiles[rejoined].data
 for _,skin in Skins.Items do
  check("reload restores ownership and receipt "..skin.Id,restored.Owned[skin.Id]==true
   and restored.Purchases[skin.Id].Price==skin.Price and restored.Purchases[skin.Id].Currency=="Coins")
  table.insert(report.Reloaded,skin.Id)
 end
 check("reload restores exact coins and last equipment",rejoined:GetAttribute("Coins")==initialCoins-spent
  and rejoined:GetAttribute("EquippedKayak")==lastId)
 check("reloaded profile released",reloaded:release(rejoined))
 report.CoinsSpent=spent
 report.ProfileWrites=profileStore.writes
 report.Passed=#report.Checks
 report.Ok=true
 return report
end
