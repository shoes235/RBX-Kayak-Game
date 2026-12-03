-- Cosmetic coordinates are model-local. Physical seats never move.
local Skins = {
 Effects = {UpdateInterval=1/30,MaxDistance=160,FlexAmount=.025,FlexFrequency=2.4,
  TailAngle=.15,TailFrequency=3,FlapAngle=.08,FlapFrequency=4,SpinSpeed=.25,
  BubbleHeight=1.2,BubblePeriod=2.8,ImpactCooldown=.8},
 ImpactSound = {SoundId="rbxasset://sounds/impact_water.mp3",Volume=.3,PlaybackSpeed=1.7,RollOffMaxDistance=55},
 Prices = {Common=300,Rare=800,Epic=1200,Legendary=2500},
 Items = {}, ById = {},
}
-- ID, name, model, rarity, description, sitting surface Y, solo Z, duo center Z, effect.
local rows = {
 {"KAYAK_BANANA","바나나 보트","BananaKayak","Rare","거대한 바나나를 타고 미끄러지듯 노를 저어요.",-.8,0,0,"BananaFlex"},
 {"KAYAK_BATHTUB","욕조","BathtubKayak","Rare","목욕은 끝났지만 모험은 이제 시작입니다.",-.9,0,0,"BathBubbles"},
 {"KAYAK_HOTDOG","핫도그","HotdogKayak","Epic","소스까지 챙긴 초대형 핫도그입니다.",1.1,0,0,"None"},
 {"KAYAK_TOILET","변기","ToiletKayak","Epic","흔들려도 당황하지 마세요. 물 위의 특별석입니다.",-.14,-1,-1,"ToiletPlop"},
 {"KAYAK_CARDBOARD","종이 상자","CardboardKayak","Common","테이프 몇 장으로 버티는 대담한 배송입니다.",-.7,0,0,"CardboardFlaps"},
 {"KAYAK_CROCODILE","악어 튜브","CrocodileKayak","Rare","물지는 않지만 꼬리는 살랑살랑 움직입니다.",-.5,.3,.3,"CrocodileTail"},
 {"KAYAK_WATERMELON","수박 보트","WatermelonKayak","Rare","씨는 뱉지 말고 노만 저어 주세요.",.2,0,0,"None"},
 {"KAYAK_COFFIN","관짝 보트","CoffinKayak","Epic","아직 쉴 때가 아닙니다. 결승선까지 갑니다.",-.5,0,0,"None"},
 {"KAYAK_SUSHI","초밥","SushiKayak","Epic","신선한 연어 위에서 펼쳐지는 대모험입니다.",1.4,0,0,"None"},
 {"KAYAK_SLIPPER","슬리퍼","SlipperKayak","Rare","주인을 잃은 슬리퍼가 새 선장을 만났습니다.",-1.1,1,.4,"None"},
 {"KAYAK_SHOPPING_CART","쇼핑 카트","ShoppingCartKayak","Epic","이번 장보기의 목적지는 결승선입니다.",-.35,-.3,-.3,"None"},
 {"KAYAK_BREAD","식빵","BreadKayak","Common","폭신한 식빵 한 덩어리로 출항합니다.",1.5,0,0,"None"},
 {"KAYAK_BANANA_GOLD","황금 바나나","GoldBananaKayak","Legendary","반짝이는 바나나. 속도는 다른 카약과 같습니다.",-.8,0,0,"BananaFlex"},
 {"KAYAK_UFO","UFO","UFOKayak","Legendary","외계 기술도 이 경기에서는 노를 저어야 합니다.",1.4,0,0,"UfoLights"},
}
for _,row in rows do
 local y,soloZ,duoZ=row[6],row[7],row[8]
 local item={Id=row[1],DisplayName=row[2],ModelReference=row[3],Rarity=row[4],Description=row[5],
  Price=Skins.Prices[row[4]],IconAsset="",ShopRotationEligible=true,CosmeticEffect=row[9],
  SoloSeatConfig={CFrame.new(0,y,soloZ)},
  DuoSeatConfig={CFrame.new(0,y,duoZ+1.8),CFrame.new(0,y,duoZ-1.8)}}
 assert(not Skins.ById[item.Id],"Duplicate meme kayak ID")
 Skins.ById[item.Id]=item;table.insert(Skins.Items,item)
end

function Skins.modelOffset(boat,item)
 local config=boat:GetAttribute("Mode")=="Solo" and item.SoloSeatConfig or item.DuoSeatConfig
 local offset=boat.Hull.CFrame:ToObjectSpace(boat.Seat1.CFrame)*config[1]:Inverse()
 -- Two riders must fit the same rigid visual without moving the physical seats.
 if #config==2 then
  local second=boat.Hull.CFrame:ToObjectSpace(boat.Seat2.CFrame)*config[2]:Inverse()
  assert((offset.Position-second.Position).Magnitude<.01,"Duo cosmetic anchors do not match physical spacing")
 end
 return offset
end

function Skins.register(catalog,assets)
 for order,skin in Skins.Items do
  assert(not catalog.ById[skin.Id],"Duplicate shop ID: "..skin.Id)
  local item=table.clone(skin)
  item.Name=skin.DisplayName;item.Asset=skin.ModelReference;item.Thumbnail=skin.IconAsset
  item.Category="Kayak";item.Currency="Coins";item.PaymentType="Coins"
  item.Active=true;item.Default=false;item.SortOrder=200+order;item.ShopWeight=1
  local asset=assets and assets:FindFirstChild(item.Asset)
  item.IsDailyShopEligible=item.ShopRotationEligible and asset~=nil and asset:GetAttribute("Approved")==true
  catalog.ById[item.Id]=item;table.insert(catalog.Items,item)
 end
end
return Skins
