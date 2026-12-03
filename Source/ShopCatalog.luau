-- Cosmetic values only. Asset names resolve below PaddlePanic.ShopAssets.
local Catalog={
 Categories={
  {Id="Kayak",Name="카약 스킨",Default="kayak_classic"},
  {Id="Paddle",Name="패들 스킨",Default="paddle_default"},
  {Id="PaddleAnimation",Name="패들링 애니메이션",Default="PA_001"},
  {Id="Effect",Name="물결·이동 이펙트"},
  {Id="Victory",Name="승리 이모트"},
  {Id="Trail",Name="트레일"},
  {Id="Aura",Name="아우라"},
  {Id="Emote",Name="감정 표현"},
  {Id="Title",Name="칭호"},
 },
 Rarities={Common=Color3.fromRGB(156,163,175),Uncommon=Color3.fromRGB(77,190,112),Rare=Color3.fromRGB(75,153,245),Epic=Color3.fromRGB(175,101,235),Legendary=Color3.fromRGB(245,195,65)},
 RequestInterval=.35,
 Items={},ById={},ByCategory={},
}
Catalog.Rarities.Default=Catalog.Rarities.Common
local rows={
 {"kayak_classic","클래식 카약","기본 지급되는 클래식 카약입니다.","Kayak","Common",0,"ClassicKayak"},
 {"kayak_racing","레이싱 카약","날렵한 선수와 레이싱 장식. 속도는 기본 카약과 같습니다.","Kayak","Uncommon",500,"RacingKayak"},
 {"kayak_log","통나무 카약","나무결과 통나무 선체로 강을 탐험하세요.","Kayak","Rare",800,"LogKayak"},
 {"kayak_duck","오리 튜브","오리 머리와 둥근 튜브가 돋보이는 카약입니다.","Kayak","Epic",1200,"DuckKayak"},
 {"kayak_ghost","유령선","유령 선체를 가진 신비로운 배입니다.","Kayak","Legendary",2500,"GhostKayak"},
 {"kayak_pirate","해적선","해적 장식과 돛을 갖춘 작은 해적선입니다.","Kayak","Legendary",3000,"PirateKayak"},
 {"paddle_default","기본 패들","처음부터 사용할 수 있는 양날 패들입니다.","Paddle","Common",0,"DefaultPaddle"},
 {"paddle_wood","나무 패들","넓은 나무 날과 손잡이를 갖춘 패들입니다.","Paddle","Uncommon",250,"WoodPaddle","rbxassetid://85610095618824"},
 {"paddle_glow","야광 패들","빛나는 날이 물 위에 선명한 궤적을 그립니다.","Paddle","Rare",700,"GlowPaddle"},
 {"paddle_gold","황금 패들","황금 장식으로 완성한 의식용 패들입니다.","Paddle","Legendary",1500,"GoldPaddle"},
 {"paddle_banana","왕바나나 패들","거대한 통바나나를 양손으로 들고 노를 젓습니다.","Paddle","Epic",1000,"BananaPaddle"},
 {"effect_bubbles","비눗방울","이동할 때 작은 비눗방울이 떠오릅니다.","Effect","Uncommon",400,"Bubbles"},
 {"effect_rainbow","무지개 물결","선미에 무지개빛 물결을 남깁니다.","Effect","Epic",1000,"Rainbow"},
 {"effect_ghost","유령 안개","희미한 안개가 카약 뒤를 따라갑니다.","Effect","Epic",1500,"GhostMist"},
 {"victory_confetti","종이 폭죽","1위 완주 시 종이 폭죽으로 축하합니다.","Victory","Rare",500,"Confetti"},
 {"victory_trophy","트로피 세리머니","1위 완주 시 황금 트로피를 보여 줍니다.","Victory","Epic",1000,"Trophy"},
 {"victory_cheer","승리의 환호","결과 화면에서 양팔을 들고 환호합니다.","Victory","Rare",500,"VictoryCheer"},
 {"trail_blue","푸른 물빛","카약 뒤에 푸른 궤적을 남깁니다.","Trail","Uncommon",400,"BlueTrail"},
 {"trail_rainbow","무지개 트레일","카약 뒤에 7색 궤적을 남깁니다.","Trail","Epic",1000,"RainbowTrail"},
 {"aura_mint","민트 아우라","캐릭터 주변에 은은한 민트빛이 감돕니다.","Aura","Rare",800,"MintAura"},
 {"aura_gold","황금 아우라","캐릭터 주변에 금빛 입자가 떠오릅니다.","Aura","Legendary",1500,"GoldAura"},
 {"title_conqueror","강의 정복자","캐릭터 위에 표시되는 칭호입니다.","Title","Epic",1500,""},
 {"kayak_toaster","토스터 카약","두 조각의 토스트와 함께 물길을 누비는 카약입니다.","Kayak","Epic",1200,"ToasterKayak"},
 {"paddle_spatula","뒤집개 패들","양 끝의 슬롯이 뚫린 금속 뒤집개로 물을 저어요.","Paddle","Rare",700,"SpatulaPaddle"},
}
for _,category in Catalog.Categories do Catalog.ByCategory[category.Id]=category end
for order,row in rows do
 local item={Id=row[1],Name=row[2],Description=row[3],Category=row[4],Rarity=row[5],Price=row[6],Currency="Coins",Asset=row[7],Thumbnail=row[8] or "",Active=true,SortOrder=order,Default=row[6]==0,PaymentType="Coins"}
 item.IsDailyShopEligible=row[8]~=false;item.ShopWeight=row[9] or 1
 if item.Id=="victory_confetti" or item.Id=="victory_trophy" then item.Active=false end
 assert(not Catalog.ById[item.Id],"Duplicate shop ID")
 Catalog.ById[item.Id]=item
 table.insert(Catalog.Items,item)
