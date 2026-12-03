# 일일 회전 상점 — 2026-12-03

## 적용 결과

기존 1열 상품 목록과 상시 판매를 3열 스크롤 카드형 일일 상점으로 변경했다. 최신 참고 이미지에 따라 상단 탭은 **상점 / 인벤토리 / 캐쉬** 세 개다. 상점 탭은 일일 판매, 인벤토리 탭은 기존 보유 상품의 장착·해제를 담당한다. 캐쉬 상점은 등록된 결제 상품이 없어 준비 중 안내를 제공하며 로벅스 결제 연결은 별도 작업 브랜치에서 준비 중이다.

StarterGui.SessionHUD.ShopPopup에 카드 템플릿, 상세 창, 세 탭, 타이머를 편집 가능한 인스턴스로 저장했다. 제목은 중앙의 '상점'으로 고정하고 닫기 버튼은 상단 오른쪽, 일일 갱신 타이머는 하단 왼쪽에 배치했다. 런타임은 카드 템플릿을 복제하고 상태를 바인딩한다. 카약·패들 모델, 기존 승인된 승리 애니메이션의 캐릭터 미리보기, 칭호 텍스트를 재사용한다. 구매 후에도 해당 카드는 유지되며 '보유 중'으로 표시한다. 신규 아트 생성은 없다.

최신 UI 변경은 ApplyShopNavigation.studio.luau로 기존 UI에 적용했다. ShopNavigation.client.luau의 실행 검사 11개와 실제 화면 캡처를 확인했다. Roblox 저장 버전 18이며 미게시다. 가격·추첨·구매 판정은 변경하지 않았다.

## 구조와 데이터

- ShopCatalog: 기존 Id / Rarity / Category / Price / Currency / Active / PaymentType을 재사용한다. IsDailyShopEligible, ShopWeight만 추가했다. 기본 지급, 비활성, 승인되지 않은 외형은 후보에서 제외한다.
- 기존 상품 rows의 선택적 8번째 값 false로 일일 판매에서 제외하고, 9번째 값으로 개별 추첨 가중치를 지정한다. 승리 DT는 선택적 IsDailyShopEligible / ShopWeight를 읽는다. 이벤트·보상 전용 상품은 해당 플래그를 false로 설정한다.
- ShopRotationSelector: KST 날짜 구간 계산 및 결정적 가중 추첨. 안정적인 ID 정렬 후 날짜 seed로 **희귀도를 먼저**, 해당 희귀도 내 상품을 ShopWeight로 추첨한다. 상품 개수가 많은 등급이 희귀도 확률을 부풀리지 않는다. 중복을 제거하고 카테고리 최소·최대를 적용한다. 전날 상품을 우선 피하되 최소 수량을 위해 필요하면 재사용하고, 후보가 부족하면 최대 제한을 완화한다. 전체 후보가 8개 미만이면 가능한 상품만 제공한다.
- ShopRotationRepository: 날짜별 Rotation:<시작 Unix 시각> 키. Version / RotationID / StartsAt / EndsAt / ItemIds 저장. 기존 확정 기록은 재추첨하지 않는다. UpdateAsync가 먼저 저장된 기록을 반환하므로 동시 확정 경쟁과 응답 유실 후 재시도에서도 동일 목록을 채택한다. 전날 기록 읽기에 실패해도 임의 확정을 하지 않는다.
- DailyShopService: 서버 캐시, 단일 갱신 작업, 실패 cooldown, 시간 경계 검증. 요청마다 DataStore를 읽지 않는다.
- PaddleShop: 서비스 초기화 및 확정 목록을 ReplicatedStorage.PaddlePanic의 DailyShopRotation JSON 속성으로 복제한다. 서버마다 5초 간격 날짜 검사를 하므로 MessagingService에 의존하지 않는다. 자정 이후 새 목록을 가져오는 동안 이전 목록 구매는 즉시 거부한다.
- PaddleData: 실제 코인 차감 직전에 일일 판매 정책을 검사한다. 기존 세션 잠금, 구매 중 잠금, 코인·소유권·영수증 원자 저장, 불확실한 저장 재시도 경로를 유지한다. 정책이 준비되지 않았으면 구매를 차단한다. 장착·해제에는 판매 기간 제한을 적용하지 않는다.
- PaddleShopClient: 서버가 준 종료 시각과 GetServerTimeNow로 타이머를 계산하고 복제 속성 변경 시 목록을 교체한다. 서버 검증이 최종 권한이며 클라이언트는 추첨하거나 가격을 전달하지 않는다.

