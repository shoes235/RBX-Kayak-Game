local Selector={}

function Selector.period(now,config)
 local offset=config.UtcOffsetSeconds-config.ResetHour*3600
 local index=math.floor((now+offset)/config.PeriodSeconds)
 local start=index*config.PeriodSeconds-offset
 return {RotationID=tostring(start),StartsAt=start,EndsAt=start+config.PeriodSeconds,Index=index}
end

function Selector.eligible(item)
 return item.Active==true and item.IsDailyShopEligible==true and not item.Default
  and item.Currency=="Coins" and item.PaymentType=="Coins"
  and type(item.Price)=="number" and item.Price>=0 and item.Price<math.huge and item.Price%1==0
  and type(item.ShopWeight)=="number" and item.ShopWeight>0 and item.ShopWeight<math.huge
end

local function weighted(values,weight,rng)
 local total=0
 for _,value in values do total+=weight(value) end
 if total<=0 then return nil end
 local roll=rng:NextNumber()*total
 for _,value in values do
  roll-=weight(value)
  if roll<0 then return value end
 end
 return values[#values]
end

function Selector.select(items,config,seed,previousIds)
 local candidates,previous,seen={},{},{}
 for _,id in previousIds or {} do previous[id]=true end
 for _,item in items do
  if Selector.eligible(item) and (config.RarityWeights[item.Rarity] or 0)>0 then
   assert(not seen[item.Id],"Duplicate catalog ID: "..item.Id)
   seen[item.Id]=true;table.insert(candidates,item)
  end
 end
 table.sort(candidates,function(a,b) return a.Id<b.Id end)
 local rng=Random.new(seed)
 local picked,counts,result={},{},{}
 local function draw(category,allowPrevious,relaxMax)
  local groups={}
  for _,item in candidates do
   local limit=config.CategoryLimits[item.Category]
   local maximum=limit and limit.Max or config.DefaultCategoryMax
   local groupAvailable=true
   for _,group in config.CategoryGroups or {} do
    if group.Categories[item.Category] then
     local total=0
     for category in group.Categories do total+=counts[category] or 0 end
     if total>=group.Max then groupAvailable=false;break end
    end
   end
   if not picked[item.Id] and (not category or category==item.Category)
    and groupAvailable and (allowPrevious or not previous[item.Id])
    and (relaxMax and not config.StrictCategoryLimits or (counts[item.Category] or 0)<maximum) then
    groups[item.Rarity]=groups[item.Rarity] or {}
    table.insert(groups[item.Rarity],item)
   end
  end
  local rarities={}
  for _,rarity in config.RarityOrder do if groups[rarity] then table.insert(rarities,rarity) end end
  -- Roll rarity first: catalog size must not multiply a rarity's configured weight.
  local rarity=weighted(rarities,function(v) return config.RarityWeights[v] end,rng)
  if not rarity then return false end
  local item=weighted(groups[rarity],function(v) return v.ShopWeight end,rng)
  picked[item.Id]=true;counts[item.Category]=(counts[item.Category] or 0)+1
  table.insert(result,item.Id)
  return true
 end
 local categories={}
 for category in config.CategoryLimits do table.insert(categories,category) end
 table.sort(categories)
 local allowPrevious=not config.AvoidPrevious
 -- Prefer fresh stock; limits yield before yesterday's stock is reused.
 for _,category in categories do
  for _=1,config.CategoryLimits[category].Min or 0 do
   if #result>=config.ItemCount then break end
   if not draw(category,allowPrevious,false) and not draw(category,true,false) then break end
  end
 end
 for _,pass in {{allowPrevious,false},{allowPrevious,true},{true,false},{true,true}} do
  while #result<config.ItemCount and draw(nil,pass[1],pass[2]) do end
 end
 return result
end
return Selector
