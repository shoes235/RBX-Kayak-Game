local Players=game:GetService("Players")
local shared=game.ReplicatedStorage.PaddlePanic
local Catalog=require(shared.ShopCatalog)
local Data=require(script.Parent.PaddleData)
local request=shared.ShopRequest
local last={}

request.OnServerInvoke=function(player,action,id,equipAfter)
 if type(action)~="string" or type(id)~="string" or #id>80 then return {Ok=false,Code="InvalidItem"} end
 local now=os.clock()
 if now-(last[player] or -math.huge)<Catalog.RequestInterval then return {Ok=false,Code="RateLimited"} end
 last[player]=now
 if player:GetAttribute("Transferring") then return {Ok=false,Code="NotReady"} end
 if action=="RaceDrawOdds" then return Data:raceDrawOdds(player) end
 if action=="RaceDraw" then return Data:raceDraw(player,id,equipAfter) end
 if action=="EquipRaceItem" or action=="UnequipRaceItem" then
  local ok,code=Data:shop(player,action,id)
  return {Ok=ok,Code=code}
 end
 local item=Catalog.ById[id]
 if not item then return {Ok=false,Code="InvalidItem"} end
 if action~="Unequip" and item.Asset~="" and not item.Default then
  local assets=shared:FindFirstChild("ShopAssets")
  local asset=assets and assets:FindFirstChild(item.Asset)
  if not asset or asset:GetAttribute("Approved")~=true then return {Ok=false,Code="AssetPending"} end
 end
 local ok,code=Data:shop(player,action,id,equipAfter)
 return {Ok=ok,Code=code}
end
Players.PlayerRemoving:Connect(function(player) last[player]=nil end)
