# 신규 테마 맵 5종 — 2026-12-02

구현과 검증 범위를 기록한다. 기존 7종에 `WildRiver`, `Sewer`, `HauntedMansion`, `EgyptianOasis`, `LostOcean`을 추가하여 총 12종으로 확장했다. 기존 모델은 유지한다. 현재 정식 Place에서 다섯 맵 모두 솔로·듀오 자동 패들 완주 기록을 보유한다. 최신 R15 추격자 접촉 통합 검사는 두 맵에서 통과했고 전체 서버 런타임 재검사도 10회 모두 통과했다. 마지막 자연 주행에서 발견한 하천 출발 수면 경계 수정은 별도 출발·체크포인트 복구 검사로 확인했다. 최종 결과는 Roblox 클라우드 버전 5로 저장했으며 게시하지 않았다.

## 적용 대상과 저장 상태

최초 제작·검증을 수행한 Studio 창이 저장 전에 닫혀 해당 세션의 신규 모델이 사라졌다. 로컬 `Source` 제작/런타임 코드와 테스트 결과를 사용해 사용자 요청에 따라 정식 Paddle Panic Place `99998777309065`에 재적용했다. 이 대상의 기존 7개 맵과 `FiveThemesBaseline` 백업을 보존한다. **최신 아바타·접촉 로직·하천 출발 수면 수정을 포함한 최종 클라우드 저장은 버전 5다. 게시하지 않았으므로 기존 라이브 서버에 적용되었다고 간주하지 않는다.** 로컬 `Paddle Panic.rbxl`은 이전 파일이며 이 최종 버전으로 갱신하지 않았다.

저장 전 테스트용 서버 스크립트/모듈 6개와 클라이언트 테스트 스크립트를 제거했다. PaddleServer 앞부분의 테스트 훅만 제거하여 최신 본문을 보존했고 서버 스크립트는 활성 상태다. ActiveMap·미리보기 모델이 남지 않았고 맵 12종이 존재함을 확인했다.

아래 최초 서버 통합 및 최초 하천 자연 주행은 **이전 제작 세션의 결과**다. 네 맵 배치 주행과 최신 하천·귀신의 집·이집트 회귀 주행은 **현재 정식 Place의 결과**다. 이 구분과 실행 이후 변경을 유지하며, 이전 세션의 화면 캡처도 최종 적용 대상의 스크린샷과 구분한다.

## 맵 구성

| MapId | 항로와 주요 구조 | 구현한 방해 요소 | 설계 길이 / 기본 폭 / 난이도 |
| --- | --- | --- | --- |
| WildRiver | 숲 하천 → 급류 → 바위 구간 → 폭포 → 하류, 목재 다리·분기 섬 | 이동 통나무, 급류 지름길, 소용돌이, 상·하부 수면의 32 studs 낙차 | 7,200 / 180 / 1 |
| Sewer | 배수관 입구 → 지하 수로 → 처리 시설 → 배수구, 배관·발판·천장·처리 탱크 | 회전 팬, 압력 분출 3곳, 철제 수문 3곳, 이동 폐기물, 추격 생물 | 7,300 / 108 / 4 |
| HauntedMansion | 묘지 → 저택 입구 → 침수 복도 → 지하실 → 탈출구, 묘비·관·초·초상 실루엣·거미줄 | R15 좀비 8개체, 유령, 개폐 문 3곳, 움직이는 가구 3곳, 정전 기믹 | 7,400 / 140 / 4 |
| EgyptianOasis | 오아시스 → 사막 협곡 → 묘실 수로 → 신전, 야자수·모래 언덕·피라미드·스핑크스·석주 | 석문 3곳, 회전 석재 3곳, 낙석 3곳, R15 미라 6개체, 강한 수류를 이용한 빠른 분기 | 7,500 / 170 / 3 |
| LostOcean | 항구 → 암초 → 난파선 → 해식동굴 → 등대, 부표와 랜드마크 | 파도 4곳, 이동 잔해, 횡해류, 추격 해양 생물, 수중 그림자 | 7,600 / 300 / 3 |

