# 카약 물리 시스템 개발 기록

## 패들 조작과 복귀 · 2026-12-03

- Q/E와 A/D는 같은 좌우 노를 조작한다. 양쪽을 함께 누르면 균형 잡기로 전환된다. 단일 입력의 동시 입력 판정은 25ms이며, 짧은 재입력이 앞선 탭의 발동 시각을 뒤로 밀지 않는다.
- 서버는 승선자별로 양손에 공통 120ms 간격을 적용한다. 한쪽을 반복해서 저으면 해당 방향으로 회전한다. 0.5초 이내 반대편 노를 저으면 전진 추진이 15% 증가하고 회전이 줄어든다. 두 승선자는 각자의 입력 간격을 사용하며, 동기 보너스는 기존 Perfect/Great/Good 시간대로 판정한다.
- 회복 대기 중 체크포인트 강제 복귀가 들어오면 즉시 처리한다. 일반 복귀 지연, 레그돌 최소·최대 시간, 표류 및 전복 타임아웃은 `PhysicsConfig`에서 조절한다.
- 격리 Studio에서 `Tools/BuildPaddleHandlingInstaller.ps1`의 출력물을 Edit 모드로 실행한다. 서버 Play 검증은 `Tests/PaddleHandling.server.luau`를 사용한다.

## Roblox 기본 수영 전환 — 2026-12-02

- 현재 구현은 Terrain Water + Humanoid 기본 수영이다. 아래 커스텀 수영 자세 수정 및 과거 테스트는 이전 구현 기록이다.
- PaddleMaps가 전체 코스에 깊이 16 studs의 물을 생성한다. 기존 River/WaterSegment는 영역 표시용으로 보존하고 실행 중 숨긴다. 복제 맵의 강바닥을 낮추며, 기존 Terrain은 구간별 보관 후 언로드 시 정확히 복원한다.
- PaddlePhysics/PaddleClient의 커스텀 수영 이동, 수직 부력, AlignOrientation, Swim 원격 입력을 제거했다. Swimming 중 EvaluateStateMachine을 켜고 캐릭터 소유권을 플레이어에게 돌려준다. 해류만 CurrentForce로 적용한다.
- PhysicsConfig의 SwimSpeed, CurrentStrength, CurrentAcceleration, WaterDepth로 조정한다. 기본 수영 속도는 Humanoid 엔진의 WalkSpeed 비율을 따른다.
- RoundManager는 물 생성·복원 중 yield가 발생해도 prepare/reset을 중복 호출하지 않는다.
- Play 검증: 반복 추락→착수→기본 Swimming, 재탑승, 노 젓기, 체력 유지 등 Tests/NativeSwimming.luau의 11개 검사 통과. 클라이언트 기본 Swimming, EvaluateStateMachine=true, PlatformStand=false 확인. W/D 입력 및 수영 화면 확인.
- 별도 실행 검사: 맵 밖 자동 복구, 라운드 리셋, 생성 전후 Terrain 재질·occupancy 전체 일치, 카약 제거 확인.
- 수정 중 발견한 voxel 배열 순회 오류와 클라이언트 구문 오류를 수정했으며, 최종 Play 콘솔에는 게임 스크립트 오류가 없다. 기존 에셋 203785492 타입 경고는 남아 있다.
- 이번 변경 후 2클라이언트·실제 모바일·전체 맵 자연 주행은 재검증하지 않았다. 이전 다인 테스트 결과를 이번 버전의 검증으로 간주하지 않는다.
- NativeSwimming 테스트는 임시 서버 전용 NativeSwimTestHook으로 physics, round, active, map, maps, disasters를 전달해 실행한다. 납품 편집본에는 hook이 없다. Tests/SwimPosture.luau는 폐기된 커스텀 자세 구현의 과거 테스트다.
- 변경 스크립트: PaddleMaps, PaddlePhysics, PaddleClient, PaddleServer, PhysicsConfig, RoundManager. Studio 로컬 place 저장 완료. Git commit/push 및 게시 없음.

## 수영 자세 오류 수정 — 2026-12-02

- 사용자 제보를 재현했다. 기존 검증은 Swimming 상태와 위치 변화만 확인해, 실제로 몸이 옆으로 쓰러지는 문제를 놓쳤다.
- 원인: 커스텀 수영에서 Humanoid.EvaluateStateMachine을 끄면 기본 자세 유지 힘도 사라지는데, 기존 구현에는 이동·부력만 있었다.
- PaddlePhysics에 수영 전용 AlignOrientation을 추가했다. 수영 중 수직 자세를 유지하고 입력 방향을 바라보며, 레그돌·재탑승·지상·정리 시 비활성화한다. 캐릭터 제거 시 제약도 제거한다.
- PhysicsConfig의 SwimTurnResponsiveness, SwimMaxAngularVelocity, SwimTorquePerMass로 조정한다. 기존 맵·라운드·입력 구조는 유지했다.
- Studio 실제 W/D/S 입력에서 물살 대비 최대 이동 속도 약 10 studs/s, 좌우 이동 및 역방향 이동을 확인했다. 방향 전환 중 UpVector.Y 최저 약 0.962, 무입력 안정 상태 약 0.999 이상이었다. 수정 전에는 Swimming인데도 약 -0.03~0.17이었다.
- Tests/SwimPosture.luau의 수영 자세 연속 확인, 레그돌 중 제약 비활성, 재탑승 완료, 정리 시 비활성 검사를 통과했다. 화면으로도 넘어지지 않는 자세를 확인했다.
- 변경 파일: Source/PaddlePhysics.luau, Source/PhysicsConfig.luau, Tests/SwimPosture.luau 및 이 문서. 편집본에 반영하고 임시 테스트 hook은 제거했다.
- 이전 전체 물리 테스트 기록은 당시 버전 기준이다. 이 수정에서 모바일·다중 클라이언트 전체 항목을 다시 실행한 것은 아니다.

