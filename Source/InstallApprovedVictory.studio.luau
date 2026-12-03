-- Run once in Studio Edit after the approved review asset is available.
local assets = game.ReplicatedStorage.PaddlePanic.ShopAssets
local approvedId = "rbxassetid://85832294109910"
local animation = assets:FindFirstChild("VictoryCheer")
if animation then
 assert(animation:IsA("Animation") and animation.AnimationId == approvedId, "Existing victory asset differs; review before replacing")
else
 local review = workspace.WearableReview.VictoryCheerV2Review
 assert(review:IsA("Animation") and review.AnimationId == approvedId)
 animation = review:Clone()
 animation.Name = "VictoryCheer"
 animation.Parent = assets
end
animation:SetAttribute("Approved", true)
animation:SetAttribute("ShopItemId", "victory_cheer")
return animation