가격, 기존 구매 기록, 인벤토리 ID와 프로필 Version=2는 변경하지 않았다.

## 설정

ServerScriptService.ShopRotationConfig:
- ItemCount=8, UtcOffsetSeconds=32400, ResetHour=0, PeriodSeconds=86400.
- RarityWeights: Common 40 / Uncommon 30 / Rare 20 / Epic 8 / Legendary 2.
- DefaultCategoryMax=3. Kayak와 Paddle은 최소 1·최대 3, Victory는 최소 0·최대 3. CategoryLimits로 기존 카테고리만 설정한다.
- AvoidPrevious=true, SeedSalt=7301, DataVersion=1.
- StoreName=PaddleDailyShop_v1, StudioStoreName=PaddleDailyShop_Test_v1.
- Attempts=3, RetryDelay=1초(지수 증가), RefreshCheckSeconds=5, FailureRetrySeconds=15.
- StudioSessionOnly=true: Studio 실행은 운영 기록에 접근하지 않는 세션 미리보기다. 실제 게임 서버는 항상 운영 DataStore를 사용한다. Studio에서 영속 회전을 확인하려면 false로 설정해 별도 테스트 저장소를 사용한다.
- 일정·데이터 버전·저장소 이름 변경은 운영 서버 전체에 일관되게 배포한다. 확정된 당일 상품 목록을 교체하는 용도로 설정을 변경하지 않는다.

## 재현 가능한 검증

- Tests/DailyShop.studio.luau: Studio Edit에서 실행. 별도 복제 모듈과 메모리 저장소를 생성하며 운영 데이터를 건드리지 않는다. 날짜 변경·강제 다음 날 갱신, 특정 희귀도, 후보 부족, 경쟁 확정, 저장 실패·응답 유실, 구입 경계, 재접속과 중복 차감을 검사한다. 49개 통과.
- Tests/DailyShopPersistence.studio.luau: 별도 테스트 DataStore의 고유 키로 실제 저장·재로드 검사. 쓰기와 재로드 성공, Play 종료 후 새 읽기로 같은 기록 유지 확인. 운영 키에는 쓰지 않았다.
- Tests/DailyShopIntegration.client.luau: Studio 전용 클라이언트 테스트 훅. StarterGui.SessionHUD를 DailyShopTestHUD로 복제하고, 해당 이름을 대상으로 하는 컨트롤러 복제본 뒤에 붙인다. 서버 런타임 Script에서 PaddleData.store==nil을 확인한 뒤 테스트 세션에만 10,000 코인을 부여한다. 12개 UI·구매 검사 통과.
- Tests/VictoryData.studio.luau: 테스트용 판매 정책을 주입해 기존 승리 데이터·구매·저장 회귀 162개 통과. VictoryPersistence 테스트에도 동일한 정책 주입을 반영했다.
- 동일 희귀도 가중치에서 Common 상품 100개 / Legendary 상품 1개로 2,000회 추첨: Legendary 990회. 상품 개수에 따른 희귀도 확률 편향 방지 확인.
- 3열·8개 카드, 세로 스크롤, 두 탭, 상세/확인/보유/장착, 만료 목록 숨김을 실행 확인했다. 카약·패들 모델 및 승인된 승리 애니메이션 재생을 화면/실행 상태로 확인했다.
- Tests/DailyShop.results.json에 결과를 기록했다.
- Studio 편집본은 Roblox 클라우드 버전 17에 저장했다. 게시하지 않았다.

## 제한 및 다음 확인

### 2026-12-03 고정 카드 배치 및 인벤토리