end
-- Robux entries must supply real ProductId/PassId and a server receipt handler.
-- Unknown payment types are deliberately rejected by the coin purchase path.
local Victory=require(script.Parent.VictoryEmoteData)
for _,v in Victory.Items do
 local item={Id=v.Id,Name=v.DisplayName,Description=v.Description,Category="Victory",Rarity=v.Rarity,Price=v.Price,Currency=v.Currency,
  Asset="",Thumbnail=v.IconId,Active=v.IsEnabled and v.AssetStatus=="Approved",SortOrder=100+v.SortOrder,Default=v.IsDefault,PaymentType="Coins",
  VictoryId=v.Id,Mode=v.Mode,AssetStatus=v.AssetStatus}
 assert(not Catalog.ById[item.Id],"Duplicate victory catalog ID")
 item.IsDailyShopEligible=v.IsDailyShopEligible~=false;item.ShopWeight=v.ShopWeight or 1
 Catalog.ById[item.Id]=item;table.insert(Catalog.Items,item)
end
local PaddleAnimations=require(script.Parent.PaddleAnimationData)
for _,v in PaddleAnimations.Items do
 local item={Id=v.Id,Name=v.DisplayName,DisplayName=v.DisplayName,Description=v.Description,Category="PaddleAnimation",
  Rarity=v.Rarity,Price=v.Price,Currency="Coins",PaymentType="Coins",Asset="",Thumbnail=v.Thumbnail,
  Default=v.Default,Active=v.Default or PaddleAnimations.isReady(v),SortOrder=200+v.SortOrder,
  PaddleAnimationId=v.Id,LeftPaddleAnimationId=v.LeftPaddleAnimationId,RightPaddleAnimationId=v.RightPaddleAnimationId,
  PreviewAnimationId=v.PreviewAnimationId,ShopEnabled=v.ShopEnabled,
  IsDailyShopEligible=v.ShopEnabled and PaddleAnimations.isReady(v) and not v.Default,ShopWeight=1}
 assert(not Catalog.ById[item.Id],"Duplicate paddle animation ID")
 Catalog.ById[item.Id]=item;table.insert(Catalog.Items,item)
end
-- These fields only control rotation eligibility; IDs, prices and ownership stay unchanged.
for _,item in Catalog.Items do
 local assets=script.Parent:FindFirstChild("ShopAssets")
 local asset=assets and assets:FindFirstChild(item.Asset)
 item.IsDailyShopEligible=item.IsDailyShopEligible and not item.Default and (item.Asset=="" or asset~=nil and asset:GetAttribute("Approved")==true)
end
-- The current Studio may also contain the separately developed meme kayak pack.
local memeCatalog=script.Parent:FindFirstChild("MemeKayakCatalog")
if memeCatalog then require(memeCatalog).register(Catalog,script.Parent:FindFirstChild("ShopAssets")) end
local art = require(script.Parent.ProductArt)
for _, item in Catalog.Items do
	local entry = art[item.Id]
	if entry then
		item.Thumbnail = entry.Image
		item.ThumbnailRectOffset = entry.Offset
		item.ThumbnailRectSize = entry.Size
	end
end
return Catalog
