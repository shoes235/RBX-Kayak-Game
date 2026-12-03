local config = require(game.ReplicatedStorage.PaddlePanic.ItemConfig)
local Draw = {}

function Draw.odds(owned,box)
 local result = {remaining=0, rarities={}, items={}}
 local groupTotals = {}
 local total = 0
 for _,id in box.RewardPool do
  local item=config.ById[id]
  local rarity=item.Rarity
  if not item.IsActive or not item.IsGachaAvailable or owned[id] or box.RarityWeights[rarity]==0 then continue end
  if not groupTotals[rarity] then total+=box.RarityWeights[rarity] end
  groupTotals[rarity]=(groupTotals[rarity] or 0)+item.GachaWeight
  result.remaining+=1
  result.items[id]=item.GachaWeight
 end
 for rarity in groupTotals do result.rarities[rarity]=box.RarityWeights[rarity]/total end
 for id,weight in result.items do
  local rarity=config.ById[id].Rarity
  result.items[id]=result.rarities[rarity]*weight/groupTotals[rarity]
 end
 return result
end

function Draw.roll(owned,box,count,random)
 local working=table.clone(owned)
 local result={}
 for index=1,count do
  local odds=Draw.odds(working,box)
  if odds.remaining<count-index+1 then return nil end
  local ticket=random:NextNumber()
  local selectedRarity
  for _,rarity in config.Draw.Rarities do
   local probability=odds.rarities[rarity]
   if not probability then continue end
   selectedRarity=rarity
   ticket-=probability
   if ticket<0 then break end
  end
  ticket=random:NextNumber()*odds.rarities[selectedRarity]
  local selected
  for _,id in box.RewardPool do
   if config.ById[id].Rarity~=selectedRarity or not odds.items[id] then continue end
   selected=id
   ticket-=odds.items[id]
   if ticket<0 then break end
  end
  working[selected]=true
  result[index]=selected
 end
 return result
end

return Draw
