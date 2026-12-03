local config = require(game.ReplicatedStorage.PaddlePanic.ItemConfig)
local Draw = {}

function Draw.odds(owned)
 local result = {remaining=0, rarities={}, items={}}
 local groupTotals = {}
 local total = 0
 for _,item in config.Items do
  if owned[item.Id] or item.IsStarterItem or not item.IsGachaAvailable then continue end
  local weight = item.GachaWeight
  local rarity = item.Rarity
  if weight<=0 or (config.Draw.RarityWeights[rarity] or 0)<=0 then continue end
  if not groupTotals[rarity] then total += config.Draw.RarityWeights[rarity] end
  groupTotals[rarity] = (groupTotals[rarity] or 0) + weight
  result.items[item.Id] = weight
  result.remaining += 1
 end
 for rarity in groupTotals do
  result.rarities[rarity] = config.Draw.RarityWeights[rarity]/total
 end
 for id,weight in result.items do
  local rarity = config.ById[id].Rarity
  result.items[id] = result.rarities[rarity]*weight/groupTotals[rarity]
 end
 return result
end

function Draw.roll(owned,count,random)
 if not config.Draw.Prices[count] then return nil end
 local working = table.clone(owned)
 local result = {}
 for index=1,count do
  local odds = Draw.odds(working)
  if odds.remaining<count-index+1 then return nil end
  local ticket = random:NextNumber()
  local selected
  for _,item in config.Items do
   local probability = odds.items[item.Id]
   if not probability then continue end
   selected = item.Id
   ticket -= probability
   if ticket<0 then break end
  end
  working[selected] = true
  result[index] = selected
 end
 return result
end

return Draw
