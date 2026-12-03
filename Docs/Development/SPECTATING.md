# 팀 관전 시스템 — 2026-12-02

## 동작과 구조

- 서버 `PaddleSpectators`가 관전 진입·종료, 유효 팀 목록, 대상 전환, 추가 스트리밍 포커스를 관리한다. 진행 중인 레이스의 미완주·미DNF 카약만 등록한다. 순위가 바뀌어도 선택은 유지되며, 대상 이탈 시 고정 팀 ID 순서의 다음 팀으로 전환한다.
- 완주자는 기존 보상 정산과 물리 해제 후 관전한다. 레이스 중 접속자와 출발 시 미배정자는 자동 관전한다. 로비에서는 SPECTATE로 진입한다. 경기 중인 팀원은 관전 요청으로 이탈할 수 없다.
- DNF에서는 관전 상태를 설정하지만 라운드 결과 UI를 우선 표시한다. 모든 관전자 상태는 준비·리셋 때 초기화한다. 관전은 AFK를 바꾸지 않으므로 다음 라운드 참가를 막지 않는다.
- `ReplicatedStorage.PaddlePanic.SpectatorTeams`에 팀 ID, 팀원 표시 이름, 순위, 체크포인트를 복제한다. 기존 `RaceConfig.RankInterval` 주기를 재사용하고, 클라이언트는 진입·종료·이전·다음 요청에만 기존 Action RemoteEvent를 사용한다.
- `PaddleSpectatorCamera`는 클라이언트 카메라·표시·입력을 담당한다. 수평 속도/방향 추적, 프레임 간격 독립 지수 보간, 월드 상향 축 유지, 거리 제한, 가림 raycast를 사용한다. 대상이 없거나 스트리밍 중이면 로비를 보여 준다.
- 관전 중 캐릭터 이동을 ContextActionService로 차단하고 기존 패들 입력도 차단한다. 종료 시 입력 바인딩을 해제하고 Humanoid 기본 카메라로 복구한다. 물리·래그돌·재탑승 모듈은 수정하지 않는다.

## 편집과 설정

- `StarterGui.PaddleHUD.Spectator`: 하단 중앙 패널. Title, Team, Progress, Previous, Exit, Next를 Studio에서 직접 편집한다. `PaddleHUD.Spectate`는 로비 진입 버튼이다. 런타임 UI 생성은 없다.
- `Source/BuildSpectatorUI.studio.luau`는 초기 Edit 모드 설치 기록이다. 이미 설치된 UI에는 재실행하지 않는다.
- `ReplicatedStorage.PaddlePanic.SpectatorConfig`: 거리·줌·피치·회전 감도·보간·추적 속도 기준·가림 여백·로비 카메라 오프셋·요청 제한 간격을 조정한다.
- PC: A/← 이전, D/→ 다음, 마우스 이동 회전, 휠 줌. 모바일: 이전/다음/종료 버튼, 화면 드래그 회전, 두 손가락 핀치 줌.

## 검증 상태

- Studio 전체 LuaSourceContainer 구문 검사 통과.
- `StudioTestService:ExecuteMultiplayerTestAsync(3,"SpectatorIntegration")`에서 시작 3명 + 중도 접속 1명으로 27개 검증 통과. 결과 원문은 `Tests/SpectatorPlaytest.results.json`.
- 실제 클라이언트 RemoteEvent 왕복과 카메라/UI 상태를 확인했다. 로비 관전, 자동 매칭 재참가, 경기 중 임의 관전 차단, 정상 패들 입력, 래그돌·수면 복귀·재탑승, 중도 접속, 팀 전환, 완주 자동 관전, 관전자 게임 입력 차단, 전복 시 카메라 상향 유지, 팀원 접속 종료, 대상 없음, 관전 종료, 결과 화면, 리셋, 다음 라운드 참가, DNF를 포함한다.
- 테스트는 카약을 순차 게이트 앞뒤로 이동해 완주시키고 라운드 시간을 단축한다. 자연 주행 전체 코스, 최대 인원 부하 및 실기기 검증과는 구분한다.
- 5클라이언트 실행에서 추가 접속 단계가 결과 없이 종료된 이력이 있어 3+1 구성으로 재실행했다. 최종 3+1 실행은 정상 종료했다.
- PC 실제 A/D 입력으로 팀 전환, 마우스 휠 2회로 거리 26→20 studs 변화, 임시 벽으로 카메라 거리 20→10.5 studs 보정을 확인했다.
- iPhone 17 Pro 시뮬레이터 가로·세로 레이아웃 확인. 실제 Touch 입력으로 이전/다음·관전 종료·로비 관전 버튼과 드래그 회전을 확인했다. 드래그 동안 Touch 이동 이벤트 21회와 카메라 회전 변화를 관측했다. 버튼 높이는 48px이며 세로 화면에서도 TextFits=true다.
- 관전 종료 시 CameraType.Custom과 TouchControlsEnabled=true 복구를 확인했다. 핀치 제스처 및 실물 모바일 기기는 직접 검증하지 않았다.
- 미니맵이 관전 대상을 표시하도록 연결했고, 관전 패널 위 남은 높이에 맞춰 축소한다. 가로 화면에서 두 패널 간격 8px을 확인했다. 관전 중 중복되는 상단 RoundInfo는 숨기고 결과 화면은 유지한다.
- 실제 Studio Play 화면: [PC](Spectator/spectator-pc.png), [모바일 가로](Spectator/spectator-mobile.png), [모바일 세로](Spectator/spectator-portrait.png). 화면은 임시 정지 카약으로 구성한 관전 UI 테스트 배치이며, 실제 다중 클라이언트 경기 흐름 검증과 구분한다. 세로 캡처는 중복 상단 상태 숨김 수정 직전이다.
- 캡처용 카약·벽·진단 스크립트와 테스트 훅을 제거했다. 기본 뷰포트와 Edit 모드로 복원하고 `Paddle Panic.rbxl`을 로컬 저장했다. 최종 전체 스크립트 구문 오류 0개, 관전 5개 소스 사본 일치를 확인했다.

## 변경 및 보존

- 연결 변경: `Source/PaddleServer.luau`, `Source/PaddleClient.luau`.
- 추가: `PaddleSpectators.luau`, `PaddleSpectatorCamera.luau`, `SpectatorConfig.luau`, Studio HUD 객체.
- 연동: `Source/PaddleMinimapClient.client.luau`의 관전 대상 선택과 패널 높이 조정. 병행 미니맵 작업의 로컬 화살표 색상/LEAD 문구 변경은 Studio와 차이가 있어 그대로 보존했으며, 이 작업에서 덮어쓰거나 별도 적용하지 않았다.
- 테스트: `Tests/SpectatorPlaytest.server.luau`, `Tests/SpectatorPlaytest.client.luau`. 임시 테스트 훅·객체는 검증 후 제거한다.
- 이전 Place 백업: `Paddle Panic.before-spectator.rbxl`. 기존 Studio 스크립트 스냅샷: `Tests/BeforeSpectator.sources.json`.
- 동시에 진행된 미니맵/RaceHUD 변경은 별도 작업이며 보존한다. Git 커밋·푸시는 실행하지 않는다.