길이·폭은 studs이며 난이도는 상대 설정값이다. 목표 시간은 모두 180~300초다. 최신 기록은 다섯 맵 모두 목표 범위 안이며 하천·귀신의 집·이집트는 최신 추격자 변경 후 재측정했다. 다만 하천·이집트는 제품의 자동 복구와 재탑승을 사용한 완주이므로 무사고 완주로 표현하지 않는다. 분기는 같은 수로 안에서 다시 합류하며 기존 순차 체크포인트를 사용한다.

## 제작 및 런타임 구조

- `Source/BuildFiveThemes.studio.luau`: Edit 모드 전용 제작 스크립트. `ThemeId` 속성으로 한 맵만 생성할 수 있다. 같은 이름이 이미 있으면 실행을 거부한다. 결과는 Studio에서 개별 편집 가능한 Model·Part·설정 폴더이며 런타임 맵 생성기가 아니다.
- `Source/DetailFiveThemes.studio.luau`: 사다리 등을 포함하는 추가 환경 디테일을 편집 모드에서 배치한다. 이미 존재하는 ThemeDetail은 보존한다.
- `Source/ConfigureFiveThemes.studio.luau`: 기존 아이템 상자 재사용 배치, 모드 지원 메타데이터, 테마 환경음 참조, 이집트 붕괴 구조물을 구성한다. 최종 Studio 읽기 검사에서 상자는 하천·하수도 각 7개, 귀신의 집·이집트·바다 각 8개를 확인했다.
- `Source/CreateZombieAvatars.studio.luau`: Roblox 기본 R15 모델로 좀비 8개체·미라 6개체를 편집 모드에서 배치한다. 내려받은 스크립트는 남기지 않으며 기존 추격자 소품은 `FiveThemesBaseline.PreviousAvatarChaserProps`로 보존한다. 보행/팔 뻗기 자세와 플레이어 추격·접촉 로직은 기존 서버 이벤트 모듈이 담당한다.
- `Source/ExtendWildRiverStart.studio.luau`: 최초 하천 수면·높이 영역·강바닥·양쪽 둑만 상류로 120 studs 연장한다. 출발점·항로·체크포인트는 유지하며 중복 실행을 막는 속성을 기록한다.
- `PaddleMaps`: 기존 템플릿 복제/제거와 Terrain 보존 방식을 재사용한다. `LightingSettings`와 `WaterSettings`의 설정을 적용하고 제거 시 이전 값으로 복원한다. `AmbientSounds` 하위 Sound를 재생하고 맵 제거 시 모든 Sound를 정지한다.
- `PaddleMapEvents`: 기존 `MovingObstacles`의 Drift·Collapse를 유지한다. `Gimmicks`의 Gate·Rotate·Rockfall·Chase·Whirlpool·Jet·Wave·Ghost·Blackout을 서버 업데이트에서 처리한다. 별도 Heartbeat 연결을 추가하지 않는다.
- `PaddlePhysics`와 `PaddleServer`: `WaterLevels`에 따라 부력·재탑승/복구 높이를 조회한다. 설정이 없는 기존 맵은 기존 높이로 동작한다. 실제 Terrain 수면은 각 `River`/`WaterSegment`의 `WaterTop`이며 4-stud 격자에 맞춘다. `SurfaceHeight`는 카약 부력 목표 높이로 현재 Terrain보다 1 stud 높다.
- `PaddleRace`: 기존 순차·방향성 통과 규칙을 유지한다. 체크포인트의 선택적 `RespawnHeight`를 사용해 폭포 상·하부 복귀 높이를 구분한다.
- `PaddleVoting`과 기존 미니맵·순위·관전 시스템은 기존 모델 구조와 RouteNodes/Checkpoints를 사용한다. 신규 맵 전 구간에서 세 시스템의 실제 클라이언트 표시 검증은 별도 항목이다.

몬스터는 전투용 HP·무기·사망 탈락을 추가하지 않는 비전투 장애물이다. 기존 소품형 추격자는 카약에 접근해 속도·회전 충격을 주고 제한 시간 후 복귀한다. 최신 R15 좀비·미라는 보호 중이 아닌 실제 참가 플레이어를 찾고, 예고 후 추격하며 접촉 시 기존 `Physics:eject` 경로를 호출한다. 추격 반경·시간·휴식·카약별 재피격 유예를 적용하며 원점으로 돌아간다. R15에 기본 Humanoid가 있다는 사실은 전투 HP 시스템을 추가했다는 의미가 아니다. **최신 R15 접촉→래그돌→수영 회복→재탑승 경로는 아래 제어된 통합 테스트로 검증했다.**