업데이트: 2026-12-02

## 구현

- 기존 로비·매칭·체크포인트·순위·보상·아이템 슬롯을 유지했다.
- Health 내구도, damage 함수와 내구도에 따른 감속을 제거했다. Humanoid.Health는 사망/리스폰 예외 처리에만 사용한다.
- OnLand, Seated, Paddling, Ragdoll, Swimming, Boarding, Recovering을 서버가 관리하며 Player.PaddleState로 복제한다. Boat 속성은 탑승 여부가 아닌 팀 소속이다.
- 약한 충돌은 감속·흔들림, 중간 충돌은 넉백·확률적 1명 이탈, 강한 충돌은 전체 이탈·레그돌이다. 접촉 이전 프레임 상대 속도의 충돌 방향 성분을 사용한다.
- 장애물 BasePart의 ImpactMultiplier(기본 1), CapsizeOnImpact(기본 false)로 반응을 조절한다. 실제 UpVector의 전복 각도도 판정한다.
- Motor6D는 보존하고 BallSocketConstraint를 활성화한다. 최신 AnimationConstraint 아바타는 기존 관절의 IsKinematic과 MaxTorque를 전환·복원한다. 자기 신체 충돌 방지 제약은 레그돌 중에만 활성화한다.
- 수면이 Terrain Water가 아닌 Part이므로 기존 River 범위와 WaterHeight를 이용해 서버 부력과 수영 이동을 계산한다. 클라이언트 이동 방향은 서버가 유효성·입력 간격·크기를 검증한다.
- 카약·레그돌·수영 물리는 서버 소유, 지상 이동은 해당 플레이어 소유다.
- 기존 카약 템플릿 Seat1/Seat2에 BoardPrompt, Hull에 FlipPrompt를 편집 가능한 객체로 배치했다. 기본 E 및 모바일 표준 ProximityPrompt 입력을 사용한다.
- 재탑승은 팀·상태·거리·생존 여부·좌석 점유·예약을 검증한다. 좌석 변경은 팀 슬롯을 교환한다. Boarding 동안 좌석 연결을 재시도하고 0.3초 안정적으로 유지된 뒤 Seated를 확정한다.
- 추락해도 팀이 해제되지 않는다. 실제 탑승자가 한 명이면 양쪽 패들을 사용할 수 있다.
- 과도한 거리·표류·맵 이탈·이상 속도·카약 유실·사망을 복구한다. 카약 주변 후보 위치의 충돌 공간을 확인한다. 모든 측면이 막히면 카약 위로 복구한다.
- 카약 유실 시 같은 경기 기록을 유지한 채 템플릿을 복제한다. 체크포인트·아이템·팀을 보존한다. 코인 저장 구조를 변경하지 않았다.
- 라운드 종료·접속 종료 시 좌석 예약, 물리 상태, 부력, 이벤트와 카약을 정리한다.

## 스크립트

| Studio 경로 | 소스 파일 | 변경 |
| --- | --- | --- |
| ReplicatedStorage.PaddlePanic.PhysicsConfig | Source/PhysicsConfig.luau | 신규 밸런스 설정 |
| ServerScriptService.PaddlePhysics | Source/PaddlePhysics.luau | 신규 서버 물리·상태·복구 |
| ServerScriptService.PaddleRagdoll | Source/PaddleRagdoll.luau | 신규 관절 전환 |
| ServerScriptService.PaddleServer | Source/PaddleServer.luau | 내구도 제거, 기존 경기와 통합 |
| StarterPlayer.StarterPlayerScripts.PaddleClient | Source/PaddleClient.luau | 상태별 입력·카메라·프롬프트·HUD |
| ServerScriptService.PaddleDisasters | Source/PaddleDisasters.luau | 공통 효과와 수영자 연동 |
| ServerScriptService.PaddleGear | Source/PaddleGear.luau | 공격·복구 아이템 물리 효과 |
| ReplicatedStorage.PaddlePanic.ItemConfig | Source/ItemConfig.luau | 내구도 관련 값 제거, Recovery Kit |

KayakConfig, RaceConfig, PaddleRace, PaddleData도 Source에 내보냈지만 동작은 변경하지 않았다. Studio와 Source 사이에 Rojo 자동 동기화는 설정하지 않았다.

