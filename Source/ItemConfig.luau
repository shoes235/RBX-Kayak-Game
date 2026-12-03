local legacy = {
 BoxRespawnTime = 8,
 Items = {
  {Id="Whirlpool",Name="Whirlpool",Weights={1,4,3},Radius=30,Duration=5,Strength=15},
  {Id="SuperPaddle",Name="Super Paddle",Weights={2,3,4},Duration=4,ThrustMultiplier=1.5},
  {Id="Rocket", Name="Boost", Weights={1,3,8}, Speed=23, Duration=3,SpeedMultiplier=1.2,ThrustMultiplier=1.25},
  {Id="WaterShield", Name="Shield", Weights={7,3,2}, Duration=12},
  {Id="WaterBomb", Name="Heavy Water", Weights={1,7,2}, Radius=40, SpeedMultiplier=.7, Lift=0, Duration=3},
  {Id="Banana", Name="Banana", Weights={2,6,1}, DropDistance=9, Spin=7, Duration=14},
  {Id="RepairKit", Name="Recovery Kit", Weights={6,2,2}, Duration=3},
 },
}


local race = {ItemRace=true}
local survival = {ItemRace=true,NaturalDisaster=true}
local config = {
 IconAtlas={Image="rbxgameasset://Images/ItemIcons",CellSize=Vector2.new(256,256),Columns=4},
 BoxRespawnTime=legacy.BoxRespawnTime, RouletteDuration=.65, HitProtection=1.35,
 MaxAddedSpeed=58, MaxUpSpeed=30, MaxSpin=3.5,
 LoadoutLimit=4, DefaultLoadout={"Rocket","WaterShield","WaterBomb","Banana"},
 Draw={ChestImage="rbxgameasset://Images/RaceChestClosed",OpenChestImage="rbxgameasset://Images/RaceChestOpen",Prices={[1]=500,[10]=4500},RarityWeights={Common=45,Uncommon=30,Rare=15,Epic=8,Legendary=2}},
 Legacy=legacy, Items={}, ById={}, LegacyModes={Chaos=true,Escape=true},
}

local function add(itemId,id,name,description,category,rarity,duration,weights,parameters,modes)
 local starter=table.find(config.DefaultLoadout,id)~=nil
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