- 상점/인벤토리/캐쉬 상단 탐색 유지. 일일 상품은 스크롤 없는 8개 고정 슬롯: 카약 1, 패들 2, 승리 이모트 5. StrictCategoryLimits=true에서 종류별 상한은 완화하지 않으며 부족한 칸은 숨긴다. 현재 판매 가능 이모트 1개이므로 실제 표시 수는 4개다.
- 이미 DataStore에 확정된 당일 목록은 재추첨하지 않는다. 새 구성은 다음 목록 생성부터 적용되며 UI는 기존 목록에서도 슬롯 종류와 개수에 맞는 상품만 표시한다. 운영 저장소 키와 데이터는 변경하지 않았다.
- 인벤토리는 보유 아이템만 4열로 표시하고 빈 슬롯/테두리를 만들지 않는다. 이름 검색과 기존 DT 카테고리 순환 필터를 제공한다. 상세 보기와 장착은 기존 동작을 유지한다.
- 상점 이모트 프리뷰는 고정 방향으로 표시한다. 렌더러의 fixedOrientation은 상점에서만 활성화해 승리 연출의 원래 회전은 유지한다. 기존 RigR6가 없으면 플레이어 외형을 R6로 변환해 미리보기에 사용한다.
- 편집 가능한 StarterGui 구조는 ApplyShopNavigation → ApplyDailyShowcase → ApplyInventoryLayout 순으로 재현한다. 런타임에서는 기존 템플릿 복제와 값/상태 바인딩만 한다.
- 검증: 격리 HUD 실행 34개, 36개 이모트의 고정/기존 방향 렌더링 72개, 일일 서비스 회귀 49개, 고정 종류 추첨 100 seeds 및 부족/전날 재사용 시나리오 통과. 실제 화면 확인 완료. 이번 수정에서 유료 구매 및 실제 모바일 단말 검증은 수행하지 않았다.
- Git 격리는 codex/shop-navigation worktree를 사용했다. Studio는 연결된 인스턴스의 테스트 HUD 복제본을 사용했으며 독립된 두 번째 Studio 인스턴스는 아니다.

실제 두 운영 서버를 동시에 띄우는 검사는 수행하지 않았다. 공유 저장소 경쟁은 모의 UpdateAsync 충돌로, 영속성은 실제 테스트 DataStore 쓰기·재로드로 각각 검증했다. 운영 일일 목록과 플레이어 실제 프로필에는 테스트 쓰기를 하지 않았다. 실제 모바일 단말 조작은 검증하지 않았다.

기존 rbxassetid://203785492의 에셋 타입 불일치 경고가 출력되며, 이번 상점 변경에서는 해당 외부 리소스를 수정하지 않았다. 캐쉬 결제 상품 및 영수증 처리 추가는 별도 작업이다.

작업은 codex/shop-card-layout 전용 worktree에서 수행했으며 Studio 적용·실행 검사는 연결된 Studio 한 인스턴스를 사용했다. 운영 게시와 Git 원격 push는 수행하지 않는다.

상점 이모트의 일반 애니메이션 카메라가 +Z(등 뒤)에 있던 문제를 -Z 정면 카메라로 수정했다. 정면 방향 내적 검사와 실제 화면을 확인했고 Studio 클라우드 버전 21에 저장했다. 게시하지 않았다.

### 하단 혼합 상품 구성 후속 변경
하단 5칸은 아우라(Aura), 트레일(Trail), 이모트(Victory/Emote) 공통 후보에서 희귀도 가중치로 무작위 선정한다. 카약 1개, 패들 2개, 혼합 최대 5개로 총 8칸을 유지한다. CategoryGroups의 합계 제한은 상단 상품 부족 시에도 하단이 5개를 초과하지 않게 한다. 기존 확정 목록은 재추첨하지 않는다.
현재 Aura/Trail 4종은 ShopAssets 에셋이 없어 IsDailyShopEligible=false이며 임의로 활성화하지 않았다. 승인된 에셋 연결 후 새 목록부터 등장할 수 있다. 검증: 추첨 100 seeds, 재현성, 후보 부족, 하단 상한, 일일 회귀 49개, 기존 UI 34개 및 혼합 슬롯 바인딩 검사를 수행했다.

카약·패들 등 비이모트 3D 미리보기는 자동 회전하며 이모트만 정면 고정한다. ShopPopup.PreviewRotationSpeed 속성(기본 초당 30도)으로 속도를 조절한다. 숨겨진 카드/창은 회전 업데이트하지 않는다. ApplyShopReadability.studio.luau는 기존 UI 작성 스크립트 이후 실행하며 글자 크기와 공간 배치를 확대한다. UI 검사 37개 통과 및 화면 확인 완료.
