# 맵 소개 및 레이스 로딩 — 2026-12-03

## 동작
기존 RoundManager를 확장했다. 맵 투표 → Revealing(1.2초) → Preparing → Loading → Preview(2.7초) → Starting(기존 3초) → Playing 순서다. 별도 라운드 상태 관리자는 만들지 않았다.

- LoadingConfig에서 최소 소개 시간(3초), 맵 준비 제한(45초), 참가자 대기 제한(25초), 리소스 로딩 제한(20초), 스트리밍 제한(8초), 카메라 시간을 조정한다.
- Preparing은 비동기 실행하며 오류·제한시간 초과는 LoadFailed 안내 후 기존 reset으로 정리한다. PaddleMaps는 수면 생성 도중 중단되어도 복제 맵과 Terrain 스냅샷을 정리할 수 있게 한다.
- PaddleLoading은 실제 배정된 솔로/듀오 참가자만 추적한다. 라운드 토큰이 맞는 1회 응답만 수락하며 이전 토큰·중복·비참가자 응답은 무시한다. 퇴장자는 대기 인원에서 제거한다.
- 모든 참가자가 Ready/Degraded를 응답하거나 서버 제한시간에 도달하면 진행한다. 로딩 실패한 리소스는 표시하고 강제 퇴장시키지 않는다. 응답 없는 참가자도 제한시간 후 함께 시작한다.
- 맵·물·모드·기믹·카약 초기화가 끝난 뒤 LoadingMapReady를 공개한다. 고정 리소스 ID 목록을 PreloadAsync로 하나씩 처리하여 처리 개수/전체 개수를 표시한다. 처리 완료 수는 성공 개수가 아니며 실패/지연 문구를 함께 표시한다. 맵 생성과 스트리밍은 퍼센트로 환산하지 않는다.
- 로딩과 카메라·카운트다운 중에는 카약을 고정하고 물리 갱신·패들 입력·레이스 판정을 막는다. 실제 시작 시 startsAt과 레이스 샘플을 다시 설정한다.

## UI 및 3D 트랙
StarterGui.MapIntroHUD는 Edit 모드에서 제작된 전용 ScreenGui다. BuildMapIntroUI.studio.luau는 최초 구성용이며 이미 존재하면 중복 생성하지 않는다. 런타임은 기존 UI를 갱신하고 HazardTemplate을 복제한다.

사용자 선택에 따라 대표 사진 대신 실제 전체 코스의 3D 미리보기를 사용한다. PaddleTrackPreview가 선택된 맵의 수면·강둑·일부 풍경을 축소 복제한다. Terrain 자체 대신 원래 수로 파트의 범위와 맵 WaterColor를 사용한다. 실제 경기 맵을 수정하지 않는다. 맵당 약 391~649개 파트를 확인했으며 PreviewPartLimit는 풍경의 상한 예산이다. 필수 수면·강둑은 예산보다 많더라도 보존한다. 미리보기는 해당 라운드에만 ReplicatedStorage에 유지한다.

ViewportFrame의 카메라는 전체 코스를 담도록 가로세로 비율에 맞춰 거리 계산 후 천천히 회전한다. PC/태블릿과 세로 휴대폰 배치, 테마색, 굵은 글꼴, 둥근 패널, 진입 페이드를 적용했다.

## 맵 데이터
기존 ServerStorage.Maps 모델의 Attributes를 확장했다. 12개 맵에 MapId, DisplayName, ThumbnailImageId(빈 값 유지), Description, Objective, Hazards(JSON), ThemeColor(Color3), GameplayTips(JSON)를 등록했다. 사진 업로드는 성공하지 않았고 이후 사용자가 3D 트랙을 선택해 중단했다.

MapIntroduction.fromMap은 신규 맵의 기존 속성과 실제 Kind 기믹을 읽으므로 UI 코드 수정이 필요 없다. 설명과 팁을 지정하지 않으면 일반 항로 안내를 제공한다. Hazards 항목은 Icon/Name/Description이다. 기존 맵의 저장된 소개를 바꾸려면 모델 속성을 수정한다. 예시 문구의 미구현 회전 통나무는 WildRiver 소개에 추가하지 않았다.