## 공통 물리 효과

서버의 기존 boat.physics:apply(target, effect)를 사용한다. target은 카약 레코드 또는 경기 중 수영/레그돌 플레이어다.

```lua
boat.physics:apply(boat, {
 velocity = Vector3.new(18, 12, 0), -- 속도 변화량, studs/s
 spin = Vector3.new(2, 0, 3), -- 각속도 변화량
 eject = true, -- 탑승자 이탈
 single = true, -- 한 명만; 생략하면 전체
})
boat.physics:apply(swimmingPlayer, {velocity = Vector3.new(10, 8, 0), eject = true})
```

지속 해류·돌풍·소용돌이는 가속도와 회전 변화량에 dt를 곱해 전달한다. capsize=true는 전복 상태와 탑승자 이탈을 발생시키며 실제 자세는 spin 또는 외부 힘으로 움직인다. 새로운 재해 종류는 추가하지 않았다.

## 실행 검증

Studio MCP의 실제 Play 세션에서 검사했다. 재현을 위해 서버에서 위치·속도·충격·타이머를 제어한 검사를 포함한다. 전체 코스를 사람이 자연 주행한 검증은 아니다.

| 항목 | 결과 / 방법 |
| --- | --- |
| 솔로 조종 | 클라이언트 좌우 입력, 서버 stroke 증가 확인 |
| 듀오 조종 | 별도 로컬 서버와 클라이언트들에서 2인 탑승·각 패들 입력 확인 |
| 약한 충돌 | 충돌 처리 함수에 약한 접근 속도를 주입, 탑승 유지 |
| 강한 실제 충돌 | 벽에 속도 48로 접근, Touched 강도 약 43.9 및 Ragdoll 확인 |
| 레그돌 / 착수 | 최신 아바타 관절 14개 물리 전환, Swimming 복귀, Health 100 유지 |
| 수영 이동 | W 입력 전후 위치 변화 및 수영 상태 확인 |
| 재탑승 | 실제 E 키, 중복 요청 거부, 빈 다른 좌석 교환, 재탑승 보호 확인 |
| 한 명 / 두 명 추락 | 팀 유지, 남은 플레이어 양쪽 입력, 두 명 Swimming 확인 |
| 다른 클라이언트 | 동료 Swimming 및 양쪽 Seat.Occupant 복제 확인 |
| 전복 / 복구 | 실제 180도 자세 주입, 이탈, E 홀드 후 UpVector.Y=1 확인 |
| 거리 / 맵 밖 / 표류 | 외부 위치 및 표류 타이머 주입 후 카약 주변 복구 |
| 카약 유실 / 사망 | 카약 제거·Humanoid 사망을 주입, 체크포인트·팀·코인·아이템 보존 확인 |
| 접속 종료 | 테스트 클라이언트 종료 후 남은 플레이어 양쪽 조종 |
| 라운드 종료 | 레그돌 중 종료, OnLand·부력 비활성·이벤트 해제 확인 |
| 기존 재해 | 토네이도·쓰나미·소용돌이·낙뢰 실행, 공통 수영자 impulse 적용 및 Health 유지 |
| 모바일 | iPhone 17 Pro 가로 에뮬레이터, 조이스틱·패들 전환 화면 확인. 표시된 프롬프트의 InputHoldBegin/End로 재탑승 확인; 실제 손가락 탭은 미검증 |
| 자동 회귀 | Tests/PhysicsLifecycle.luau의 최종 19개 assertion 통과 |
| 구문 / 오류 | 전체 12개 스크립트 구문 검사. 최종 회귀에서 게임 스크립트 오류 없음 |

자동 회귀는 편집본 PaddleServer 끝에 임시 서버 전용 BindableFunction을 추가해 기존 physics, launch, round, setPhase, finishRound, disasters를 테스트 함수에 전달했다. Tests/PhysicsLifecycle.luau를 Play 세션의 ModuleScript로 불러 호출했다. 이 테스트는 실제 라운드를 시작·종료하므로 빈 테스트 세션에서만 실행한다. 테스트 hook과 임시 객체는 납품 편집본에 포함하지 않는다.

## 남은 확인

- 실제 모바일 단말 터치, 고지연·패킷 손실, 최대 인원 부하, 장시간 자연 주행은 미검증이다.
- 실제 실행은 최신 AnimationConstraint R15 아바타를 사용했다. Motor6D/R6 분기는 구문·소스 검사만 수행했다.
- Studio가 기존 asset 203785492의 타입 불일치 경고를 출력한다. 이번 게임 스크립트 오류와 구분했으며 관련 에셋을 임의 교체하지 않았다.
- 기존 상단 AFK 패널과 경기 안내의 겹침이 보인다. 기존 UI 구조를 유지했으며 전체 HUD 재설계는 하지 않았다.
- 물리 감각은 서버 소유 방식이므로 실서비스 지연 환경에서 추가 조정할 수 있다. 자동 복구의 기본 표류 시간은 40초다.
- 게시·Git commit·push는 수행하지 않았다.
