local Data={}
local production=not game:GetService("RunService"):IsStudio() and game.GameId~=0
local store=production and game:GetService("DataStoreService"):GetDataStore("PaddleCoins_v1")
local pending={}
local saving={}
function Data.load(player)
 if not store then player:SetAttribute("Coins",player:GetAttribute("Coins") or 0); return end
 local ok,total=pcall(store.GetAsync,store,tostring(player.UserId))
 if not player.Parent then return end
 if not ok then warn("Paddle Coins load failed",player.UserId,total); return end
 player:SetAttribute("Coins",(tonumber(total) or 0)+(pending[player] or 0))
end
function Data.award(player,amount)
 if store then pending[player]=(pending[player] or 0)+amount end
 player:SetAttribute("Coins",(player:GetAttribute("Coins") or 0)+amount)
end
function Data.flush(player)
 if not store or not pending[player] or saving[player] then return end
 saving[player]=true
 local amount=pending[player]
 pending[player]=nil
 local ok,err=pcall(store.IncrementAsync,store,tostring(player.UserId),amount)
 if not ok then
  pending[player]=(pending[player] or 0)+amount
  warn("Paddle Coins save failed",player.UserId,err)
 end
 saving[player]=nil
end
function Data.flushAll()
 local players={}
 for player in pending do table.insert(players,player) end
 for _,player in players do Data.flush(player) end
end
return Data


