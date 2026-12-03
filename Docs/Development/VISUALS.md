# 카약·패들 비주얼 — 2026-12-02

## 적용 범위

전체 비주얼 요청에서 사용자가 카약·패들부터 진행하도록 범위를 축소했다. 맵, 로비, 조명, 카메라, 물 이펙트와 UI 전면 개편은 이번 적용에 포함하지 않았다. 후속 지시에 따라 노 젓기 입력과 안내는 A/D로 통일했다. E 재탑승과 R 구조는 유지한다.

## 변경

- `ServerStorage.PaddlePanicKayak.Visual`: 앞뒤로 좁아지는 선체, 테두리, 손잡이, 좌석·등받이, 솔로 전방 짐 덮개. 22개 시각 Part는 Massless이며 충돌·터치·쿼리를 끈다. 기존 Hull과 Seat1/Seat2의 크기·CFrame·물리 속성은 보존한다.
- `ReplicatedStorage.PaddlePanic.VisualAssets.DoublePaddle`: 재사용 가능한 양날 패들. Shaft의 LeftGrip/RightGrip이 양손 IK 목표다.
- `VisualConfig`: 팀 색상, 패들 대기 위치, 동작 시간과 기울기, 블렌딩 수치.
- `PaddleVisualServer`: 탑승자별 패들, R15 양손 IK, 서버 Animator 재생, 하차·래그돌·관전·캐릭터 교체 시 정리. 솔로/듀오 외형과 팀 색상 설정.
- `PaddleVisualClient`: 서버가 수락한 탑승자별 좌우 타임스탬프로 패들 위치를 부드럽게 갱신한다. 프레임별 인스턴스 생성·RemoteEvent 전송·물리 힘 적용은 없다.
- `PaddleServer`: 기존 추진 처리 후 탑승자별 LeftPaddleAt/RightPaddleAt 속성 한 줄 추가. 진행 중 발견된 보상 시스템 변경은 보존했다.
- `PaddleClient`: A/D 입력과 안내 통일. 기존 Q/E 노 젓기 별칭 제거. 재탑승 입력은 변경하지 않았다.

Studio 적용본은 `Source/Visuals/`에 보관한다. 작업 중 보상 변경으로 로컬·Studio 버전 차이가 있었고, 마지막에 양쪽 최신 원본의 일치를 확인한 뒤 `Source/PaddleServer.luau`에도 시각 이벤트 한 줄만 동기화했다. 입력 안내 수정은 `Source/PaddleClient.luau`에도 반영했다. `BuildVisuals.studio.luau`는 편집 모드 모델 생성 기록이며 게임 실행 시 사용하지 않는다. 이미 적용된 프로젝트에 재실행하지 않는다.

## 실제 애니메이션 에셋

Roblox Studio MCP generate_animation이 생성·게시한 ID이며 임의 ID가 아니다.

| 동작 | ID |
| --- | --- |
| Idle | 106730302269425 |
| PaddleLeft | 109629499396325 |
| PaddleRight | 99876104228448 |

3클라이언트에서 양쪽 동작 에셋 길이 약 5.97초와 다른 플레이어 트랙의 재생을 확인했다. 재생 속도는 StrokeDuration에 맞춘다. 실제 손 위치는 IK가 패들에 맞추며 생성 애니메이션은 상체 움직임을 더한다. 서버 Animator에서 재생하므로 다른 클라이언트에서도 확인된다.

## 검증

`Tests/VisualPlaytest.server.luau`, `Tests/VisualPlaytest.client.luau`로 실제 Studio 서버 + 3클라이언트 테스트를 수행했다. 최종 보고서는 `Visuals/playtest-report.json`에 있다.

- 1인 카약 + 2인 카약 동시 배정과 이동, 좌우 입력 수락.
- 팀 색상 구분, 솔로 덮개와 듀오 두 번째 좌석 표시.
- 각 클라이언트에서 패들 3개와 다른 플레이어의 실제 좌우 애니메이션 표시.
- 패들 Massless, 비충돌·비터치 및 비고정 상태.
- 래그돌 시 패들과 양손 IK 제거, 재탑승 후 두 IK와 패들 복원.
- 기존 체크포인트·결승 교차와 완주 순위. 이 항목은 카약 위치를 테스트 코드로 이동시켜 실제 판정기를 통과시킨 검증이며 수동 완주 기록은 아니다.
- 결과 처리, 카약·맵 정리, 다음 라운드의 패들 재장착.
- 기존 Hull·좌석의 크기, CFrame, CanCollide, Massless, CustomPhysicalProperties가 변경 전과 일치.
- 실제 Play 서버에서 변경 전후 카약 복제본의 AssemblyMass가 모두 39.8072509765625로 동일.
- 별도 듀오 세션에서 A/D 키보드 입력 각각의 서버 타임스탬프 증가와 A/D HUD 안내를 확인. 관측 시 손 중심과 그립 목표의 거리는 왼손 약 0.14, 오른손 약 0.19 studs였다. 모든 프레임·아바타의 최대 오차를 보장하는 측정은 아니다.

관측 타이밍 하나만 검사한 초기 멀티플레이 테스트는 한 클라이언트에서 전환 구간을 샘플링하여 실패했다. 최종 검증은 일정 구간 동안 실제 트랙을 관측하며 세 클라이언트 모두 다른 플레이어의 양쪽 애니메이션을 확인했다. 별도 캡처 대기 시간 초과도 있었으며 최종 성공 보고서와 구분한다.

## 제한 및 보존 자료

- `Paddle Panic.before-visuals.rbxl`: 작업 시작 시 디스크 파일 백업. 시작 이후 다른 작업에서 반영된 보상 변경까지 포함하는 백업은 아니다.
- `VisualBaseline/`: 처음 읽은 Studio 스크립트 사본. 현재 구현보다 우선하지 않는다.
- `ServerStorage.VisualReference`: 변경 전 카약과 애니메이션 제작용 리그.
- `ServerStorage.VisualVerification`: 이번 검증용 코드와 결과 보관. 클라이언트 테스트 스크립트는 Disabled 상태이며 서버 테스트 훅과 운영 RemoteEvent 경로를 제거했다.
- 초기 범위에서 생성한 `VisualAssets.Effects`의 미사용 템플릿은 자동 승인 검토가 삭제를 차단하여 보존했다. 런타임에서 생성·재생하지 않는다.
- Output의 기존 `rbxassetid://203785492` 에셋 타입 불일치 메시지는 이번 패들 에셋 ID와 다르며 미해결이다.
- 모바일 실제 단말 성능, 최대 인원 부하 및 게시된 서버의 에셋 권한은 별도 검증 대상이다.
- Git은 master, 최초 커밋이 없는 상태였다. 이번 작업에서 커밋·푸시하지 않았다.
- Roblox Studio save_place가 로컬 `Paddle Panic.rbxl` 저장 성공을 반환했다. Roblox 게시 작업은 하지 않았다.

## 화면 자료

- [변경 전 카약](Visuals/before-kayak.png) / [변경 후 카약](Visuals/after-kayak.png): 같은 위치·각도.
- [듀오 탑승 및 A/D 안내](Visuals/duo-seated-ad.png) / [듀오 패들 동작](Visuals/duo-paddle-ad.png).
- [변경 전 로비](Visuals/before-lobby.png) / [기존 열대 맵](Visuals/before-map.png).
- 다인 테스트 캡처에는 Studio MCP의 뷰포트 캡처 크기 차이로 검은 여백이 포함된다.
