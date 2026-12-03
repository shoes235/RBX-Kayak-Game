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
 RaceIconAtlas={Image="rbxassetid://138145121143299",CellSize=Vector2.new(128,128),Columns=7},
 IconAtlas={Image="rbxassetid://118764682337013",CellSize=Vector2.new(256,256),Columns=4},
 BoxRespawnTime=legacy.BoxRespawnTime, RouletteDuration=.65, HitProtection=1.35,
 MaxAddedSpeed=58, MaxUpSpeed=30, MaxSpin=3.5, ProjectileSpeed=75,
 LoadoutLimit=4, DefaultLoadout={},
 Draw={Rarities={"Common","Uncommon","Rare","Epic","Legendary"},Boxes={},ById={},BatchDiscount=.1},
 Legacy=legacy, Items={}, ById={},
}

local racePool={}

-- ItemId and Id are stable save/dispatch keys. ModelId is the art catalog key.
local function add(itemId,id,modelId,name,description,category,rarity,target,duration,range,power,parameters,weights,modes,isActive)
 assert(isActive==nil or type(isActive)=="boolean","Invalid active flag: "..id)
 local row={
  ItemId=itemId,Id=id,DisplayName=name,Name=name,Description=description,Category=category,Rarity=rarity,
  ModelId=modelId or id,Model=modelId or id,PreviewModel=modelId or id,Icon=modelId or id,
  EffectType=id,TargetType=target,Duration=duration,Cooldown=.85,Range=range,EffectPower=power,
  EffectParams=parameters,EffectParameters=parameters,EffectDescription=description,VFXId=id,SFXId=id,
  IsActive=isActive~=false,IsGachaAvailable=modelId~=nil,IsStarterItem=false,GachaWeight=1,
  SpawnWeight=1,RankWeight=weights,Weights=weights,AllowedModes=modes or race,
 }
 assert(not config.ById[id] and not config.ById[itemId] and (not modelId or not config.ById[modelId]),"Duplicate race item ID: "..id)
 table.insert(config.Items,row)
 config.ById[id]=row
 config.ById[itemId]=row
 if modelId then
  config.ById[modelId]=row
  table.insert(racePool,id)
 end
end

local boost={1,3,6}
local disrupt={2,5,3}
local defend={5,3,2}
local special={3,3,3}
local shoot={2,4,4}
add("ITEM_017","TurboPaddle","R01","터보 패들","3초 동안 패들의 추진력이 30% 증가합니다.",
 "가속","Common","Self",3,0,1.3,{ThrustMultiplier=1.3},boost,survival)
add("ITEM_018","EnergyDrink","R02","에너지 드링크","5초 동안 패들 효율이 20% 증가합니다.",
 "가속","Common","Self",5,0,1.2,{ThrustMultiplier=1.2},boost,survival)
add("ITEM_001","Rocket","R03","로켓 부스터","카약이 향하는 방향으로 즉시 가속합니다.",
 "가속","Rare","Self",0,0,18,{Push=18,ThrustMultiplier=1.4},boost,survival)
add("ITEM_019","TwinEngine","R04","쌍발 엔진","4초 동안 추진력이 60% 증가하고 선회력이 감소합니다.",
 "가속","Epic","Self",4,0,1.6,{ThrustMultiplier=1.6,TurnMultiplier=.64},boost,survival)
add("ITEM_020","WaveRide","R05","파도 타기","전방에 생긴 파도를 타고 짧게 전진합니다.",
 "가속","Rare","Self",1.2,18,15,{Push=15,MaxDistance=18},boost,survival)
add("ITEM_021","HyperMotor","R06","하이퍼 모터","6초 동안 추진력이 단계적으로 증가합니다.",
 "가속","Legendary","Self",6,0,1.65,{ThrustMultiplier=1.65,Count=3,Interval=2},boost,survival)

