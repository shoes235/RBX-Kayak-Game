# 인게임 HUD 개편 — 2026-12-02

## 구조 및 연결

- `StarterGui.PaddleHUD`: 기존 Left / Right / Item 버튼을 재배치하고 ItemSlot을 추가했다. 로비·관전 객체 및 기존 입력 이벤트는 유지한다.
- `StarterGui.RaceHUD`: 중앙 Timer, 우측 Panel.Map + Ranking, 카약 우측 Speed. 모든 정적 객체와 아이콘은 Edit 모드에서 편집 가능하다.
- `PaddleHUDView`: 아이템 표시, 패들 입력 강조, 속도 보간 및 화면 투영. `PaddleClient`의 입력 처리와 관전 카메라는 유지하고 표시 부분만 분리했다.
- `PaddleMinimapClient`: 서버가 전달한 팀 순위·상태·위치로 노란색 자기 팀 마커와 순위표를 표시한다. 북쪽 위 기준 월드 X/Z 등방 투영, 서버 위치 간 보간, UI 템플릿 풀을 사용한다.
- `PaddleMinimapFeed` / `PaddleMinimapServer`: 기존 서버 Rank / Progress / Checkpoint / RaceStatus만 읽는다. 순위를 중복 계산하지 않는다.
- `HUDConfig`: 속도 보간, 게이지의 월드 오프셋, 30초 강조, 패들 피드백 및 반응형 기준.
- 모바일 정보 위젯은 기본 반응형 크기의 80%, 원형 패들 버튼은 90%로 표시한다. USE 폭은 줄이되 44px 이상의 터치 높이를 확보한다. 우측 패널은 R 버튼과 관전 패널 위 공간 안에 들어오도록 제한한다.
- `MinimapConfig`: 위치/정보 갱신 주기, 보간, 항로 여백 및 화면 점유율.

## 사용 및 편집

- PC: A 왼쪽 패들, D 오른쪽 패들, F 아이템. A+D 균형 동작 유지.
- 모바일: 왼쪽 아래 원형 L, 오른쪽 아래 원형 R, L 위쪽 USE. 같은 기존 버튼의 터치 입력을 사용하며 PC 중앙 A/D 배치는 유지한다. 버튼의 PC/Touch Position·Anchor·Size·Corner 속성으로 Studio에서 각각 편집한다.
- 현재 아이템 시스템은 소모형이다. 개인별 재사용 쿨다운은 없으며, 아이템 박스 재생성 8초를 플레이어 쿨다운으로 잘못 표시하지 않는다.
- 이동 속도는 수평 AssemblyLinearVelocity의 크기(studs/s)를 사용한다. 게이지 상한은 기존 KayakConfig.MaxSpeed이고 숫자는 실제 속도를 표시한다.
- 자신의 팀은 노란색, 다른 팀은 흰색, DNF는 회색. FINISH / DNF를 순위표에 명시한다.
- 순위표는 PC 최대 5행, 작은 가로 화면 최대 3행 공간을 사용하고 나머지는 스크롤한다. 하단 자신의 순위·체크포인트·진행률은 고정 표시한다.
- Panel과 Map/Ranking의 FullSize / FullPosition / CompactSize / CompactPosition 속성으로 두 레이아웃을 편집한다. PortraitPosition은 세로 화면에서 타이머 아래로 우측 영역을 내린다.
- 레이스 Playing 상태에서만 표시한다. 관전 시 미니맵·순위표·타이머는 유지하며 아이템·패들·속도계는 숨긴다. 결과·로비에서는 전체 레이스 HUD를 숨긴다.
- `RebuildRaceHUD.studio.luau`는 적용 기록용 1회 마이그레이션이다. 재실행하지 않고 Studio 객체를 직접 편집한다. 원본 GUI는 ServerStorage.BeforeSketchHUD에 보존했다.

## 검증 기록

- 전체 Studio 스크립트 구문 검사 오류 0개.
- 실제 PC A/D 입력으로 서버 Strokes 0→6 확인.
- Rocket 슬롯 아이콘 및 USE [F] 확인, 실제 F 입력으로 ItemsUsed 0→1 및 아이템 소모 확인.
- 실제 패들 입력 후 속도 6 studs/s, 게이지 약 0.143 확인.
- 3클라이언트 통합 테스트 최종 **23개 검사 통과**. 1인/2인 카약 2팀, 모든 클라이언트의 팀별 마커·자기 팀 색상·순위, 입력·속도·아이템, 선두 변경, 체크포인트 복귀, 래그돌, 완주/관전, DNF, 30초 이하 타이머, 결과·초기화·다음 맵을 확인했다. `Tests/HUDPlaytest.results.json`에 원문을 저장했다.
- 테스트는 순차 게이트 이동과 속도 유지를 사용한 제어된 통합 테스트이며 전체 코스를 자연 주행한 테스트와 구분한다. 초기 검사 타이밍/백그라운드 클라이언트 응답 지연을 보완한 뒤 최종 통과했다.
- iPhone 17 Pro 시뮬레이터에서 가로·세로 UI 확인. 정상 VirtualInput 마우스 입력을 시뮬레이터가 실제 Touch 이벤트로 변환하는 경로로 패들 3회 및 Rocket 소비를 확인했다. 별도 RobloxScript 권한이 필요한 SendTouchEvent는 사용하지 않았다.
- 세로 회전 직후 시뮬레이터의 3D 화면이 검게 캡처되어 세로 방향으로 Play를 다시 시작한 뒤 실제 3D 월드와 HUD를 확인했다. 게임 스크립트 오류는 없었다.
- 최종 모바일 축소 후 L/R Touch 입력 및 해제 강조 복구 확인. 가로 기준 L/R 58.14×58.14px, USE 74.8×44.2px, 우측 패널 150.08×175.09px이며 R 버튼과 패널 사이 55.77px 여유를 확인했다.
- 최종 세로 화면 좌표 검사에서 L/R은 양쪽 하단, USE는 L 위쪽이며 타이머·우측 패널·속도계가 화면 안에 위치한다. 실물 모바일 기기는 검증하지 않았다.
- 최종 전체 스크립트 구문 오류 0개, 주요 8개 소스의 Studio/로컬 일치 확인. 임시 테스트 훅·리모트·스크립트를 제거하고 기본 뷰포트 및 Edit 모드로 복원했다.
- `Paddle Panic.rbxl` 로컬 저장 완료. 실제 플레이 화면: [최종 모바일](HUD/mobile-final.jpg), [초기 PC 배치 검증](HUD/pc-initial.jpg).

## 보존

- `Paddle Panic.before-hud.rbxl`, `Tests/BeforeHUD.sources.json`에 변경 전 상태를 보존했다.
- 물리·래그돌·복귀·아이템 효과·레이스 판정 및 관전 기능은 변경하지 않는다.
- Git 커밋·푸시는 하지 않는다.
