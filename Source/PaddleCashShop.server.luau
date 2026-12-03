local Marketplace=game:GetService("MarketplaceService")
local Players=game:GetService("Players")
local shared=game.ReplicatedStorage.PaddlePanic
local Config=require(shared.CashShopConfig)
local Data=require(script.Parent.PaddleData)

shared:SetAttribute("CashShopPersistent",Data.store~=nil)
Marketplace.ProcessReceipt=function(receipt)
 local product=Config.ByProductId[receipt.ProductId]
 -- Disabled listings still fulfill paid receipts. Unknown products are never acknowledged.
 if not product then
  warn("Unknown cash product receipt",receipt.ProductId)
  return Enum.ProductPurchaseDecision.NotProcessedYet
 end
 local deadline=os.clock()+Config.ReceiptWaitSeconds
 repeat
  local player=Players:GetPlayerByUserId(receipt.PlayerId)
  if not player then return Enum.ProductPurchaseDecision.NotProcessedYet end
  local ok,granted,reason=pcall(Data.receipt,Data,player,receipt,product.Coins)
  if ok and granted then
   player:SetAttribute("CashShopNotice",product.Name.." added to your balance.")
   return Enum.ProductPurchaseDecision.PurchaseGranted
  end
  if not ok then warn("Cash receipt processing failed",receipt.PurchaseId,granted) end
  if reason=="SessionOnly" or reason=="InvalidReceipt" or reason=="ReceiptConflict" then break end
  if os.clock()<deadline then task.wait(Config.ReceiptRetrySeconds) end
 until os.clock()>=deadline
 return Enum.ProductPurchaseDecision.NotProcessedYet
end
local function refreshPass(player,item)
 local ok,owned=pcall(Marketplace.UserOwnsGamePassAsync,Marketplace,player.UserId,item.PassId)
 if ok and player.Parent then player:SetAttribute("CashOwned_"..item.Id,owned) end
end
local function checkPasses(player)
 for _,item in Config.Products do
  if item.PassId then refreshPass(player,item) end
 end
end
Players.PlayerAdded:Connect(checkPasses)
for _,player in Players:GetPlayers() do task.spawn(checkPasses,player) end
Marketplace.PromptGamePassPurchaseFinished:Connect(function(player,passId,purchased)
 if purchased then
  for _,item in Config.Products do
   if item.PassId==passId then refreshPass(player,item);break end
  end
 end
end)
