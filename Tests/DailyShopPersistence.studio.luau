-- Studio only; a unique key in the test store cannot overwrite the live rotation.
assert(game:GetService("RunService"):IsStudio(),"Studio only")
local config=require(game.ServerScriptService.ShopRotationConfig)
local Repository=require(game.ServerScriptService.ShopRotationRepository)
local store=game:GetService("DataStoreService"):GetDataStore(config.StudioStoreName)
local key="V"..game:GetService("HttpService"):GenerateGUID(false):gsub("-",""):sub(1,20)
local period={RotationID=key,StartsAt=1796223600,EndsAt=1796310000}
local previous={RotationID=key.."P",StartsAt=1796137200,EndsAt=1796223600}
local first=Repository.new(store,config):resolve(period,previous,function()return {"kayak_racing","paddle_wood"}end)
local second=Repository.new(store,config):resolve(period,previous,function()error("Unexpected reroll")end)
assert(table.concat(first.ItemIds,",")==table.concat(second.ItemIds,","))
return {Passed=true,Store=config.StudioStoreName,Key="Rotation:"..key,Record=second}
