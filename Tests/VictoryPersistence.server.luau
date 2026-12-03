-- Launch only in Studio, with a dedicated fixture and non-production DataStore key.
assert(game:GetService("RunService"):IsStudio())
local Players=game:GetService("Players")
local shared=game.ReplicatedStorage.PaddlePanic
local stage=script:GetAttribute("Stage")
local key=script:GetAttribute("TestKey")
assert(type(key)=="string" and key:sub(1,8)=="victory:","Dedicated test key required")
local ok,result=xpcall(function()
 local fixture=game.ServerStorage.VictoryPersistenceFixture
 local defs=require(fixture.VictoryEmoteData)
 defs.ById.VE_001.IsEnabled=true;defs.ById.VE_001.AssetStatus="Approved"
 local store=game:GetService("DataStoreService"):GetDataStore("VictoryEmoteVerification_v1")
 local adapter={UpdateAsync=function(_,_,callback) return store:UpdateAsync(key,callback) end}
 local salePolicy={canPurchase=function(_,id) return id=="VE_001","NotInDailyShop" end}
 local data=require(fixture.PaddleData).new(adapter,{Attempts=2,RetryDelay=.5,LeaseSeconds=60,ShutdownSeconds=5},salePolicy)
 local player=Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
 assert(data:load(player),"Load failed")
 if stage==1 then
  data.profiles[player].data.Coins=1000
  assert(data:shop(player,"Buy","VE_001",true))
  local duplicate,code=data:shop(player,"Buy","VE_001",true)
  assert(not duplicate and code=="Owned","Duplicate purchase")
  assert(data:shop(player,"Random","Victory",true))
 else
  local p=data.profiles[player].data
  assert(p.Coins==750 and p.Owned.VE_001 and p.Equipped.Victory=="VE_001" and p.VictoryRandom,"Reconnect state mismatch")
 end
 assert(data:release(player),"Release failed")
 return {Stage=stage,UserId=player.UserId,Key=key,Passed=true,Coins=750,Owned="VE_001",Equipped="VE_001",Random=true}
end,debug.traceback)
shared:SetAttribute("VictoryPersistenceResult",game.HttpService:JSONEncode(ok and result or {Passed=false,Error=tostring(result)}))