팔을 앞으로 뻗는 자세는 어깨 Motor6D의 C0를 +90도로 설정한다. 복제 후 자동 신체 스케일링이 관절 자세를 재설정하는 문제를 막기 위해 NPC의 `AutomaticScalingEnabled=false`를 설정했으며 플레이어 아바타 설정은 바꾸지 않는다. 미라는 Part 색상뿐 아니라 BodyColors도 황갈색으로 지정하여 복제 후 좀비 피부색으로 되돌아가지 않도록 수정했다.

## 설정

- 모델 속성: `MapId`, `MapName`, `DisplayName`, `Enabled`, `Difficulty`, `Length`, `TargetMinSeconds`, `TargetMaxSeconds`, `ChannelWidth`, 경계와 재해 간격, `SupportedModes`, `Thumbnail`.
- 참조/항로: `Start`, `SpawnPoints.Start` ObjectValue, `FinishLine` ObjectValue, `Checkpoints`, `RouteNodes`. `Routes`는 안내판 등 시각 표식 폴더다.
- `LightingSettings`: ClockTime·Brightness·Ambient·OutdoorAmbient·FogColor·FogStart·FogEnd 등 허용된 Lighting 속성.
- `WaterSettings`: WaterColor·WaterTransparency·WaterReflectance·WaterWaveSize·WaterWaveSpeed.
- `GimmickSettings`: 모드별 `Enabled`와 `Interval` 속성. 현재 Classic 1, Chaos 0.65, NaturalDisaster 1, Escape 1.3 배율이다. 소스에 남은 ItemRace 설정은 제거된 모드의 이전 값이다. 주기형 기믹의 최소 주기는 경고 시간+활성 시간+2초 이상이며, 항상 추격하는 R15는 개별 예고·추격·휴식 시간을 사용한다.
- 개별 기믹: `Kind`, `Period`, `WarningSeconds`, `Duration`, `Phase`, `Radius`, `Strength`, `Amplitude`, `Speed`, `HitCooldown` 등. 모델 기믹은 PrimaryPart가 필요하다. 정전 범위와 조명 배치는 Studio 오브젝트로 확인한다.

## 모드와 투표

현재 모드는 Classic·Chaos·Natural Disasters·Escape 네 종류다. Classic은 고유 기믹, Chaos는 빈도가 강화된 고유 기믹을 사용하고 자연재해를 생성하지 않는다. `NaturalDisaster`는 기존 재해 시스템과 고유 기믹을 함께 실행한다. 별도 ItemRace는 제거되었으며 모든 모드가 코스 상자와 팀 아이템을 사용한다.

투표는 모드 후보 2개와 맵 후보 최대 6개를 무작위로 제시한다. `PaddleSessionClient.client.luau`는 설정된 후보 수에 맞는 기존 버튼을 바인딩한다. `ConfigureFiveModeVote.studio.luau`는 파일 이름을 유지하면서 Edit 모드의 Option5·Option6과 PC·모바일 배치를 설정하도록 확장했다. 이 스크립트와 클라이언트를 함께 적용해야 하며 런타임 UI 생성은 하지 않는다.

## 확인된 검증

`Tests/FiveThemesRuntime.results.json`은 최초 제작 세션의 이전 기록이다. 최신 `Tests/FiveThemesRuntime.final.results.json`은 현재 정식 Place에서 후속 회전·조명·R15 변경을 포함하여 5종 × 2회, **총 10회 모두 통과**한 서버 통합 기록이다. 해당 실행 이후의 자연 주행 회귀와 하천 경계 수정 검증은 아래 별도 기록을 따른다.