add("ITEM_003","Banana","R07","바나나","뒤에 바나나를 떨어뜨려 밟은 카약을 미끄러뜨립니다.",
 "방해","Common","Zone",12,5,2.7,{Offset=-10,Radius=5,Spin=2.7},disrupt)
add("ITEM_002","WaterBomb","R08","물풍선","물풍선을 터뜨려 가까운 상대를 밀어냅니다.",
 "방해","Common","Opponent",0,44,9,{Radius=44,Push=9,Spin=2.1},disrupt)
add("ITEM_010","Octopus","R09","먹물탄","가까운 상대의 시야 일부를 3초 동안 먹물로 가립니다.",
 "방해","Uncommon","Opponent",3,42,1,{Radius=42},disrupt)
add("ITEM_022","FakeBox","R10","가짜 랜덤박스","뒤에 가짜 상자를 놓아 접촉한 카약을 회전시킵니다.",
 "방해","Uncommon","Zone",10,5,2.8,{Offset=-12,Radius=5,Spin=2.8},disrupt)
add("ITEM_004","Anchor","R11","닻","가까운 상대의 추진력을 3초 동안 낮춥니다.",
 "방해","Rare","Opponent",3,46,.65,{Radius=46,SpeedMultiplier=.65,ThrustMultiplier=.65},disrupt)
add("ITEM_007","Whirlpool","R12","소용돌이","앞에 만든 소용돌이가 상대 카약을 중심으로 당깁니다.",
 "방해","Epic","Zone",4,20,10,{Offset=25,Radius=20,Pull=10,ContactDuration=.8},disrupt)
add("ITEM_023","DuckBomb","R13","고무오리 폭탄","도약하는 오리 폭탄이 착지할 때 주변 카약을 밀어냅니다.",
 "방해","Rare","Zone",2,14,12,{Offset=17,Radius=14,Push=12,Lift=12,Seconds=.65,Height=6},disrupt)
add("ITEM_024","BoatMagnet","R14","자석","가까운 상대 카약을 내 카약 쪽으로 당깁니다.",
 "방해","Epic","Opponent",1.2,38,11,{Radius=38,Pull=11},disrupt)
add("ITEM_025","GiantWave","R15","거대 파도","전방의 넓은 구역에 파도를 보내 카약을 흔듭니다.",
 "방해","Legendary","Cone",1.2,48,12,{Radius=48,Angle=48,Push=12,Spin=1.3},disrupt)

add("ITEM_015","LifeRing","R16","구명튜브","물에 빠질 때 한 번 복귀합니다.",
 "방어","Common","Self",0,0,1,{Charges=1},defend,survival)
add("ITEM_005","WaterShield","R17","보호막","다음 방해 효과를 한 번 막습니다.",
 "방어","Uncommon","Self",0,0,1,{Charges=1},defend,survival)
add("ITEM_026","Ballast","R18","무게추","5초 동안 넉백과 전복에 대한 저항이 증가합니다.",
 "방어","Uncommon","Self",5,0,.55,{Resistance=.55},defend,survival)
add("ITEM_027","AutoBalance","R19","자동 균형 장치","5초 동안 카약의 기울기를 자동으로 보정합니다.",
 "방어","Rare","Self",5,0,.75,{Resistance=.75},defend,survival)
add("ITEM_028","BubbleShield","R20","거품 보호막","4초 동안 물리 충격을 완충합니다.",
 "방어","Epic","Self",4,0,.75,{Resistance=.75},defend,survival)
add("ITEM_029","PhoenixTube","R21","불사조 튜브","다음 추락에서 복귀한 후 짧게 가속합니다.",
 "방어","Legendary","Self",0,0,1,{Charges=1,Push=15,Seconds=2,ThrustMultiplier=1.3},defend,survival)

add("ITEM_012","Spring","R22","스프링","카약이 위로 가볍게 도약합니다.",
 "특수","Uncommon","Self",0,0,26,{Lift=26},special,survival)
add("ITEM_030","Propeller","R23","프로펠러","회전하는 프로펠러로 2초 동안 부양합니다.",
 "특수","Rare","Self",2,0,8,{Lift=8},special,survival)
