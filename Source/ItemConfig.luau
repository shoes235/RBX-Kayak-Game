local legacy = {
 BoxRespawnTime = 8,
 Items = {
  {Id="Whirlpool",Name="Whirlpool",Weights={1,4,3},Radius=24,Duration=4,Strength=12},
  {Id="SuperPaddle",Name="Super Paddle",Weights={2,3,5},Duration=4,ThrustMultiplier=1.4},
  {Id="Rocket", Name="Boost", Weights={1,3,8}, Speed=18, Duration=3,SpeedMultiplier=1.2,ThrustMultiplier=1.25},
  {Id="WaterShield", Name="Shield", Weights={6,3,2}, Duration=8},
  {Id="WaterBomb", Name="Heavy Water", Weights={1,7,2}, Radius=32, SpeedMultiplier=.75, Lift=0, Duration=2.5},
  {Id="Banana", Name="Banana", Weights={2,6,1}, DropDistance=9, Spin=3.5, Duration=10},
  {Id="RepairKit", Name="Recovery Kit", Weights={2,3,4}, Duration=2.5},
 },
}


local race = {Classic=true,Chaos=true,Escape=true}
local survival = {Classic=true,Chaos=true,Escape=true,NaturalDisaster=true}
local config = {
 IconAtlas={Image="rbxassetid://118764682337013",CellSize=Vector2.new(256,256),Columns=4},
 BoxRespawnTime=legacy.BoxRespawnTime, RouletteDuration=.65, HitProtection=1.35,
 MaxAddedSpeed=58, MaxUpSpeed=30, MaxSpin=3.5,
 LoadoutLimit=4, DefaultLoadout={},
 Draw={Rarities={"Common","Uncommon","Rare","Epic","Legendary"},Boxes={},ById={},BatchDiscount=.1},
 Legacy=legacy, Items={}, ById={},
}

local starterIds={Rocket=true,WaterShield=true,WaterBomb=true,Banana=true}
local function add(itemId,id,name,description,category,rarity,duration,weights,parameters,modes)
 local starter=starterIds[id]==true
 local row = {
  ItemId=itemId, Id=id, Name=name, DisplayName=name, Description=description,
  Category=category, Rarity=rarity, Icon=id, Model=id, Duration=duration,
  IsStarterItem=starter, IsGachaAvailable=not starter, GachaWeight=1,
  PreviewModel=id, EffectDescription=description,
  Cooldown=.85, EffectParameters=parameters, SpawnWeight=1, RankWeight=weights,
  Weights=weights, AllowedModes=modes or race,
 }
 table.insert(config.Items,row)
 config.ById[id]=row
 config.ById[itemId]=row
end

add("ITEM_001","Rocket","로켓 부스터","3초 동안 패들의 추진력이 40% 증가합니다.","추격","Rare",3,{1,3,7},{ThrustMultiplier=1.4},survival)
add("ITEM_002","WaterBomb","물풍선","가까운 상대 카약을 밀어내고 회전시킵니다.","견제","Common",0,{2,6,3},{Radius=44,Push=9,Spin=2.1})
add("ITEM_003","Banana","바나나 껍질","뒤에 설치한 껍질을 밟은 상대가 회전합니다.","설치","Common",12,{7,4,1},{Offset=-10,Radius=5,Spin=2.7})
add("ITEM_004","Anchor","닻","가까운 상대의 속도를 3초 동안 35% 줄입니다.","견제","Rare",3,{1,6,3},{Radius=46,SpeedMultiplier=.65})
add("ITEM_005","WaterShield","보호막","다음 방해 효과를 한 번 막습니다.","방어","Uncommon",0,{7,3,2},{Charges=1},survival)
add("ITEM_006","Magnet","자석","5초 동안 주변의 코인과 아이템 상자를 끌어옵니다.","수집","Rare",5,{3,4,4},{Radius=24})
add("ITEM_007","Whirlpool","소용돌이","전방의 소용돌이가 가까운 상대를 중심으로 당깁니다.","설치","Epic",4,{3,4,2},{Offset=25,Radius=20,Pull=10,ContactDuration=.8})
add("ITEM_008","Duck","고무 오리","떠다니는 오리가 상대 카약을 튕겨냅니다.","설치","Uncommon",10,{7,4,1},{Offset=-12,Radius=5,Push=10,Drift=2})
add("ITEM_009","SuperPaddle","황금 패들","5초 동안 패들 추진 효율이 50% 증가합니다.","추격","Epic",5,{1,3,7},{ThrustMultiplier=1.5})
add("ITEM_010","Octopus","문어","가까운 상대의 화면 일부에 먹물을 뿌립니다.","견제","Rare",2,{2,5,3},{Radius=42})
add("ITEM_011","Ice","얼음","얼음 구역을 지나간 카약의 조작 안정성이 감소합니다.","설치","Common",7,{5,4,2},{Offset=-12,Radius=12,ContactDuration=1.4,AngularDrag=.55})
add("ITEM_012","Spring","스프링","카약을 위로 튕겨 올립니다.","기동","Rare",0,{2,4,5},{Lift=26})
add("ITEM_013","Shockwave","충격파","주변 상대 카약들을 바깥으로 밀어냅니다.","견제","Epic",0,{2,6,4},{Radius=25,Push=13})
add("ITEM_014","AutoPaddle","자동 패들","3초 동안 탑승자의 패들이 자동으로 움직입니다.","추격","Rare",3,{1,3,7},{Interval=.24})
add("ITEM_015","LifeRing","구명튜브","다음 추락을 한 번 막습니다.","방어","Uncommon",0,{4,3,3},{Charges=1},survival)
add("ITEM_016","RandomBox","랜덤 박스","현재 순위에 맞는 다른 레이스 아이템을 받습니다.","수집","Legendary",0,{2,2,2},{})

