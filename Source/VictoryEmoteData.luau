-- Original R6 sequences. Empty asset IDs mean no uploaded asset, never a fabricated ID.
local Data={Items={},ById={},DefaultId="VE_003",Prices={Common=250,Uncommon=500,Rare=1000,Epic=2500,Legendary=5000}}
local rows={
 {"VE_001","무한 박수","박수를 치다가 속도가 점점 빨라집니다.","Common","Any",4},
 {"VE_002","NPC 댄스","각진 팔다리로 제자리 스텝을 반복합니다.","Common","Any",4},
 {"VE_003","T-Pose","양팔을 벌린 채 당당하게 멈춥니다.","Common","Any",3},
 {"VE_004","어깨 으쓱","양손을 벌리고 고개를 갸웃합니다.","Common","Any",3},
 {"VE_005","승리의 따봉","앞으로 한 팔을 내밀고 승리를 자랑합니다.","Common","Any",3},
 {"VE_006","기진맥진","무릎이 풀려 주저앉고 바닥에 눕습니다.","Common","Any",4},
 {"VE_007","패들 기타","패들을 기타처럼 잡고 크게 연주합니다.","Uncommon","Any",5},
 {"VE_008","절대 안 움직임","패들이 돌아도 미동도 하지 않습니다.","Uncommon","Any",4},
 {"VE_009","슬로우 클랩","뜸을 들이다 느리게 세 번 박수칩니다.","Uncommon","Any",5},
 {"VE_010","허공 달리기","땅에서 살짝 뜬 채 전력 질주합니다.","Uncommon","Any",4},
 {"VE_011","고장 난 NPC","동작이 멎었다가 갑자기 되감깁니다.","Uncommon","Any",4},
 {"VE_012","패들 헬리콥터","머리 위 패들을 돌리며 떠오릅니다.","Uncommon","Any",5},
 {"VE_013","시그마 포즈","천천히 돌아서서 턱을 짚습니다.","Rare","Any",4},
 {"VE_014","절망 후 승리","고개를 떨구다 순위를 보고 벌떡 환호합니다.","Rare","Any",5},
 {"VE_015","매트릭스","뒤로 깊게 누워 날아오는 패들을 피합니다.","Rare","Any",5},
 {"VE_016","잠수 엔딩","인사한 뒤 발밑 물속으로 사라집니다.","Rare","Any",5},
 {"VE_017","카약 브레이크댄스","카약 위에서 몸을 낮추고 회전합니다.","Rare","Any",6},
 {"VE_018","물 위를 걷는 자","작은 물결을 밟으며 느긋하게 걷습니다.","Rare","Any",5},
 {"VE_019","절대 고수","패들 위에서 한 발로 균형을 잡습니다.","Epic","Any",6},
 {"VE_020","물리엔진 오류","몸이 튀어 오른 뒤 래그돌로 뒤에 떨어집니다.","Epic","Any",7},
 {"VE_021","가짜 패배","쓰러졌다가 갑자기 일어나 승리를 자랑합니다.","Epic","Any",6},
 {"VE_022","패들 마법사","패들을 지팡이처럼 휘둘러 물결을 만듭니다.","Epic","Any",6},
 {"VE_023","카약 로켓","카약을 타고 단상 뒤로 솟아오릅니다.","Epic","Any",7},
 {"VE_024","보스 등장","카약 뒤에서 천천히 등장해 양팔을 펼칩니다.","Legendary","Any",6},
 {"VE_025","물의 지배자","두 팔로 양옆의 물결을 끌어올립니다.","Legendary","Any",6},
 {"VE_026","자연재해 무시","회전하는 물결 속에서도 태연하게 버팁니다.","Legendary","Any",6},
 {"VE_027","밈 과부하","여러 자세를 빠르게 바꾼 뒤 뒤로 날아갑니다.","Legendary","Any",7},
 {"VE_028","카약 황제","카약을 왕좌 삼아 앉아 패들로 인사합니다.","Legendary","Any",6},
 {"VE_D001","완벽한 호흡","서로 마주 보고 같은 박자로 환호합니다.","Rare","Duo",5},
 {"VE_D002","니 탓이야","동시에 상대를 가리키다 함께 등을 돌립니다.","Rare","Duo",5},
 {"VE_D003","동기화 오류","한 명의 동작을 다른 한 명이 늦게 따라 합니다.","Rare","Duo",5},
 {"VE_D004","인간 탑","한 명이 다른 한 명의 어깨 위에 올라섭니다.","Epic","Duo",6},
 {"VE_D005","무한 패들 대결","서로 패들을 맞대며 밀고 당깁니다.","Epic","Duo",6},
 {"VE_D006","배신 엔딩","악수하는 척하다 상대를 뒤로 날려 보냅니다.","Epic","Duo",7},
 {"VE_D007","카약 발사대","한 명이 신호를 보내면 동료의 카약이 발사됩니다.","Legendary","Duo",7},
 {"VE_D008","환장의 듀오","엇갈린 환호 끝에 둘 다 래그돌이 됩니다.","Legendary","Duo",7},
}
for order,row in rows do
 local item={Id=row[1],DisplayName=row[2],Description=row[3],Rarity=row[4],Mode=row[5],Duration=row[6],
  Price=Data.Prices[row[4]],Currency="Coins",AnimationId="",PartnerAnimationId="",IconId="",SequenceId=row[1],VFXId="",SFXId="",
  IsDefault=row[1]==Data.DefaultId,IsEnabled=false,AssetStatus="PendingReview",SortOrder=order,RigType="R6"}
 if item.IsDefault then item.Price=0 end
 assert(not Data.ById[item.Id],"Duplicate victory emote ID")
 Data.ById[item.Id]=item;table.insert(Data.Items,item)
end
function Data.isAvailable(id,mode)
 local item=Data.ById[id]
 return item~=nil and item.IsEnabled and item.AssetStatus=="Approved" and (item.Mode=="Any" or item.Mode==mode)
end
return Data
