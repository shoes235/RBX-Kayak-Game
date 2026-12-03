-- Map attributes are the editable source of truth; defaults cover all current courses.
local Http=game:GetService("HttpService")
local Introduction={}
local descriptions={
 WildRiver="굽이치는 강물과 소용돌이를 지나 결승으로 향하세요.",
 HauntedMansion="유령과 좀비, 닫히는 문이 기다리는 저택 수로를 돌파하세요.",
 EgyptianOasis="미라와 회전 석상, 떨어지는 돌을 피해 고대 수로를 건너세요.",
 Sewer="압력 분사와 회전 팬, 수문이 가로막는 지하 수로를 통과하세요.",
 LostOcean="거대한 너울과 바다 괴물을 피해 잃어버린 바다를 횡단하세요.",
 TropicalIsland="열대 섬의 굽이치는 수로와 소용돌이를 통과하세요.",
 FrozenOcean="얼어붙은 바다의 장애물을 피해 항로를 이어가세요.",
 RapidCanyon="협곡의 거친 물살과 장애물 사이로 길을 찾으세요.",
 FloodedCity="물에 잠긴 도시의 좁은 항로를 돌파하세요.",
 PirateBay="해적 만의 장애물을 피해 결승선을 향해 노를 저으세요.",
 StormySea="폭풍 바다의 항로를 따라 끝까지 균형을 유지하세요.",
 VolcanicIsland="화산섬의 수로를 따라 장애물 사이를 돌파하세요.",
}
local colors={WildRiver="238D9D",HauntedMansion="7053A0",EgyptianOasis="B47B27",Sewer="397D69",
 LostOcean="2568AE",TropicalIsland="269A89",FrozenOcean="468AAB",RapidCanyon="B26D43",
 FloodedCity="507D9A",PirateBay="9B5C48",StormySea="4C6299",VolcanicIsland="B75243"}
local kinds={
 Whirlpool={"◎","소용돌이","끌려가지 않도록 거리를 유지하세요."},
 Chase={"!","추격자","다가오는 적과 거리를 벌리세요."},
 Gate={"▥","수문 / 문","열리는 타이밍에 통과하세요."},
 Rotate={"↻","회전 장애물","움직이는 방향을 살피세요."},
 Jet={"↑","압력 분사","분사 경고를 피하세요."},
 Wave={"≈","너울","균형을 유지하며 파도를 건너세요."},
 Rockfall={"▲","낙석","떨어지는 돌 아래를 피하세요."},
 Ghost={"◇","유령","나타나는 유령을 피해 가세요."},
 Blackout={"◐","정전","불이 꺼져도 항로를 유지하세요."},
}
local tips={"좌우 패들을 번갈아 저으면 전진하기 쉬워요.","양쪽 패들을 함께 누르면 균형을 회복해요.",
 "물에 빠졌다면 자기 팀 카약으로 헤엄쳐 돌아오세요.","듀오에서는 동료와 타이밍을 맞춰 노를 저어 보세요."}
function Introduction.fromMap(map)
 local hazards,seen={},{}
 for _,v in map:GetDescendants() do
  local kind=v:GetAttribute("Kind")
  if kinds[kind] and not seen[kind] then
   seen[kind]=true
   local h=kinds[kind];table.insert(hazards,{Icon=h[1],Name=h[2],Description=h[3]})
  end
 end
 table.sort(hazards,function(a,b)return a.Name<b.Name end)
 if #hazards==0 then
  hazards={{Icon="≈",Name="물살",Description="항로를 따라 방향을 조절하세요."},
   {Icon="▲",Name="코스 장애물",Description="충돌하지 않도록 앞을 살피세요."}}
 end
 local function data(name,fallback)
  local encoded=map:GetAttribute(name)
  if type(encoded)~="string" or encoded=="" then return fallback end
  local ok,value=pcall(Http.JSONDecode,Http,encoded)
  return ok and type(value)=="table" and value or fallback
 end
 local id=map:GetAttribute("MapId") or map.Name
 local color=map:GetAttribute("ThemeColor") or Color3.fromHex(colors[id] or "238D9D")
 return {MapId=id,DisplayName=map:GetAttribute("DisplayName") or id,
  ThumbnailImageId=map:GetAttribute("ThumbnailImageId") or map:GetAttribute("Thumbnail") or "",
  Description=map:GetAttribute("Description") or descriptions[id] or "항로를 따라 장애물을 피하고 결승선에 도착하세요.",
  Objective=map:GetAttribute("Objective") or "체크포인트를 순서대로 통과하고 결승선에 도착하세요!",
  Hazards=data("Hazards",hazards),ThemeColor={color.R,color.G,color.B},GameplayTips=data("GameplayTips",tips)}
end
return Introduction
