-- Installed only in a disposable 2-client Studio test place.
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local bridge=shared:WaitForChild("Race42MultiProbe")
local player=game.Players.LocalPlayer
local interval=require(shared.ShopCatalog).RequestInterval+.08
local function shop(action,id,payload)
 local result=shared.ShopRequest:InvokeServer(action,id,payload)
 task.wait(interval)
 return result
end
bridge.OnClientInvoke=function(command,id)
 if command=="acquire" then
  local quote=shop("RaceDrawOdds","")
  assert(quote.Ok,quote.Code)
  local remaining=quote.BoxOdds.BOX_NORMAL.remaining
  local grants=0
  while remaining>0 do
   local count=remaining>=10 and 10 or 1
   local result=shop("RaceDraw",game.HttpService:GenerateGUID(false),{Count=count,BoxId="BOX_NORMAL",Revision=quote.Revision})
   assert(result.Ok,result.Code)
   grants+=#result.Items
   quote=result;remaining=result.BoxOdds.BOX_NORMAL.remaining
  end
  local equip=shop("EquipRaceItem",id)
  assert(equip.Ok,equip.Code)
  return {grants=grants,balance=quote.Balance,userId=player.UserId}
 elseif command=="item" then
  shared.Action:FireServer("Item")
  return player.UserId
 end
end
shared.Race42MultiReady:FireServer()