add("ITEM_031","Grapple","R24","갈고리","전방 지형에 걸린 갈고리 쪽으로 카약을 당깁니다.",
 "특수","Rare","Terrain",.8,48,18,{MaxDistance=48,Pull=18},special,survival)
add("ITEM_032","RubberKayak","R25","고무 카약","5초 동안 장애물에 부딪히면 튕겨 나옵니다.",
 "특수","Epic","Self",5,0,11,{Push=11},special,survival)
add("ITEM_033","GhostKayak","R26","유령 카약","3초 동안 일반 장애물을 통과합니다.",
 "특수","Legendary","Self",3,0,1,{},special,survival)
add("ITEM_034","RandomPotion","R27","랜덤 포션","제한된 지원 효과 중 하나를 무작위로 사용합니다.",
 "특수","Uncommon","Self",0,0,1,{Options={"TurboPaddle","Spring","WaterShield"}},special,survival)
add("ITEM_035","Tentacle","R28","문어","가까운 상대 카약을 촉수로 잡아 흔듭니다.",
 "특수","Rare","Opponent",1.4,25,8,{Radius=25,Pull=8,Spin=1.3},special)
add("ITEM_036","UFO","R29","UFO","가까운 상대 카약을 잠시 들어 올립니다.",
 "특수","Epic","Opponent",1.2,38,13,{Radius=38,Lift=13},special)
add("ITEM_037","ChaosBox","R30","카오스 상자","세 가지 특수 효과 중 하나를 무작위로 사용합니다.",
 "특수","Legendary","Self",0,0,1,{Options={"GiantWave","HyperMotor","BubbleShield"}},special,survival)

add("ITEM_038","WaterGun","R31","물총","전방으로 쏜 물줄기가 상대 카약을 밀어냅니다.",
 "발사","Common","Projectile",0,42,7,{Push=7,Radius=3},shoot)
add("ITEM_039","HammerLauncher","R32","뿅망치 발사기","전방으로 날아가는 뿅망치가 맞은 상대를 흔듭니다.",
 "발사","Common","Projectile",0,40,1.4,{Radius=3,Spin=1.4},shoot)
add("ITEM_040","RubberBandGun","R33","고무줄총","맞은 상대 카약의 선회력이 잠시 감소합니다.",
 "발사","Uncommon","Projectile",2,48,.65,{Radius=3,TurnMultiplier=.65},shoot)
add("ITEM_041","BubbleGun","R34","거품총","전방에 거품을 발사해 상대 시야 일부를 가립니다.",
 "발사","Uncommon","Projectile",2.2,44,1,{Radius=3},shoot)
add("ITEM_042","BananaCannon","R35","바나나 캐논","전방에 바나나 지대를 만들어 통과하는 상대를 미끄러뜨립니다.",
 "발사","Rare","Zone",6,32,2.2,{Offset=24,Radius=8,Spin=2.2},shoot)
add("ITEM_043","SpongeBlaster","R36","스펀지 블래스터","전방에 스펀지를 연속으로 발사해 상대를 흔듭니다.",
 "발사","Rare","Projectile",.9,44,.8,{Count=3,Interval=.25,Radius=3,Spin=.8,Push=3},shoot)
add("ITEM_044","WaterShotgun","R37","물 샷건","부채꼴로 퍼지는 물줄기가 전방의 상대를 밀어냅니다.",
 "발사","Rare","Cone",0,30,10,{Radius=30,Angle=32,Push=10},shoot)
add("ITEM_045","DuckBazooka","R38","오리 바주카","앞으로 발사한 오리가 충돌한 상대를 밀어냅니다.",
 "발사","Epic","Projectile",0,55,13,{Radius=4,Push=13,Spin=1},shoot)
