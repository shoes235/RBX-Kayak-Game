local Players=game:GetService("Players")
local shared=game.ReplicatedStorage.PaddlePanic
local Catalog=require(shared.ShopCatalog)
local Data=require(script.Parent.PaddleData)
local Cash=require(shared.CashShopConfig)
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local Config=require(script.Parent.ShopRotationConfig)
local Repository=require(script.Parent.ShopRotationRepository)
local DailyShop=require(script.Parent.DailyShopService)
local store
if Run:IsStudio() and Config.StudioSessionOnly then
 -- Studio preview cannot read or overwrite the production rotation.
 local values={}
 store={
  GetAsync=function(_,key) return values[key] end,
  UpdateAsync=function(_,key,transform) values[key]=transform(values[key]);return values[key] end,
 }
 shared:SetAttribute("DailyShopEnvironment","StudioPreview")
else
 store=game:GetService("DataStoreService"):GetDataStore(Run:IsStudio() and Config.StudioStoreName or Config.StoreName)
 shared:SetAttribute("DailyShopEnvironment",Run:IsStudio() and "StudioTestStore" or "Live")
end
local daily=DailyShop.new(Catalog,Config,Repository.new(store,Config),os.time,function(rotation)
 shared:SetAttribute("DailyShopRotation",Http:JSONEncode(rotation))
end)
Data.dailyShop=daily
task.spawn(function()
 while true do
  local ok=daily:refresh()
  shared:SetAttribute("DailyShopReady",ok)
  if not ok and daily.lastError then warn("Daily shop refresh failed: "..daily.lastError) end
  task.wait(Config.RefreshCheckSeconds)
 end
end)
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
 if action=="CashBuy" then
  local product=Cash.ById[id]
  if not product or not product.Enabled then return {Ok=false,Code="Unavailable"} end
  if product.PassId then
   local ok,owned=pcall(game.MarketplaceService.UserOwnsGamePassAsync,game.MarketplaceService,player.UserId,product.PassId)
   if not ok or owned then return {Ok=false,Code=owned==true and "Owned" or "Unavailable"} end
   return {Ok=true,PassId=product.PassId}
  end
  if not Data.store then return {Ok=false,Code="CashSessionOnly"} end
  if not Data:ready(player) then return {Ok=false,Code="NotReady"} end
  local entry=Data.profiles[player]
  if entry.saving or entry.shopPending then return {Ok=false,Code="Busy"} end
  player:SetAttribute("CashShopNotice",nil)
  return {Ok=true,Code="CashReady",ProductId=product.ProductId}
 end
 if action=="Random" and id=="Victory" then
  local ok,code=Data:shop(player,action,id,equipAfter);return {Ok=ok,Code=code}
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
