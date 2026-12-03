-- Run after explicit approval of the displayed top-three stage.
local shared=game.ReplicatedStorage.PaddlePanic
local review=workspace.VictorySystemReview.TopThreeStage
assert(review:GetAttribute("Approved")==true,"Podium visual approval required")
local assets=shared:FindFirstChild("VictoryAssets")
if not assets then assets=Instance.new("Folder");assets.Name="VictoryAssets";assets.Parent=shared end
assert(not assets:FindFirstChild("Stage"),"Preserve existing stage; review replacement separately")
local stage=review:Clone();stage.Name="Stage";stage:PivotTo(CFrame.identity);stage.Parent=assets
assets:SetAttribute("Approved",true)
return stage:GetFullName()
