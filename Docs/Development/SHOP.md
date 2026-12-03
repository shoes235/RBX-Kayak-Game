# 상점 구현 진행 기록 — 2026-12-03

## 현재 상태

방향 변경: 승리 연출 카테고리를 승리 이모트로 변경했다(저장 슬롯 ID Victory 유지). 종이 폭죽·트로피 상품은 판매 중지하고 기존 ID를 보존했다. 새 victory_cheer(양팔 환호, 500코인), Trail 2종(푸른 물빛 400/무지개 1,000), Aura 2종(민트 800/황금 1,500)을 카탈로그에 추가했다. 생성 애니메이션은 116160781162495이며 Workspace.WearableReview에 실제 Trail/ParticleEmitter 템플릿과 함께 승인 대기 중이다. 아직 ShopAssets에 옮기지 않아 서버는 구매를 AssetPending으로 거부한다.

PaddleShopWearables.client.luau는 승인된 템플릿만 재생하며 카약 소유자 트레일, 개인 아우라, Results의 1위 환호를 담당한다. 기존 폭죽·트로피 자동 연출은 제거했다. 데이터 테스트 9개(동시 슬롯·차감·모의 저장 재접속·개별 해제·폐기 상품 판매 차단·기존 ID 유지)와 변경 소스 구문 검사를 통과했다. 새 외형의 실제 플레이테스트와 애니메이션 동작 검증은 승인 후 진행해야 한다. 검토 이미지의 환호 자세는 생성된 KeyframeSequence의 2.47초 포즈를 표시한 것이다.

이펙트 후속 제작: Workspace.ShopEffectsReview에 Bubbles/Rainbow/GhostMist/Confetti/Trophy 검토 자산을 제작했다. 3D 기포·7색 띠·연기 입자·28개 종잇조각을 ReviewRenderer로 실제 재생해 캡처했다. Source/ShopEffectRenderer.luau는 이 검토 재생기의 소스이며 아직 게임 클라이언트에 연결하지 않았다. 트로피 신규 생성 자산은 118791755739289이다. 5종 모두 Approved=false, 사용자 시각 승인 대기이며 ShopAssets 판매·장착 자산에는 미적용이다.

최신 패들 상태: 사용자 승인 후 나무(WoodPaddle, 250코인)·야광(GlowPaddle, 700코인)·황금(GoldPaddle, 1,500코인)을 ShopAssets에 등록했다. 검토 원본을 보존하고 복제본의 Shaft·손 Attachment·용접·Massless·비충돌을 연결했다. 세 상품 각각 실제 두 클라이언트로 22검사를 통과했으며 솔로 6회·듀오 12회 스트로크를 확인했다. 결과는 Tests/PaddleIntegration.results.json이다. 카약 5종과 패들 4종이 적용됐으며 남은 아트 작업은 이동 이펙트·승리 연출이다. 실제 DataStore 재접속 검증은 별도 미완료다.

후속 검증: 얇아진 바나나 영구 메시로 StudioTestService 실제 2클라이언트 22검사를 통과했다. 구매·중복/미보유 거부·정확한 차감·17상품 목록·솔로/듀오 개인별 패들·75% 두께·양손 IK·비충돌/Massless·해제를 확인했다. 솔로 6회, 듀오 12회 스트로크가 서버에 반영됐다. 결과는 Tests/BananaIntegration.results.json이다. 테스트용 후크·모듈·리모트·클라이언트는 제거했으며 실제 사용자 저장은 하지 않았다.

2026-12-03 추가: 승인된 통바나나를 `paddle_banana` / 왕바나나 패들 / Epic / 1,000코인으로 등록했다. 사용자 승인에 따라 가로 길이를 유지하고 높이를 75%로 줄인 영구 메시로 교체했다. `Source/Assets/BananaThin.glb` (2,198 삼각형), Roblox 모델 112318489666987 버전 2, 메시 140639260568443, 기존 텍스처 118289726931093을 사용한다. 모델 크기는 약 11.855×4.808×3.332 studs다. 가져오기 회전·UV를 보정한 로컬 MeshPart를 사용하므로 패키지 재삽입본과 배치·텍스처 설정이 다르다. 기존 두꺼운 장착 자산은 ServerStorage.BananaPaddleBeforeThin에 보존했다.

