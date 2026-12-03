local shared=game.ReplicatedStorage.PaddlePanic
local emotes=require(shared.VictoryEmoteData)
local sequences=require(shared.VictorySequences)
local checks={}
local function check(name,condition) assert(condition,name);table.insert(checks,name) end
check("36 unique definitions",#emotes.Items==36)
local duo,defaults=0,0
for _,item in emotes.Items do
 check(item.Id.." duration",item.Duration>=2 and item.Duration<=7)
 check(item.Id.." sequence",sequences.has(item.SequenceId))
 check(item.Id.." unpublished IDs empty",item.AnimationId=="" and item.PartnerAnimationId=="" and item.SFXId=="" and item.IconId=="")
 check(item.Id.." blocked until review",not item.IsEnabled and item.AssetStatus=="PendingReview")
 if item.Mode=="Duo" then duo+=1 end;if item.IsDefault then defaults+=1 end
 for actor=1,(item.Mode=="Duo" and 2 or 1) do
  for step=0,20 do
   local p=sequences.sample(item.Id,item.Duration*step/20,actor)
   for _,v in {p.Root:GetComponents()} do assert(v==v and math.abs(v)<math.huge,item.Id.." invalid root") end
  end
 end
end
check("8 duo sequences",duo==8);check("one free default",defaults==1 and emotes.ById[emotes.DefaultId].Price==0)
-- Isolated fixture definitions, never enable production catalog entries for tests.
local fixture=Instance.new("Folder");fixture.Name="VictoryDataTestFixture";fixture.Parent=game.ServerStorage
for _,name in {"VictoryEmoteData","ShopCatalog","DataConfig"} do shared[name]:Clone().Parent=fixture end
local dataModule=game.ServerScriptService.PaddleData:Clone()
dataModule.Source=dataModule.Source:gsub("game.ReplicatedStorage.PaddlePanic%.","script.Parent.");dataModule.Parent=fixture
local definitions=require(fixture.VictoryEmoteData)
definitions.ById.VE_001.IsEnabled=true;definitions.ById.VE_001.AssetStatus="Approved"
local catalog=require(fixture.ShopCatalog)
local writes={};local fail=false
local store={UpdateAsync=function(_,key,callback) if fail then error("simulated write failure") end;local result=callback(writes[key]);if result then writes[key]=result end;return result end}
local settings={Attempts=1,RetryDelay=0,LeaseSeconds=180,ShutdownSeconds=2}
local salePolicy={canPurchase=function(_,id) return id=="VE_001","NotInDailyShop" end}
local data=require(dataModule).new(store,settings,salePolicy)
local attrs={};local player={UserId=1,Parent=true,SetAttribute=function(_,k,v)attrs[k]=v end}
check("profile load",data:load(player));check("default granted",data.profiles[player].data.Owned.VE_003==true)
data.profiles[player].data.Coins=1000
check("purchase equip",data:shop(player,"Buy","VE_001",true))
check("server catalog price",data.profiles[player].data.Coins==750)
local ok,code=data:shop(player,"Buy","VE_001",true);check("duplicate blocked",not ok and code=="Owned")
ok,code=data:shop(player,"Buy","VE_028",true);check("unreviewed blocked",not ok and code=="AssetPending")
check("random setting",data:shop(player,"Random","Victory",true))
check("release",data:release(player))
local reconnect=require(dataModule).new(store,settings,salePolicy)
check("profile reload",reconnect:load(player))
local p=reconnect.profiles[player].data
check("ownership equipment random round trip",p.Owned.VE_001 and p.Equipped.Victory=="VE_001" and p.VictoryRandom and p.Coins==750)
fail=true
ok,code=reconnect:shop(player,"Unequip","VE_001",false)
check("failed save stays pending",not ok and code=="SavePending" and reconnect.profiles[player].shopPending)
ok,code=reconnect:shop(player,"Equip","VE_001",false);check("pending transaction blocks mutation",not ok and code=="Busy")
fail=false;check("retry flush",reconnect:flush(player));check("equip after recovery",reconnect:shop(player,"Equip","VE_001",false))
check("release after recovery",reconnect:release(player))
fixture:Destroy()
return game.HttpService:JSONEncode({Passed=#checks,Checks=checks,Storage="in-memory fault injection; not a DataStore reconnect test"})
