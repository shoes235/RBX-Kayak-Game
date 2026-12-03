# 개그 카약 — 2026-12-03

## 범위와 적용

사용자가 검토 화면 Group1~5의 14종을 승인한 후 ShopAssets에 적용했다. 기존 `kayak_duck`(Epic, 1,200코인)은 그대로 유지한다. 신규 ID는 요청한 `KAYAK_*` 14종이다. 가격은 Common 300, Rare 800, Epic 1,200, Legendary 2,500코인이다. 기존 유료 Common 카약이 없어 300코인으로 설정했고, 나머지는 기존 희귀도 가격을 재사용한다.

`MemeKayakCatalog`가 기존 ShopCatalog에 항목을 추가한다. 기존 일일 상점의 카약 1개 제한, 희귀도 추첨, 서버 구매·중복 방지·인벤토리·장착·저장·ViewportFrame 미리보기를 재사용한다. IconAsset는 기존 3D 미리보기 fallback을 사용하도록 빈 문자열이다. 판매 가능 여부는 승인된 ShopAssets 모델 존재 여부에 연결된다.

## 물리와 연출

실제 Hull(4.3 × 1.15 × 11.5), 좌석(0, 0.68, ±1.8), 캐릭터 질량 및 패들 시스템을 유지한다. SoloSeatConfig/DuoSeatConfig는 **외형 모델 안의 좌석 기준점**이며, 물리 좌석을 이동하지 않고 외형의 offset을 계산한다. 듀오를 위해 메시를 확대하지 않는다. 외형은 Massless, 비충돌·비접촉·비질의이며 EnableFluidForces=false로 공기력도 차단한다.

클라이언트 효과는 최대 30Hz, 카메라 160stud 이내, Playing 상태에서만 갱신한다. 바나나의 작은 탄성 변화, 상자 날개/테이프, 악어 꼬리, UFO 원반/조명 회전, 욕조 거품 3개를 처리한다. 장착 교체·라운드 종료·전복·거리 이탈 시 상태를 정리한다. 변기는 기존 내장 물소리를 빠르게 재생한다. 같은 강도의 연속 충돌도 재생되도록 PaddlePhysics에 LastImpactAt 메타데이터만 추가했다. 충돌 강도나 물리 응답은 바꾸지 않았다.

## 파일과 Studio 위치

| 파일 | Studio 위치/역할 |
| --- | --- |
| Source/MemeKayakCatalog.luau | ReplicatedStorage.PaddlePanic.MemeKayakCatalog |
| Source/ShopCatalog.luau | 기존 카탈로그에 등록 호출 1개 추가 |
| Source/PaddleCosmetics.luau | ServerScriptService; 외형 offset·장식 Motor6D·충돌음 |
| Source/PaddlePhysics.luau | 충돌 발생 시각 속성 추가 |
| Source/MemeKayakEffects.client.luau | StarterPlayerScripts.MemeKayakEffects |
| Source/Assets/MemeKayaks.json | 승인 모델의 메시 ID·변환·재질·색·속성 |
| Source/RestoreApprovedMemeKayaks.studio.luau | JSON을 명시한 대상 폴더로 복원하는 Edit 전용 함수 |
| Source/InstallApprovedMemeKayaks.studio.luau | 최초 검토 모델을 ShopAssets로 복제한 설치 기록 |

검토용 MemeKayakReview/MemeSeatedReview는 ServerStorage에 보관하여 실제 플레이어에게 복제하지 않는다.

JSON 복원은 반환 함수를 `restore(jsonText, destinationFolder)`로 호출한다. 기존 같은 이름 모델이 있으면 중단하므로 덮어쓰지 않는다. 새 프로젝트에서는 카탈로그를 require하기 전에 ShopAssets를 복원한다. 원본 geometry/texture는 Roblox 자산 ID에 의존한다. 시스템 전용 생성 메타데이터는 JSON에 보존하되 쓰기 권한이 없는 속성은 복원하지 않는다.

Source는 기존 프로젝트 정책대로 검토용 사본이며 자동 동기화는 없다. 기존 일일 상점 등 Studio 구현은 로컬 사본보다 최신이므로, 관련 없는 Studio 스크립트를 오래된 로컬 전체 파일로 덮어쓰지 않는다.

## 검증