바나나 구매 테스트에서 세션 코인 5,000→4,000, 중복 구매 Owned 거부, 해제·재장착과 실제 솔로 캐릭터 장착을 확인했다. 두께 수정 후에는 편집 환경에서 외형·영구 MeshId·용접·비충돌·Massless·손잡이 Attachment를 확인했다. 수정 후 실제 주행 및 듀오 동작은 아직 재검증하지 않았다. 기존 테스트 후크는 제거했다. 다른 패들 3종은 여전히 시각 승인 대기다.

카탈로그·서버 거래·프로필 저장 확장·UI·외형 적용 코드를 Studio 편집 데이터와 로컬 Source에 반영했다. **상품 외형 제작 및 전체 플레이테스트는 완료되지 않았다.**

Place 99998777309065의 클라우드 버전 8로 저장을 확인했다. 게시는 하지 않았다. 로컬 rbxl 파일은 이번 클라우드 저장으로 갱신되지 않는다.

후속 작업: 사용자 승인 후 신규 카약 메시 5종을 ShopAssets에 등록하고 클라우드 버전 11로 저장했다. 게시는 하지 않았다. 기본 카약·기본 패들·칭호와 신규 카약 5종을 사용할 수 있다. 나머지 패들·이펙트·승리 연출은 외형 승인 및 적용 대기다.

- 초기 16개 상품, 6개 카테고리. 감정 표현은 지정 상품이 없어 빈 카테고리다.
- 가격은 요청값 유지. 현재 솔로 완주 40~55코인 기준 대략 5~75회 완주에 해당한다.
- 희귀도는 표시만 변경하며 물리·속도·보상 수치에 관여하지 않는다.
- 모델이 없거나 Approved 속성이 true가 아닌 신규 상품은 서버에서 구매·장착을 거부한다. 기존 기본 카약·패들은 재사용한다.
- 최초 자동 생성 실패 후 새 메시 5종을 생성했고 2026-12-03 사용자 승인을 받았다. 기존 Part 카약 초안은 적용하지 않았다.
- Workspace.ShopReviewV2 원본은 보존했다. 검토 영역은 게임에서 X축으로 10,000 studs 떨어져 있다. 승인된 복제본만 ShopAssets에 Approved=true로 등록했다.
- 외형 길이: RacingKayak 17, LogKayak 10, DuckKayak 13, GhostKayak 16, PirateKayak 19 studs. HullOffset으로 탑승 위치에 외형을 맞추며 물리 좌석은 이동하지 않는다.
- 신규 생성 모델 참조(결제 상품 ID 아님): Racing 90631769850347, Log 108988201361372, Duck 114860902654278, Ghost 78699802540882, Pirate 108080889756394.

## 구조

| 파일 | 역할 |
| --- | --- |
| ShopCatalog.luau | 상품, 카테고리, 희귀도, 가격, 참조, 판매 상태와 정렬 |
| PaddleData.luau | 기존 코인 프로필을 Version 2로 이관, Owned/Equipped/Purchases 저장 |
| PaddleShop.server.luau | 요청 속도 제한, 준비 상태, 모델 승인 여부 및 서버 거래 진입 |
| PaddleShopClient.client.luau | 템플릿 복제, 필터, 미리보기, 구매 확인, 보유·장착 표시 |
| PaddleCosmetics.luau | 소유자 기준 카약 외형, 개인 패들 템플릿 선택 |
| PaddleCosmeticEffects.client.luau | 이동 이펙트, 1위 연출, 칭호 |
| BuildShopUI.studio.luau | 기존 팝업 스타일을 재사용하는 편집 가능한 UI 구성 |
| PrepareShopAssets.studio.luau | 기존 기본 외형 및 칭호 템플릿 구성 |

PaddleVisualServer는 위 외형 모듈을 호출한다. PaddleSessionClient는 팝업의 실제 크기를 기준으로 화면에 맞춘다. 기존 물리·조작·레이스 판정 소스는 변경하지 않았다.

## 저장 및 거래