add("ITEM_046","PlungerGun","R39","뚫어뻥 총","맞은 상대 카약의 이동을 잠시 방해합니다.",
 "발사","Epic","Projectile",2.4,45,.6,{Radius=3,SpeedMultiplier=.6},shoot)
add("ITEM_047","RainbowCannon","R40","무지개 물대포","폭이 넓은 물줄기로 전방의 카약들을 밀어냅니다.",
 "발사","Epic","Cone",.7,52,12,{Radius=52,Angle=18,Push=12},shoot)
add("ITEM_048","ChickenLauncher","R41","닭 발사기","통통 튀는 닭이 전방의 상대 카약을 방해합니다.",
 "발사","Legendary","Projectile",2,58,10,{Count=3,Interval=.4,Radius=5,Push=10,Spin=1.2},shoot)
add("ITEM_049","GiantDuckCannon","R42","초대형 오리 캐논","초대형 오리를 발사해 전방의 넓은 구역을 방해합니다.",
 "발사","Legendary","Projectile",1,54,14,{Radius=9,Push=14,Spin=1.4},shoot)

-- Previously purchased effects remain usable and equipable without entering new box pools.
add("ITEM_006","Magnet",nil,"수집 자석","5초 동안 주변의 코인과 아이템 상자를 끌어옵니다.",
 "수집","Rare","Self",5,24,1,{Radius=24},{3,4,4})
add("ITEM_008","Duck",nil,"고무 오리","떠다니는 오리가 상대 카약을 튕겨냅니다.",
 "설치","Uncommon","Zone",10,5,10,{Offset=-12,Radius=5,Push=10,Drift=2},{7,4,1})
add("ITEM_009","SuperPaddle",nil,"황금 패들","5초 동안 패들 추진 효율이 50% 증가합니다.",
 "추격","Epic","Self",5,0,1.5,{ThrustMultiplier=1.5},{1,3,7})
add("ITEM_011","Ice",nil,"얼음","얼음 구역을 지나간 카약의 조작 안정성이 감소합니다.",
 "설치","Common","Zone",7,12,.55,{Offset=-12,Radius=12,ContactDuration=1.4,AngularDrag=.55},{5,4,2})
add("ITEM_013","Shockwave",nil,"충격파","주변 상대 카약들을 바깥으로 밀어냅니다.",
 "견제","Epic","Area",0,25,13,{Radius=25,Push=13},{2,6,4})
add("ITEM_014","AutoPaddle",nil,"자동 패들","3초 동안 탑승자의 패들이 자동으로 움직입니다.",
 "추격","Rare","Self",3,0,1,{Interval=.24},{1,3,7})
add("ITEM_016","RandomBox",nil,"랜덤 박스","현재 순위에 맞는 다른 장착 아이템을 받습니다.",
 "수집","Legendary","Self",0,0,1,{},{2,2,2})