## 전경 카메라
각 맵에 IntroCameraPoints 폴더를 만들고 Anchored=true, CanCollide=false, Transparency=1인 Part를 넣는다. Order 숫자 속성 순서와 각 Part의 CFrame 방향을 사용한다. 최소 2개가 필요하며 없으면 출발 지점을 바라보는 두 전경을 계산한다. 기본 배포에서는 이 출발 전경을 사용한다. 2.7초 연출의 마지막 0.45초는 캐릭터 뒤로 보간하고 기존 플레이어 카메라에 제어권을 반환한다.

## 검증
- Studio 문법 검사 및 실제 RoundManager의 9개 시간·오류 경계 검사 통과.
- 실제 솔로 Egypt/Chaos 라운드: 준비 → 로딩(약 4.55초) → 전경 → 카운트다운 → Playing 확인.
- 실제 2클라이언트 DUO: 두 번째 클라이언트 시작을 8초 지연, 2/2 준비 후 진행. 같은 듀오 카약, 시작 전 고정, 타이머 초기화, 두 클라이언트 UI 종료·Custom 카메라 복귀 확인.
- 실제 2클라이언트 타임아웃: 두 번째 로딩 스크립트를 120초 지연, 테스트용 6초 정책에서 1/2 준비로 진행. 이전 라운드 토큰으로 보낸 응답이 준비 인원에 포함되지 않음.
- 12개 전체 코스 미리보기 생성 검사 통과.
- 데스크톱, iPhone 17 Pro 세로, iPad Pro M5 가로 화면 확인. 게임 방향 설정은 Sensor이며 테스트 후 기본 뷰포트를 복원했다.
- 기존 사운드 에셋 203785492, 911863037, 9114057128에서 타입/존재 오류가 관측됐다. 이번 범위에서 기존 사운드를 교체하지 않았으며 Degraded 처리로 진행했다.
- 실제 모바일 하드웨어 성능과 운영 서버 네트워크 지연은 미검증.

Tests/MapIntroduction.results.json에 검증 요약을 기록했다. LoadingFlow.studio.luau는 Edit 모드에서 실행한다. 다인 테스트는 임시 IntroTest RemoteEvent와 클라이언트 검사 스크립트를 설치하고 서버 끝에 .hook.luau를 임시 추가한 뒤 StudioTestService:ExecuteMultiplayerTestAsync(2,{name="MapIntroduction",timeout=false/true})로 실행했다. Player2 로딩 스크립트 앞의 8초/120초 지연도 테스트 전용이며 검증 후 모두 제거했다.

## 작업 환경과 Git
소스 작업은 codex/vote-profiles(31242f1) 기반의 별도 codex/map-introduction worktree에서 진행했다. Studio 적용은 사용자가 현재 테스트 종료 후 적용하도록 승인한 기존 Place에서 MCP로 수행했다. 별도 Studio 인스턴스라고 주장하지 않는다.

작업 시작 시 기본 checkout의 master는 최초 커밋이 없었다. 구현 완료 직전 main(cac6615)과 origin/main(9c8e366)이 생성되어 최초 보고에서는 통합을 보류했다.

이후 사용자의 명시적 병합 요청에 따라 main 기반의 별도 통합 worktree에서 독립 이력을 연결하는 병합을 준비했다. main 트리를 기준으로 3d22add의 이번 작업 변경분만 반영했으며 기존 수영 속도 변경과 다른 시스템은 보존했다. 서버 연결은 main의 기존 Source/PaddleServer.luau에 적용했고 PaddleServer.server.luau를 중복 추가하지 않았다. 이전 작업 이력의 상점·승리 시스템 등은 이번 병합에 포함하지 않았다. 원격 푸시는 수행하지 않는다.

통합 검증은 변경분 검토, 서버 소스 문법 검사, RoundManager 9개 경계 검사와 기존 main 물리 파일 동일성 검사다. 앞서 기록한 솔로·다인 플레이테스트는 Studio 구현에서 수행한 결과이며 Git 통합 후 전체 플레이테스트를 다시 실행했다는 뜻은 아니다.

Roblox Place 99998777309065에 버전 28로 저장했다. 게시하지 않았다.