- 기존 PaddleCoins_v1 저장소와 키를 유지한다. 숫자 코인·Version 1 프로필을 Version 2로 읽는다.
- 코인 차감, 소유권, 구매 시각·가격, 즉시 장착을 yield 없이 갱신하고 동일 스냅샷으로 저장한다.
- 중복 구매·미보유 장착·비활성 판매·코인 부족·알 수 없는 결제 방식은 거부한다.
- 저장 중에는 다른 거래를 거부한다. 응답 유실이나 저장 실패 시 환불하지 않고 저장 대기로 유지하여 중복 차감과 무료 지급을 방지한다. 기존 자동 저장이 재시도한다.
- 서버가 종료되기 전 저장이 끝내 실패하면 마지막 확정 저장 이후 데이터는 유실될 수 있다. UI는 이를 저장 완료로 표시하지 않는다.
- StudioSessionOnly=true는 유지했다. 플레이테스트 코인은 실제 사용자 데이터에 쓰지 않는다.
- Robux ID를 만들지 않았다. PaymentType/Currency 필드는 준비했지만 실제 receipt 처리 구현 전에는 Robux 거래를 거부한다.

## 외형 계약

ShopAssets 아래 Asset 이름을 참조한다. 신규 아트는 사용자의 시각 승인 후 Approved=true로 등록한다.

- 카약 Model: pivot은 Hull 원점, 전방 -Z. 기존 4.3×1.15×11.5 Hull과 좌석은 유지한다. 외형만 massless·비충돌 파츠로 용접한다. SeatMode 속성 Solo/Duo로 전용 장식을 구분한다.
- 패들 Model: 기존 Shaft, LeftGrip/RightGrip, LeftTip/RightTip와 pivot을 유지해야 기존 Motor6D·IK·물보라와 호환된다.
- Effect: ParticleEmitter. 선미 Attachment에서 이동·거리 조건에 맞춰 클라이언트가 재생한다.
- Victory: ParticleEmitter 또는 Model. 개인 FinishRank=1일 때 4초 연출한다.
- Title: 기존 편집 가능한 TitleTemplate을 복제해 표시한다.
- Thumbnail이 비어 있으면 모델 ViewportFrame을 썸네일로 사용한다. 없는 모델을 임의 이미지로 대체하지 않는다.
- 카약 스킨은 현재 카약 이름에 기록된 소유자(1번 좌석) 기준이다. 듀오 패들은 각 플레이어 장착값을 사용한다.

## 검증

- Studio 편집 환경의 메모리 저장소 테스트: ShopData 16개 통과.
- 기존 RewardData 회귀 검사: 20개 통과.
- 초기 클라이언트 검사에서 Camera 비복제 오류를 발견하고 클라이언트 Camera 생성으로 수정했다.
- 재시도 시 상품 목록 16행 생성 확인(템플릿·레이아웃 포함 자식 18개).
- UI 클릭·스크린샷은 Assistant 플러그인 실행 중 버전 변경 경고와 Target is closed 오류로 중단됐다.
- 실제 DataStore 재접속 검증은 미완료다.
- 재연결 후 실제 클라이언트에서 상점 열기 → 칭호 탭 → 구매 후 장착 → 확인으로 5,000→3,500코인 차감, 칭호 생성, 해제 후 칭호 제거를 확인했다. 실제 DataStore 쓰기는 하지 않았다. 연속 중복 요청은 RateLimited로 거부됐다.
- Studio 세션 테스트에서도 비동기 저장 알림이 '저장 완료'라고 덮어쓰던 문구를 세션 한정 안내로 수정했다.
- DataStore 읽기 권한은 확인했으나 universe-datastores.objects:update 권한이 거부됐다. API Services 설정도 미확인이다. 권한 없이 다른 실행 경로로 쓰기를 우회하지 않았다.
- StudioTestService 실제 2클라이언트에서 카약 5종을 각각 실행하여 구매·장착·중복 구매 거부·미보유 장착 거부·해제·소유자 기준 외형·솔로 6회/듀오 12회 스트로크를 확인했다. 각 실행 35검사이며 공통 검사를 중복 집계하지 않는다. Tests/ShopIntegration.results.json에 기록했다.
- 빈 카약의 5종 장착 전후 질량 39.8072509765625, 질량 중심과 루트 유지 검사를 통과했다. 긴 일괄 실행은 nil 응답으로 검증하지 못해 상품별 실행으로 나누었다.
- 별도 정지 상태 화면 검사에서 실제 캐릭터와 좌석2 더미로 탑승 배치를 확인했다. 오리·유령선·해적선 HullOffset을 보정했다. 이 화면 검사는 실제 듀오 주행 테스트와 구분한다. 파도·아바타 크기에 따른 세부 겹침은 추가 관찰 대상이다.
- 테스트용 서버 후크·RemoteEvent·Fixture를 편집 데이터에서 제거했고 PaddleServer 활성 상태를 확인했다. 실제 사용자 저장 데이터는 변경하지 않았다.