- 2클라이언트 SOLO 14종: 기본 227개 검사 통과.
- 2클라이언트 DUO 14종: 기본 241개 검사 통과.
- 각 스킨의 구매, 정확한 차감, 중복 구매 거부, 소유권, 실제 패들 입력, 충돌, 좌석 기준점, Hull/질량/무게중심, 3D 미리보기와 해제를 검증했다.
- 데이터 검사 280개, 일일 로테이션 522개 표본 및 프로필 쓰기 48회를 확인했다. 실제 일일 상점 선택기에서 14종 모두 선택되는 날짜를 확인하고, 카약 1개 제한·판매 기간·미보유 장착 거부·저장 직렬화·새 Data 인스턴스 복원을 검사했다.
- 실제 별도 DataStore `PaddleMemeKayak_Test_v1`의 UUID 테스트 키에 14종 구매를 저장했다. **다른 RunMode 실행 세션**에서 보유 목록·영수증·84,400코인·UFO 장착 복원을 확인했다. 실제 사용자 프로필이나 운영 저장 설정은 변경하지 않았다. 테스트 플레이어 객체 기반 검증이며 게시된 서버로 실제 계정 재접속한 검증과는 구분한다.
- JSON 복원 후 14모델·38파트의 크기, 위치, 메시/텍스처, 색, 재질, 투명도, 물리 플래그 일치를 확인했다.
- 총 35 MeshPart, 45,184면. 개별 스킨은 1,608~4,498면이다. 욕조 거품을 포함한 전체 파트는 38개다.
- Group*.jpg는 승인 외형이다. Solo*.jpg/Duo*.jpg는 실제 클라이언트에서 수집한 R6 좌석/패들 좌표를 동일한 물리 좌석 배치에 복원한 Edit 검토 화면이다. 라이브 레이스 스크린샷으로 혼동하지 않는다.
- 연속 낙수 테스트의 fixture를 보완했다: 실제 Humanoid Swimming 안정화 대기, 배와 탑승자 전체의 동일 delta 이동, Ragdoll 전 assembly 속도 초기화, 깊은 물/주변 장애물 검사. 물 검사 박스가 수면 8stud 아래 Baseplate 상면에 닿는 오탐도 수정했다. 게임의 낙수 규칙은 변경하지 않았다.
- 최종 Native Play SOLO 14종: 통합 257개와 스킨당 낙수/복구 28개 검사가 통과했다. 기본/외형 clone의 동일 물리 시간 간격에서 추진 응답과 회전을 비교했다. 실제 레이스의 패들 입력 검사는 별도로 수행했다.
- 4클라이언트에서 4개의 서로 다른 개그 외형 동시 사용과 기능 검사를 통과했다. 초기 2초 샘플은 클라이언트별 약 1~11FPS로 낮았다. 단일 Native Play의 실제 초밥 사용 중 2초 샘플은 52.76FPS였다. 다중 Studio 실행의 측정값을 게시 서버/실기기 성능 보장으로 해석하지 않는다.
- 일부 다중 테스트는 Studio 로그에서 결과 전달 4초 timeout이 확인됐다. 대량 좌석 좌표를 최종 보고에서 제외하고 서버의 완료 로그도 보존한다. 최종 DUO 서버 로그에서 ok=true 및 통합 271개 완료를 확인했다. 스킨당 낙수/복구 검사는 37개이며 전체 14종 루프를 완료했다. 로그 문자열 길이 제한으로 원문은 일부만 기록되어 별도 요약과 함께 보존한다.
- 공기력 차단 설정을 추가한 뒤 최종 Native Play에서 14종 통합 257개 검사를 다시 통과했다.
- 최종 4클라이언트 비교는 욕조·악어·상자·UFO를 함께 사용했다. 10초 워밍업 후 신규 외형 14.88~15.02FPS, 같은 세션의 기본 외형 14.75~14.99FPS였다. 이 측정 범위에서 외형 추가에 따른 프레임 저하는 관찰되지 않았다. 전체 게임/여러 Studio 프로세스의 총 메모리이며 스킨 단독 메모리로 해석하지 않는다.

## 실행 환경과 통합 상태

격리 worktree `codex/meme-kayaks`에서 작업했다. 초기 기반 `codex/vote-profiles`에서 새로 생성된 `main`의 `7f25093`까지 fast-forward했다. 현재 Studio 사용은 사용자 예외 승인을 받았고 GUI 조작 없이 Studio MCP와 StudioTestService를 사용했다. 클라이언트 테스트는 실제 Roblox 클라이언트 프로세스로 실행했다.

테스트 전용 서버 hook, RemoteEvent, 클라이언트 실행기, ServerStorage 테스트 모듈을 제거하고 운영 스크립트 6개의 구문 및 승인 모델 14종/38파트 플래그를 확인했다. Place 99998777309065의 **클라우드 저장 버전 31**에 저장했으며 게시하지 않았다. 통합 대상은 main이고 원격 push는 수행하지 않는다. Git 커밋/병합 결과는 저장소 이력과 최종 작업 보고로 확인한다.