- 5종 × 2회, 총 10회 맵 로드·제거 및 잔류 맵 없음.
- 회당 물 표본 13곳, 조명·수면 설정 적용과 Terrain/환경 복원.
- 5종의 기존 실제 Physics 경로를 통한 각속도 충격.
- 기믹 경고·활성·원상 복귀, 카약별 반복 타격 유예.
- 혼돈 간격·자연재해 모드의 기믹 활성 및 재해 설정.
- 위치를 주입하여 하천/하수도 각 23개, 나머지 각 24개 체크포인트 순차 통과와 결승 판정. 결승 직행은 거부됨.
- 맵별 허용 재해의 경고·예고 중 무피격·실제 물리 충격·종료 정리. 기믹과 재해 영향 범위가 겹칠 때의 카약 통과 공간을 정적으로 검사했으며 전 구간 자연 회피 주행 증명은 아니다.
- Classic/Chaos에서는 재해를 생성하지 않고 NaturalDisaster에서만 생성하는 서버 분기는 소스 검사로 확인했다. 이를 모든 모드의 실제 라운드 완주 검사로 표현하지 않는다.
- 서로 다른 오디오 참조 9종, Sound 인스턴스 58개 모두 서버 preload/`IsLoaded` 성공. 실제 청취·음량 균형·공간감 검사는 아니다.
- R15 14개체의 네이티브 리그와 플레이어가 없을 때의 대기를 확인했다. 런타임 결과의 플레이어 접촉 검사는 별도 검사 필요로 표시되며, 아래 `AvatarContact.results.json`이 그 범위의 추가 증거다.

위 검사는 서버에서 위치와 시간을 주입한 통합 테스트다. 실제 플레이어의 자연 주행, 사람의 회피 난이도, 완주 시간 또는 솔로·듀오 조작 성공을 증명하지 않는다. `Tests/FiveThemesGeometry.studio.luau`와 `Tests/FiveThemesGeometry.results.json`은 통과 가능한 충돌 공간을 검사하기 위한 별도 기록이며 자연 주행과 구분한다.

### 하천 실제 3클라이언트 자동 패들 주행

`Tests/FiveThemesDrive.WildRiver.results.json`에 이전 제작 세션의 실행 결과를 보존한다. 실제 클라이언트 3개에서 솔로 1팀과 듀오 1팀이 Classic 모드로 동시에 주행했으며, 고유 기믹을 활성화했다. 일반 패들 RemoteEvent만 입력했고 위치·속도 보정은 사용하지 않았다.

| 항목 | 결과 |
| --- | --- |
| 듀오 완주 | 179.799초, 23개 체크포인트, 전복 0회 |
| 솔로 완주 | 182.677초, 23개 체크포인트, 전복 0회 |
| 복구 / 재탑승 요청 / 수영 관측 | 모두 0회 |
| 클라이언트 표시 | 3명 모두 미니맵·순위·관전 상태 수신 |
| 종료 정리 | 활성 맵·카약 제거, 물리 맵 참조 해제 |

이 최초 듀오 기록은 목표 최소 180초보다 약 0.201초 빨랐으므로 목표 범위 충족으로 표시하지 않는다. 복구·수영 횟수가 0인 정상 주행은 낙수 후 재탑승이나 상부 체크포인트 복구 검증을 대신하지 않는다. 현재 Place의 후속 하천 결과는 아래 최신 표를 따른다.

### 현재 정식 Place의 나머지 네 맵 자동 패들 주행

`Tests/FiveThemesDrive.batch.results.json`의 네 맵 모두 성공했다. 각각 실제 3클라이언트에서 솔로 1팀·듀오 1팀이 Classic 모드와 고유 기믹을 사용했다. 일반 패들 RemoteEvent를 입력하고 위치·속도 보정 없이 완주했다. **이 실행은 최신 R15 좀비·미라 교체와 접촉 동작 변경 전 결과**다.

| 맵 | 솔로 | 듀오 | 체크포인트 | 복구 / 재탑승 요청 |
| --- | --- | --- | --- | --- |
| Sewer | 190.570초 | 194.172초 | 23 | 0 / 0 |
| HauntedMansion | 188.769초 | 185.476초 | 24 | 0 / 0 |
| EgyptianOasis | 197.498초 | 187.643초 | 24 | 0 / 9 |
| LostOcean | 193.071초 | 190.344초 | 24 | 0 / 0 |

