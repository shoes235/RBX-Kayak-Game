-- Cosmetic values only. Asset names resolve below PaddlePanic.ShopAssets.
local Catalog={
 Categories={
  {Id="Kayak",Name="KAYAKS",Default="kayak_classic"},
  {Id="Paddle",Name="PADDLES",Default="paddle_default"},
  {Id="Effect",Name="EFFECTS"},
  {Id="Victory",Name="VICTORY EMOTES"},
  {Id="Trail",Name="TRAILS"},
  {Id="Aura",Name="AURAS"},
  {Id="Emote",Name="EMOTES"},
  {Id="Title",Name="TITLES"},
 },
 Rarities={Common=Color3.fromRGB(156,163,175),Uncommon=Color3.fromRGB(77,190,112),Rare=Color3.fromRGB(75,153,245),Epic=Color3.fromRGB(175,101,235),Legendary=Color3.fromRGB(245,195,65)},
 RequestInterval=.35,
 Items={},ById={},ByCategory={},
}
local rows={
 {"kayak_classic","Classic Kayak","The classic kayak, free by default.","Kayak","Common",0,"ClassicKayak"},
 {"kayak_racing","Racing Kayak","A sleek racer with racing trim. Same speed as the classic kayak.","Kayak","Uncommon",500,"RacingKayak"},
 {"kayak_log","Log Kayak","Explore the river in a wooden log hull.","Kayak","Rare",800,"LogKayak"},
 {"kayak_duck","Duck Tube","A round kayak with a cheerful duck head.","Kayak","Epic",1200,"DuckKayak"},
 {"kayak_ghost","Ghost Ship","A mysterious vessel with a ghostly hull.","Kayak","Legendary",2500,"GhostKayak"},
 {"kayak_pirate","Pirate Ship","A small pirate ship with sails and decorations.","Kayak","Legendary",3000,"PirateKayak"},
 {"paddle_default","Default Paddle","A double-bladed paddle available from the start.","Paddle","Common",0,"DefaultPaddle"},
 {"paddle_wood","Wood Paddle","A wide wooden blade and sturdy handle.","Paddle","Uncommon",250,"WoodPaddle","rbxassetid://85610095618824"},
 {"paddle_glow","Glow Paddle","A glowing blade that leaves a bright trail on the water.","Paddle","Rare",700,"GlowPaddle"},
 {"paddle_gold","Gold Paddle","A ceremonial paddle finished with gold trim.","Paddle","Legendary",1500,"GoldPaddle"},
 {"paddle_banana","Banana Paddle","Paddle with a giant banana held in both hands.","Paddle","Epic",1000,"BananaPaddle"},
 {"effect_bubbles","Bubbles","Small bubbles rise as you move.","Effect","Uncommon",400,"Bubbles"},
 {"effect_rainbow","Rainbow Wake","Leave a rainbow wake behind your kayak.","Effect","Epic",1000,"Rainbow"},
 {"effect_ghost","Ghost Mist","A faint mist follows behind your kayak.","Effect","Epic",1500,"GhostMist"},
 {"victory_confetti","Confetti","Celebrate a first-place finish with confetti.","Victory","Rare",500,"Confetti"},
 {"victory_trophy","Trophy Ceremony","Show a golden trophy after finishing first.","Victory","Epic",1000,"Trophy"},
 {"victory_cheer","Victory Cheer","Raise both arms and cheer on the results screen.","Victory","Rare",500,"VictoryCheer"},
 {"trail_blue","Blue Trail","Leave a blue trail behind your kayak.","Trail","Uncommon",400,"BlueTrail"},
 {"trail_rainbow","Rainbow Trail","Leave a seven-color trail behind your kayak.","Trail","Epic",1000,"RainbowTrail"},
 {"aura_mint","Mint Aura","A soft mint glow surrounds your character.","Aura","Rare",800,"MintAura"},
 {"aura_gold","Gold Aura","Golden particles float around your character.","Aura","Legendary",1500,"GoldAura"},
 {"title_conqueror","River Conqueror","A title displayed above your character.","Title","Epic",1500,""},
 {"kayak_toaster","토스터 카약","두 조각의 토스트와 함께 물길을 누비는 카약입니다.","Kayak","Epic",1200,"ToasterKayak"},
 {"paddle_spatula","뒤집개 패들","양 끝의 슬롯이 뚫린 금속 뒤집개로 물을 저어요.","Paddle","Rare",700,"SpatulaPaddle"},
}
for _,category in Catalog.Categories do Catalog.ByCategory[category.Id]=category end
for order,row in rows do
 local item={Id=row[1],Name=row[2],Description=row[3],Category=row[4],Rarity=row[5],Price=row[6],Currency="Coins",Asset=row[7],Thumbnail=row[8] or "",Active=true,SortOrder=order,Default=row[6]==0,PaymentType="Coins"}
 if item.Id=="victory_confetti" or item.Id=="victory_trophy" then item.Active=false end
 assert(not Catalog.ById[item.Id],"Duplicate shop ID")
 Catalog.ById[item.Id]=item
 table.insert(Catalog.Items,item)
end
-- Robux entries must supply real ProductId/PassId and a server receipt handler.
-- Unknown payment types are deliberately rejected by the coin purchase path.
require(script.Parent.MemeKayakCatalog).register(Catalog,script.Parent:FindFirstChild("ShopAssets"))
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