local function registerBox(box)
 local draw=config.Draw
 assert(type(box.BoxId)=="string" and not draw.ById[box.BoxId],"Duplicate or invalid draw box ID")
 assert(type(box.IsActive)=="boolean" and box.CurrencyType=="RaceEarnedCoins","Invalid draw currency or active flag")
 assert(type(box.Price)=="number" and box.Price>0 and box.Price<math.huge and box.Price%1==0,"Invalid draw price")
 local available,seen={},{}
 for _,id in box.RewardPool do
  local item=config.ById[id]
  assert(item and item.Id==id and item.IsGachaAvailable and not item.IsStarterItem and item.GachaWeight>0 and not seen[id],"Invalid draw reward: "..tostring(id))
  if item.IsActive then available[item.Rarity]=true end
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
 Price=250,CurrencyType="RaceEarnedCoins",Thumbnail="rbxassetid://118827363665635",ModelName="BOX_NORMAL",ThemeColor=Color3.fromRGB(42,192,203),
 RarityWeights={Common=55,Uncommon=30,Rare=12,Epic=2.5,Legendary=.5},RewardPool=racePool,SortOrder=1,IsActive=true,
})
registerBox({
 BoxId="BOX_PREMIUM",DisplayName="고급 랜덤박스",Description="희귀 아이템을 더 높은 확률로 획득하세요.",
 Price=750,CurrencyType="RaceEarnedCoins",Thumbnail="rbxassetid://104947262412986",ModelName="BOX_PREMIUM",ThemeColor=Color3.fromRGB(155,100,225),
 RarityWeights={Common=15,Uncommon=35,Rare=35,Epic=12,Legendary=3},RewardPool=racePool,SortOrder=2,IsActive=true,
})
registerBox({
 BoxId="BOX_LEGENDARY",DisplayName="전설 랜덤박스",Description="레어 이상 레이스 아이템을 획득하세요.",
 Price=2000,CurrencyType="RaceEarnedCoins",Thumbnail="rbxassetid://71137787941197",ModelName="BOX_LEGENDARY",ThemeColor=Color3.fromRGB(249,185,43),
 RarityWeights={Common=0,Uncommon=0,Rare=45,Epic=40,Legendary=15},RewardPool=racePool,SortOrder=3,IsActive=true,
})
table.sort(config.Draw.Boxes,function(a,b) return a.SortOrder<b.SortOrder end)
function config.Draw.price(box,count)
 if count==1 then return box.Price end
 if count==10 then return math.floor(box.Price*10*(1-config.Draw.BatchDiscount)) end
 return nil
end

local function displayModel(image,id)
 local folder=game.ReplicatedStorage.PaddlePanic:FindFirstChild("RaceItemModels")
 local model=folder and folder:FindFirstChild(id)
 if not model or not model:IsA("Model") then return false end
 local view=Instance.new("ViewportFrame")
 view.Name="RaceItemPreview"
 view.BackgroundTransparency=1
 view.Size=UDim2.fromScale(1,1)
 view.ZIndex=image.ZIndex
 view.Ambient=Color3.fromRGB(188,191,196)
 view.LightDirection=Vector3.new(-1,-1,-1)
 view.Parent=image
 local copy=model:Clone()
 copy.Parent=view
 local bounds,size=copy:GetBoundingBox()
 local camera=Instance.new("Camera")
 camera.FieldOfView=32
 local width=image.AbsoluteSize.X
 local height=image.AbsoluteSize.Y
 local aspect=math.min(1,math.max(width,1)/math.max(height,1))
 local distance=size.Magnitude*.54/(math.sin(math.rad(camera.FieldOfView/2))*aspect)
 camera.CFrame=CFrame.lookAt(bounds.Position+Vector3.new(4,3,8).Unit*distance,bounds.Position)
 camera.Parent=view
 view.CurrentCamera=camera
 return true
end

function config.applyIcon(image,item)
 if type(item)=="string" then item=config.ById[item] end
 local old=image:FindFirstChild("RaceItemPreview")
 if old then old:Destroy() end
 image.Image=""
 image.ImageRectOffset=Vector2.zero
 image.ImageRectSize=Vector2.zero
 if not item then return false end
 local icon=item.Icon or ""
 if string.match(icon,"^rbxassetid://%d+$") or string.match(icon,"^rbxasset://") or string.match(icon,"^rbxgameasset://") then
  image.Image=icon
  return true
 end
 local index=item.ModelId and tonumber(string.match(item.ModelId,"^R(%d%d)$"))
 local atlas=config.RaceIconAtlas
 if index and atlas.Image=="" then return displayModel(image,item.ModelId) end
 if not index then
  atlas=config.IconAtlas
  index=tonumber(string.match(item.ItemId or "","^ITEM_(%d+)$"))
  if index and index>16 then return false end
 end
 if not index or atlas.Image=="" then return false end
 image.Image=atlas.Image
 image.ImageRectSize=atlas.CellSize
 image.ImageRectOffset=Vector2.new((index-1)%atlas.Columns*atlas.CellSize.X,math.floor((index-1)/atlas.Columns)*atlas.CellSize.Y)
 return true
end
return config
