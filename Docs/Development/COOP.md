# 협동·구조 시스템

2026-12-02 구현. 기존 물리·래그돌·체크포인트·팀 순위·라운드 흐름을 확장한다. HP, 회복 아이템의 체력 효과, 사망 기반 탈락은 추가하지 않았다.

## 동작과 설정

- 두 탑승자가 0.24초 안에 노를 저으면 동기화된다. 좌우 방향과 관계없이 서로 다른 플레이어의 입력이어야 하며, 입력 한 번은 한 쌍에만 사용한다. 서버 도착 시각을 사용한다.
- PERFECT ≤ 0.065초: 1.5배, GREAT ≤ 0.13초: 1.25배, GOOD ≤ 0.24초: 1.1배. 두 번째 입력의 추진력에 적용하며 최대 속도는 유지한다. PERFECT 4연속마다 0.25배 추가. 동기화 실패도 기본 추진력을 적용한다.
- 성공 시 카약 템플릿의 SyncSplash와 SyncSound를 실행한다. 새로운 이미지 생성 없이 Roblox 기본 입자 텍스처와 기본 impact_water.mp3를 사용한다.
- Q/E와 기존 A/D 모두 양쪽 노를 조작한다. 양쪽 홀드는 추진 대신 회전 감쇠와 자세 복원 각속도를 적용한다. 모바일은 기존 좌우 패들 버튼을 함께 누른다.
- 탑승자는 R 구조 프롬프트로 12 studs 이내 동료를 구조한다. 서버가 경기 상태, 팀, 실제 탑승, 대상 상태, 거리, 좌석 점유·예약을 재검사한다. 래그돌 중에도 구조 가능하며, 래그돌을 해제한 뒤 기존 Boarding 확인·재시도 절차를 사용한다.
- 수영자는 E로 직접 재탑승할 수 있다. 전복된 카약은 기존 E 홀드로 세운다. 오래 전복되거나 맵을 벗어나면 기존 체크포인트 복귀를 사용한다.
- 추락 시 동기화 대기·콤보를 해제한다. 한 명만 남아도 양쪽 노와 균형 입력을 사용할 수 있다. ControlMode는 현재 탑승 인원이며 Mode는 라운드 시작 시 팀 분류를 보존한다.
- 라운드 Results 진입 시 래그돌, 수영 힘, 좌석 예약, 균형 입력 제한 기록, 동기화 상태와 프롬프트 이벤트를 정리한다.

공유 CoopConfig에서 동기화 시간·배율, 콤보, 구조 거리·홀드 시간, 균형 간격·강도·감쇠, 물보라 개수와 효과음을 조정한다. 전복 각도, 재탑승 거리, 표류·전복 복구 시간은 기존 PhysicsConfig에 있다. SyncSplash의 색·크기·속도 등 시각 속성과 SyncSound의 음량은 ServerStorage.PaddlePanicKayak.Hull에서 편집한다.

## 파일

- Source/PaddleCoop.luau: 동기화 판정·만료·초기화.
- Source/CoopConfig.luau: 협동 밸런스 설정.
- Source/PaddlePhysics.luau: 구조·균형 및 공통 재탑승 절차.
- Source/PaddleServer.luau: 입력 연결과 라운드 결과 시 정리.
- Source/PaddleClient.luau: Q/E 입력·양쪽 홀드·프롬프트 표시.
- Tests/CoopPlaytest.server.luau, Tests/CoopPlaytest.client.luau: 실제 Studio 서버·클라이언트 통합 검사.

## 검증 방식

테스트용 서버 ModuleScript를 ServerStorage.CoopPlaytest에, 클라이언트 LocalScript를 StarterPlayerScripts.CoopPlaytest에 임시 설치한다. ReplicatedStorage.PaddlePanic.CoopTest RemoteEvent로 입력·프롬프트·퇴장을 제어한다.

PaddleServer 끝에 Tests/CoopPlaytest.hook.luau의 임시 Studio 전용 실행부를 추가하여 테스트 모듈에 physics, round, active, disasters를 반환하는 함수, count를 전달한다. StudioTestService:ExecuteMultiplayerTestAsync의 args는 {name="CoopIntegration",count=1 또는 2}이며 pcall 결과를 EndTest에 전달한다. 실행부와 임시 객체는 최종 place에서 제거했다.

자연 라운드 배정 이후 서버에서 위치·기울기·전복 타이머를 조정하여 재현 조건을 만든다. 네트워크 입력과 클라이언트 구조 프롬프트를 포함하지만, 사람이 전체 코스를 자연 주행하는 테스트는 아니다.