## 다음 작업

1. 패들·트로피·이펙트의 시각 승인을 받은 뒤 ShopAssets에 등록한다.
2. 남은 상품의 실제 구매·개인 패들 장착·이펙트 및 승리 연출을 검증한다.
3. 쓰기 권한과 API Services가 준비되면 별도 테스트 키로 실제 저장·재접속을 검증한다.

Git은 master에 최초 커밋이 없는 상태이며 기존 파일 전체가 untracked다. 커밋·푸시는 수행하지 않았다.

## 상품 이미지 등록과 카드 표시 (2026-12-03)

카탈로그는 모든 상품을 등록한 뒤 `ProductArt`에서 상품 ID를 찾아 `Thumbnail`, `ThumbnailRectSize`, `ThumbnailRectOffset`을 채운다. 독립 이미지의 기존 Thumbnail도 지원한다. 일일 상점과 인벤토리 카드는 같은 영역을 표시하고, 상세 보기는 기존 모델·모션을 재생한다. 이미지 등록은 상품의 활성 상태, 가격, 소유권과 독립적이다.

- Studio에서 원본 모델의 메시와 텍스처를 읽을 수 있으면 `Tools/RenderProductPixels.luau`로 256×256 RGB를 렌더한다. R6 패들 동작은 `PoseProductClip.luau`, 승리 연출은 `PoseVictoryProduct.luau`로 대표 자세를 만든다. 지원하지 않는 도형과 입자·트레일은 실제 모델 캡처 또는 원본 효과 데이터로 별도 검수한다.
- RGB 버퍼는 `Tools/pack_product_images.py`에 파일명 순서를 전달해 4열 PNG로 묶는다. 이미 정사각형 PNG인 경우 파일명을 상품 ID로 두고 `BuildProductAtlas.ps1 -InputDirectory <폴더> -OutputPng <새 파일>`의 출력 JSON을 저장한다. 좌상단부터 오른쪽으로 읽는 순서가 상품 순서다.
- 이미지와 상품별 타일을 검수한 후 ForgeGUI 무료 업로드 승인, 전송, 등록, artifact_publish, publication_status 순으로 처리한다. 게시 상태가 ready이고 Roblox 이미지 ID가 발급되면 `RegisterProductAtlas.ps1 -AssetId <숫자> -LayoutJson <배치 JSON>`으로 매핑을 추가한다. 변경된 ProductArt 모듈을 Studio 사본에 동기화한다.
- `Tests/ShopProductArt.studio.luau`로 상품 ID, 타일 중복, 활성 상품 누락을 검증한다. 실제 이미지 다운로드와 모바일 표시 상태는 별도로 플레이 모드에서 검사한다.

토스터 카약과 뒤집개 패들을 포함해 등록 상품 84종(활성 46종)의 Thumbnail을 확인했다. 기존 나무 패들 단독 이미지와 아틀라스를 함께 사용한다. 일일 카드 8개의 실제 타일과 희귀도, 사운드 설정 3종, 아이템 모델 5종의 생성·정리를 전용 Studio에서 검사했다. PC와 iPhone 13 가로 상점 캡처는 Tests/Screenshots/CatalogPC.jpg와 CatalogMobile.jpg에 있다. 테스트는 모바일 에뮬레이터에서 수행했다.