- 모든 팀이 순차 체크포인트와 결승을 통과했고 순위가 복제되었다. 네 맵 모두 세 클라이언트의 미니맵·순위 수신과 맵 이름/항로 교체를 확인했다.
- 이집트 솔로에서 수영 상태를 33회 샘플링하고 재탑승 요청 9회를 기록한 뒤 완주했다. 요청 수는 실제 낙수 횟수와 같다고 해석하지 않는다. 모든 맵에서 강제 체크포인트 복구와 전복은 0회였다.
- 각 맵의 관전 목록에 두 팀이 포함되었고 관전 상태 수신이 확인되었다. 이집트·바다의 솔로 클라이언트는 `sawSpectator=false`이므로 모든 플레이어가 관전으로 전환했다고 기록하지 않는다.
- 각 맵 종료 후 활성 맵·카약 제거와 물리 맵 참조 해제가 통과했다. 사람의 직접 조작 난이도, 모든 분기의 시간 이득, Chaos·NaturalDisaster·Escape의 전 구간 완주는 별도 검증이다.

### 최신 완주 기록과 하천 출발 경계 수정

`Tests/FiveThemesDrive.final.results.json`의 하천·귀신의 집·이집트 세 맵 모두 통과했다. 이 실행은 최신 R15 추격자를 포함한다. 아래 표는 현재 Place의 최신 기록을 맵별로 모은 것으로, 하수도·바다는 앞선 batch 기록이다. 입력은 기존 패들 RemoteEvent이며 테스트 코드가 주행 위치·속도를 보정하지 않는다. **제품의 자동 복구와 재탑승은 활성화되어 있다.**

| 맵 | 솔로 | 듀오 | 체크포인트 | 복구 / 재탑승 요청 | 솔로 / 듀오 전복 | 기록 |
| --- | --- | --- | --- | --- | --- | --- |
| WildRiver | 189.773초 | 192.138초 | 23 | 2 / 4 | 0 / 0 | final |
| Sewer | 190.570초 | 194.172초 | 23 | 0 / 0 | 0 / 0 | batch |
| HauntedMansion | 188.698초 | 185.518초 | 24 | 0 / 0 | 0 / 0 | final |
| EgyptianOasis | 199.558초 | 192.510초 | 24 | 4 / 10 | 1 / 1 | final |
| LostOcean | 193.071초 | 190.344초 | 24 | 0 / 0 | 0 / 0 | batch |

최신 세 맵 모두 세 클라이언트의 미니맵·순위·관전 상태 수신과 종료 정리가 통과했다. 이집트에서는 양쪽 팀이 각각 한 번 전복되고 총 복구 4회·재탑승 요청 10회 후 완주했다. 이를 장애물 접촉이 없거나 복구가 필요 없는 코스라고 해석하지 않는다.

하천에서는 출발점보다 약 1 stud 뒤로 밀렸을 때 상부 `WaterLevels` 영역을 벗어나 부력 목표가 41에서 기본값 9로 떨어지는 경계 문제가 확인되었다. 해당 실행의 복구 2회·재탑승 요청 4회를 기록한 뒤, 최초 수면·높이 영역·강바닥·둑을 상류로 120 studs 연장하는 편집 수정이 현재 Place에 적용되었다. **위 하천 완주 시간은 수정 전 기록이며, 수정 후 전체 코스를 다시 주행하지 않았다.**

수정 후 `Tests/WildRiverRecovery.results.json`의 분리 서버 검사가 통과했다. 출발점과 뒤쪽 10·30 studs 모두 Terrain 물과 부력 높이 41을 유지했다. 결승을 제외한 22개 체크포인트의 맵 이탈 후 복구에서 항로 방향·진행률·Terrain 물·목표 높이를 확인했다(상부 15개 높이 41, 하부 7개 높이 9). 종료 정리도 통과했다. 이 검사는 위치 주입을 사용하며 실제 플레이어의 자연 주행 검사를 대신하지 않는다.

### R15 추격자 접촉 통합 검사

`Tests/AvatarContact.results.json`에서 HauntedMansion의 `ZombieAvatar01`과 EgyptianOasis의 `MummyAvatar01` 모두 통과했다. 카약을 제작된 NPC 가까이 배치하고, 수영 후 재탑승 검사 전 카약을 한 번 바로 세우고 움직임을 초기화한 **제어된 검사**다. 자연 주행 완주 결과나 자연 상태에서의 재탑승 난이도로 해석하지 않는다.