## 검증 결과

- 1인 실제 서버·클라이언트: 20개 검사 통과.
- 2인 실제 서버·클라이언트: 33개 검사 통과. 양측 네트워크 패들, 동기화, 한 명의 입력만으로 동기화 불가, 시간 초과, 래그돌 구조, 거리 초과·중복 거부, 클라이언트 구조 프롬프트, 직접 재탑승, 물리 자세 전복, 수동 복구, 전복 시간 초과 복귀, 실제 클라이언트 퇴장, 라운드 종료 정리를 포함한다.
- 별도 단일 Play의 실제 Q/E 키 입력: 좌우 입력과 총 7 strokes 확인. Q+E 홀드: 서버 Balance 입력 5회, 주입한 40도 기울기가 UpVector.Y 약 1로 복원됨. 기존 수동 자세 복원도 동시에 작용한다.
- 물보라를 테스트 목적으로 반복 방출하여 화면에서 확인했다. 효과음 IsLoaded=true와 실행 경로는 확인했으며 청감 평가는 하지 않았다.
- 최종 전체 LuaSourceContainer 구문 검사 오류 없음. Studio와 로컬 소스 일치 확인. 테스트용 hook·ModuleScript·LocalScript·RemoteEvent는 최종 place에서 제거했다.
- 구조 프롬프트는 같은 Hull의 다른 프롬프트와 표시가 충돌했다. RescuePrompt.Exclusivity를 AlwaysShow로 설정한 뒤 클라이언트 PromptShown과 실제 재탑승을 확인했다.
- 통합 테스트의 초기 실패 중 하나는 경계 검사에서 주입한 미래 타임스탬프가 이후 실시간 쿨다운에 남은 테스트 문제였다. 경계 검사 이후 테스트 입력 기록을 초기화한다. 구조 프롬프트 검사는 카약을 정지시켜 거리 조건을 고정한다.

결과 원본은 Tests/CoopPlaytest.results.json에 있다. 고지연·패킷 손실, 실제 모바일 멀티터치, 전체 코스 장시간 자연 주행은 이번 변경에서 검증하지 않았다. Studio의 기존 asset 203785492 타입 경고는 남아 있다.

Paddle Panic.rbxl에 저장했고 변경 전 파일은 Paddle Panic.before-coop.rbxl로 보존했다. 게시·Git commit·push는 하지 않았다.
# 16종 통합 파일의 듀오 회귀 검증 (2026-12-03)

대상은 별도로 편집 중인 `패들패닉-통합.rbxl`이다. 이 파일의 아이템 16종을 유지하려면 Edit 모드에서 `Tools/InstallPickupSeatGuard.studio.luau`, `Tools/InstallDuoReconnect.studio.luau`, `Tools/InstallUIVisualMotionSoundBinding.studio.luau`를 적용한다. 설치기는 대상 소스를 확인하고 필요한 구간만 수정한다.

전용 Studio 사본에서 SessionConfig의 StudioServerType을 DUO로 설정하고 DataConfig.StudioSessionOnly를 확인한다. ServerStorage에 DuoCyclePlaytest, DuoPickupRuntime, DuoReconnectRuntime 테스트 모듈을 넣고 PaddleServer 끝에 해당 테스트 훅을 붙인다. 클라이언트는 SpectatorPlaytest.client와 SpectatorTest 리모트를 사용한다. 테스트 훅은 원본 파일에 넣지 않는다.

- `ExecuteMultiplayerTestAsync(4,"DuoCycleFour")`에서 두 듀오의 실제 패들 입력, 장착품별 지급, 완주 관전, 결과 및 다음 경기 배정을 검사한다. 순위 전환을 반복 검증하기 위해 서버가 보트를 체크포인트 전후로 이동시킨다.
- `ExecuteMultiplayerTestAsync(5,"DuoMidraceReconnect")`에서는 네 명이 경기하고 한 명은 로비에서 대기한다. 한 명이 접속을 종료하면 파트너가 양쪽을 조종한다. 다른 사용자의 좌석 접근이 거부되는지 먼저 확인하고, 테스트 서버에서만 예약 키를 치환해 원래 복귀 함수의 재탑승과 중복 청구 방지를 검사한다.
- 경기 중 StudioTestService로 새 클라이언트 프로세스를 추가하는 경로에서 로컬 Studio 서버의 네이티브 비정상 종료가 관찰됐다. 실제 동일 계정의 네트워크 재접속은 미검증이다. 라운드 결과에서 새 클라이언트를 추가하는 경로는 별도로 실행했다.
