# 통합 place의 구매·보상·복귀 검증

2026-12-03, 격리 worktree의 `Paddle Panic.rbxl`을 저장하고 Studio Play를 다시 시작한 뒤 Server DataModel에서 검사했다. 검사 시점의 파일 SHA-256은 `51cd7f517b57f015c258650721cfe8ce8125f26cc9853e80098dac21c496f150`이다.

|Tests 아래 실행 파일|조건 및 결과|
|---|---|
|RaceItemInventory.luau|48개 검사 통과. 상자별 확률, 구매 가능 재화, 소유권, 장착 한도, 이전 프로필, 응답 유실 시 중복 지급 방지를 검사했다.|
|ShopData.luau|16개 검사 통과. 카약·패들 구매 및 장착, 저장 실패 후 재시도, 재접속 시 잔액·구매·장착 복원을 확인했다.|
|RewardData.luau|20개 검사 통과. 중복 결산, 동시 세션, 재시도, 퇴장·미완주 조건, 최고 기록과 종료 시 저장을 검사했다.|
|WearableData.luau|9개 검사 통과. 당일 판매 상품을 지정한 테스트 목록으로 승리 이모트·트레일·오라를 구매한 뒤 장착 및 복원을 확인했다. 기존 테스트는 당일 판매 목록을 공급하지 않아 ShopUnavailable을 반환했다.|
|MemeKayakData.studio.luau|292개 검사 통과. 459개 선택 시드에 걸쳐 14종을 찾고 총 15,600코인을 지출한 뒤 저장·복원했다.|
|DuoEquipmentDraw.studio.luau|단독 장비 추첨 588개, 2인 풀 추첨 256개, 빈 풀 5개 통과.|
|DuoReconnectRewards.server.luau|이미 참여한 크루가 복귀하는 결산 상태를 구성해 참여·완주·승리가 각각 한 번만 기록됨을 확인했다. 보상 63코인 중 기지급 1코인을 제외한 62코인을 지급했다.|

실제 place의 서버 모듈을 실행했다. 저장 관련 검사는 테스트용 플레이어와 메모리 UpdateAsync 구현을 사용했고, 듀오 복귀 결산은 테스트용 크루와 보트를 사용했다. 운영 DataStore, 실제 Robux 결제, 클라이언트 연결 종료 후 같은 서버 재입장, GUI 직접 클릭은 위 검사의 범위 밖이다.

구형 7종 장비 패널은 격리 복사본에서 제거했다. 기존 장비 버튼과 추첨 보상 링크는 같은 레이스 아이템 인벤토리 필터를 연다. 저장된 RBXL에서 중복 컨트롤러·모듈이 사라졌고 PaddleShopClient가 디스크 소스와 일치함을 확인했다. 저장 후 후보의 실행 서버에서 TurboPaddle의 장착, ShopInventory 갱신, 프로필 재로드 후 장착 유지, 해제 후 소유권 유지를 별도로 확인했다.

## 실제 클라이언트의 자연재해 레이스와 관전 전환

같은 place를 단독 Play로 다시 열었다. 서버의 Studio 세션 전용 프로필에 TurboPaddle의 소유권을 테스트용으로 지급했다. 클라이언트가 실제 ShopRequest로 장착하고 SessionAction으로 자연재해에 투표한 뒤 TropicalIsland에서 경기가 시작됐다.

착석 중인 선체로 실제 ItemBox를 옮겨 접촉 이벤트를 발생시켰다. 장착 풀 ITEM_017에서 TurboPaddle을 획득했다. 룰렛 대기 시간이 지난 뒤 클라이언트의 Action 원격 요청으로 아이템을 사용해 사용자가 기록되고 횟수가 1로 증가하며 슬롯이 비워졌다. 이 경로는 상자 접촉부터 소비까지의 통합 검사이며 상자까지 수동으로 주행한 기록은 별도다.

같은 레이스에서 21개 게이트를 순서대로 강제 이동해 1위 결승과 Results의 관전 상태를 확인했다. 다음 Intermission에서 관전이 해제됐고, 이후 투표·공개·로딩·프리뷰·카운트다운을 거쳐 FrozenOcean의 새 보트로 Playing에 진입했다.

서버의 RaceItemRules, RaceItemEffects42, RaceItemCourseGates 검사도 통과했다. 효과 검사는 격리된 시험 코스에서 42종을 사용했고, 게이트 검사는 12개 맵의 실제 Checkpoints를 순서대로 통과시키며 순서·폭 밖 통과를 거부하는지 검사했다.

## 듀오 중도 이탈과 새 클라이언트의 합류

후보를 기반으로 StudioTestService에서 서버 하나와 클라이언트 둘을 실행했다. 해당 테스트 동안만 Studio 서버 유형을 DUO로 지정했다. LostOcean의 Playing 도중 2번 좌석의 플레이어(-2)가 LeaveTest로 연결을 종료했다. 남은 플레이어는 같은 보트에서 계속 패들을 저어 서버의 스트로크 횟수를 증가시켰고 체크포인트 진척이 유지됐다.

퇴장 후 AddPlayers(1)로 같은 서버에 접속시킨 클라이언트의 ID는 -3이었다. 새 플레이어는 관전에 진입했고 원래 플레이어의 예약 좌석은 비어 있었다. 같은 UserId가 재접속해 원래 좌석에서 다시 패들을 젓는 네트워크 시나리오는 미검증이다. StudioTestService의 AddPlayers는 추가할 인원 수만 받는다. [Roblox 공식 API 명세](https://raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/StudioTestService.yaml)

검사 종료 후 임시 Script·LocalScript·RemoteEvent 및 결과용 Folder를 제거하고 Studio 서버 유형을 SOLO로 복원한 뒤 place를 로컬에 저장했다.