- 탑승 보호 중 대상 획득·낙수를 막고, 보호 종료 후 실제 플레이어를 선택해 예고 및 추격했다.
- 각 약 4.493 / 4.329 studs 거리에서 기존 보호 규칙을 사용하는 `Physics:eject`가 허용되었다. 서버·복제 플레이어 상태와 제약이 래그돌로 전환되었고 체력 100을 유지했다.
- 약 12초의 카약 공통 재피격 유예, 관절 동작, 수영 회복 후 래그돌 제약 복원, 기존 재탑승 상호작용을 확인했다. 재탑승 후 양쪽 모두 실제 Seated 상태와 SeatWeld가 확인되었다.
- 보호된 탑승자를 반복적으로 넘어뜨리지 않았고, 종료 시 맵·카약 제거 및 NPC 원점·관절 자세 복원이 통과했다.

### 스크린샷

저장된 화면 자료는 아래와 같다. 하천 사진은 이전 제작 세션 자료이며 나머지 자료도 각각의 촬영 시점 상태를 보여준다. 스크린샷 자체는 최종 저장·전체 플레이 검증을 대신하지 않는다.

| 자료 | 파일 |
| --- | --- |
| 하천 현재 플레이 화면 / 이전 세션 | [WildRiver.playtest.jpg](../../Tests/Screenshots/WildRiver.playtest.jpg), [WildRiver.jpg](../../Tests/Screenshots/WildRiver.jpg) |
| 하수도 플레이 화면 | [Sewer.playtest.jpg](../../Tests/Screenshots/Sewer.playtest.jpg) |
| 귀신의 집 플레이 화면 / 전경 | [HauntedMansion.playtest.jpg](../../Tests/Screenshots/HauntedMansion.playtest.jpg), [HauntedMansion.jpg](../../Tests/Screenshots/HauntedMansion.jpg) |
| 이집트 플레이 화면 / 피라미드 | [EgyptianOasis.playtest.jpg](../../Tests/Screenshots/EgyptianOasis.playtest.jpg), [EgyptianOasis.pyramid.jpg](../../Tests/Screenshots/EgyptianOasis.pyramid.jpg) |
| 바다 플레이 화면 | [LostOcean.playtest.jpg](../../Tests/Screenshots/LostOcean.playtest.jpg) |
| 최신 좀비·미라 팔 뻗기 자세 | [ZombieMummy.raised-arms.jpg](../../Tests/Screenshots/ZombieMummy.raised-arms.jpg) |

## 남은 검증 및 품질 작업

- 하천 출발 수면 연장 후 전체 자연 주행은 반복하지 않았다. 출발 경계와 상·하부 체크포인트 복구는 위치 주입 검사로 확인했으며, 분기 항로의 실제 시간 이득과 사람의 조작 난이도는 별도 범위다.
- 재해와 기믹이 겹친 상황의 회피 공간 및 재피격 빈도, 낮은 사양·모바일에서의 조명/물리 성능.
- 최신 코드 상태의 모드 후보 2개·맵 후보 최대 6개 투표와 자연재해 경고 표시 검증. 네 맵 순차 실행의 정리·미니맵·순위 검증과 전체 모드 검증을 구분한다.
- 전체 런타임 재실행에서 Lighting.ClockTime의 초 단위 반올림 때문에 생긴 오탐을 수정했다. 비교 허용치는 ClockTime만 1.01초이며 다른 속성 검증은 그대로 유지했다. 수정 후 10회 재검사가 통과했다.
- 신규 맵 `Thumbnail`은 빈 값이다. 승인된 신규 이미지 제작·적용을 완료한 것으로 기록하지 않는다.
- 후속 구성 스크립트에 테마 환경음 참조를 추가했고 5종 전체의 오디오 로드가 통과했다. 실제 청각적 품질·공간감 평가는 남아 있다.
- 최종 Studio 읽기 검사에서 하수도 사다리 구성 Part 72개와 이집트 `CrumblingLintel` 1개(`Motion=Collapse`), 위 아이템 상자 수를 확인했다. 오브젝트·속성의 존재 확인을 붕괴 구조물의 실제 주행 중 동작 검증으로 확대 해석하지 않는다.

최종 Roblox 클라우드 저장은 버전 5이며 미게시다. 로컬 `.rbxl`은 이전 파일이므로 최신 맵 실행 시 현재 정식 Place를 연다. Git은 master의 최초 커밋 전 상태이며 커밋·푸시하지 않았다.