local racePool={"Anchor","Magnet","Whirlpool","Duck","SuperPaddle","Octopus","Ice","Spring","Shockwave","AutoPaddle","LifeRing","RandomBox"}
local function registerBox(box)
 local draw=config.Draw
 assert(type(box.BoxId)=="string" and not draw.ById[box.BoxId],"Duplicate or invalid draw box ID")
 assert(type(box.IsActive)=="boolean" and box.CurrencyType=="RaceEarnedCoins","Invalid draw currency or active flag")
 assert(type(box.Price)=="number" and box.Price>0 and box.Price<math.huge and box.Price%1==0,"Invalid draw price")
 local available,seen={},{}
 for _,id in box.RewardPool do
  local item=config.ById[id]
  assert(item and item.Id==id and item.IsGachaAvailable and not item.IsStarterItem and item.GachaWeight>0 and not seen[id],"Invalid draw reward: "..tostring(id))
  available[item.Rarity]=true
  seen[id]=true
 end
 local total=0
 for rarity in box.RarityWeights do assert(table.find(draw.Rarities,rarity),"Unknown draw rarity") end
 for _,rarity in draw.Rarities do
  local weight=box.RarityWeights[rarity]
  assert(type(weight)=="number" and weight>=0 and (weight==0 or available[rarity]),"Invalid weight or empty pool: "..rarity)
  total+=weight
 end
 assert(math.abs(total-100)<1e-6,"Draw weights must sum to 100")
 draw.ById[box.BoxId]=box
 if box.IsActive then table.insert(draw.Boxes,box) end
end

registerBox({
 BoxId="BOX_NORMAL",DisplayName="일반 랜덤박스",Description="장착할 레이스 아이템을 수집하세요.",
 Price=250,CurrencyType="RaceEarnedCoins",Thumbnail="",ModelName="BOX_NORMAL",ThemeColor=Color3.fromRGB(42,192,203),
 RarityWeights={Common=55,Uncommon=30,Rare=12,Epic=2.5,Legendary=.5},RewardPool=racePool,SortOrder=1,IsActive=true,
})
registerBox({
 BoxId="BOX_PREMIUM",DisplayName="고급 랜덤박스",Description="희귀 아이템을 더 높은 확률로 획득하세요.",
 Price=750,CurrencyType="RaceEarnedCoins",Thumbnail="",ModelName="BOX_PREMIUM",ThemeColor=Color3.fromRGB(155,100,225),
 RarityWeights={Common=15,Uncommon=35,Rare=35,Epic=12,Legendary=3},RewardPool=racePool,SortOrder=2,IsActive=true,
})
registerBox({
 BoxId="BOX_LEGENDARY",DisplayName="전설 랜덤박스",Description="레어 이상 레이스 아이템을 획득하세요.",
 Price=2000,CurrencyType="RaceEarnedCoins",Thumbnail="",ModelName="BOX_LEGENDARY",ThemeColor=Color3.fromRGB(249,185,43),
 RarityWeights={Common=0,Uncommon=0,Rare=45,Epic=40,Legendary=15},RewardPool=racePool,SortOrder=3,IsActive=true,
})
table.sort(config.Draw.Boxes,function(a,b) return a.SortOrder<b.SortOrder end)
function config.Draw.price(box,count)
 if count==1 then return box.Price end
 if count==10 then return math.floor(box.Price*10*(1-config.Draw.BatchDiscount)) end
 return nil
end

function config.applyIcon(image,item)
 if type(item)=="string" then item=config.ById[item] end
 image.ImageRectOffset=Vector2.zero
 image.ImageRectSize=Vector2.zero
 local icon=item and item.Icon or ""
 if string.match(icon,"^rbxassetid://%d+$") or string.match(icon,"^rbxasset://") or string.match(icon,"^rbxgameasset://") then
  image.Image=icon
  return true
 end
 local atlas=config.IconAtlas
 local index=item and tonumber(string.match(item.ItemId or "","^ITEM_(%d+)$"))
 if atlas and atlas.Image~="" and index then
  local cell=atlas.CellSize
  local columns=atlas.Columns or 4
  image.Image=atlas.Image
  image.ImageRectSize=cell
  image.ImageRectOffset=Vector2.new((index-1)%columns*cell.X,math.floor((index-1)/columns)*cell.Y)
  return true
 end
 image.Image=""
 return false
end
return config
