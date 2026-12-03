-- Temporary Studio-only fixture; never ship this script.
assert(game:GetService("RunService"):IsStudio(),"Studio only")
local Data=require(game.ServerScriptService.PaddleData)
assert(Data.store==nil,"Only session profiles may receive test coins")
local function setup(player)
 player:SetAttribute("AFK",true)
 local untilTime=os.clock()+20
 repeat task.wait(.1) until Data:ready(player) or os.clock()>untilTime
 assert(Data:ready(player),"Profile not ready")
 Data.profiles[player].data.Coins=5000
 Data:publish(player,Data.profiles[player].data)
 player:SetAttribute("ShopTestReady",true)
end
game.Players.PlayerAdded:Connect(setup)
for _,p in game.Players:GetPlayers() do task.spawn(setup,p) end
