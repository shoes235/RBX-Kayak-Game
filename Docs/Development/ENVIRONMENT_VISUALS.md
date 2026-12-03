# 환경 비주얼 적용 기록 — 2026-12-02

사용자의 후속 지시에 따라 카약·패들 이후 환경 작업을 진행했다. 마지막 로비 결과는 LOBBY_REDESIGN.md를 따른다.

- 기존 12개 맵 확인. 원래 7개 맵에 테마 장식, 체크포인트 부표·표지, 출발·결승 구조물과 랜드마크를 추가했다. 상세하게 제작된 나머지 5개 맵의 장식은 보존했다.
- 7개 맵의 조명·물·Atmosphere·Sky·색보정 프리셋을 추가하고 PaddleMaps의 기존 환경 복원 경로에 연결했다.
- PaddlePresentation 클라이언트와 EnvironmentConfig 추가: 패들 끝 수면 레이캐스트 물보라, 입수 효과, 속도별 물살, 완주 효과, 팀 상태·체크포인트·카운트다운, 제한된 FOV·카메라 흔들림.
- 기존 HUD 글꼴·테두리를 정리하고 편집 가능한 RacePresentation ScreenGui를 추가했다. 모바일 세로 화면의 Coins 폭을 제한했다.
- 관전 카메라에서 스트리밍 중 Lobby.Deck이 없어질 때 SpectatorConfig.LobbyFocus를 사용하도록 수정했다.

검증: 원본 12개 맵 14,024개 Part의 크기·좌표·충돌·질량 속성과 기존 Attributes 일치를 확인했다. 다인 테스트에서 12개 환경 적용/복원, A/D 안내, 패들 물보라, 래그돌 해제·재탑승, 완주 및 물살 정리 단계가 관측됐다. 일부 실행의 최종 결과 전달이 nil로 종료되어 전체 다인 테스트 최종 성공으로 기록하지 않는다. 복제 시 Hull이 늦게 도착하는 경우를 위해 이펙트 등록 시 WaitForChild를 적용했다.

별도 단일 Play에서 실제 A/D 키 입력으로 FOV 최고 74.84, 패들 물보라와 물살 활성화를 확인했다. 완주 후 FOV=70, 초기화 후 물살 Attachment=0이었다. WildRiver 재시작 후 높이 Y=40 수면의 물보라를 확인했다. 로비 Deck을 클라이언트에서 일시적으로 제외한 관전 테스트에서도 새 오류 없이 관전 카메라와 FOV=70이 유지됐다.

iPhone 17 Pro 가로·세로, Galaxy A06 가로 화면을 캡처해 확인했다. 실제 모바일 단말 성능과 최대 인원 부하는 미검증이다. 기존 에셋 203785492 경고는 미해결이다. 12개 맵 전체 스크린샷 모음은 이후 로비 재디자인 요청으로 전환하면서 완성하지 않았다.

주요 파일: `PaddleMaps.luau`, `PaddleSpectatorCamera.luau`, `SpectatorConfig.luau`, `Visuals/PaddlePresentation.client.luau`, `Visuals/EnvironmentConfig.luau`, `Visuals/PolishOriginalMaps.studio.luau`, `Visuals/ConfigureEnvironment.studio.luau`. 테스트 자료는 비활성 ServerStorage.EnvironmentVerification에 보관했다.

[실제 패들 주행 화면](Environment/paddle-action.png). 이전 VISUALS.md의 Effects 템플릿 미사용 설명은 이 작업 이후에는 적용되지 않는다.

## 12개 코스 환경 개편 · 2026-12-03

수면에서 본 실루엣을 기준으로 근경의 포말과 방향 표식, 중경 랜드마크, 원경을 배치했다. 물줄기와 제방 높이가 다른 WildRiver는 수면 Y40 구간과 둔덕 Y48을 별도로 측정했다. 실내 코스 두 곳은 기존 기둥과 배관에서 공간을 확보한 뒤 펌프와 예배당을 배치했다.

| 맵 | 중경과 원경 |
|---|---|
| WildRiver | 목재 물레방앗간, 침식된 강변과 침엽수 |
| RapidCanyon | 급류 위 목재 철교, 양안의 사암 절벽과 정박소 |
| TropicalIsland | 서핑 보드가 놓인 해변 정자, 야자수와 모래섬 |
| PirateBay | 부서진 선체의 용골과 돛대, 해안 정박지 |
| FrozenOcean | 얼음에 드러난 화석 갈비뼈, 빙하 능선 |
| LostOcean | 천문 관측기, 항로 후반 우안의 해식 아치와 암초 |
| StormySea | 해안 레이더와 경광 표식, 먹구름 아래 해안 능선 |
| FloodedCity | 인양 크레인과 화물, 잠긴 시가지 옥상 |
| VolcanicIsland | 열기가 비치는 현무암 기둥과 칼데라 |
| Sewer | 대형 밸브 펌프와 증기, 철제 통로와 배수 설비 |
| HauntedMansion | 수로 옆 예배당, 묘비와 희미한 유령 장식 |
| EgyptianOasis | 수로 위 신전 보와 태양 문양, 사암 기둥과 오아시스 |

환경 조명은 서버 맵 로더가 적용하고 해제한다. 다른 모드가 설정한 안개를 레이스 클라이언트가 덮어쓰던 처리를 제거했다. 움직이는 장애물 장식은 원래 충돌체에 용접했으며 붕괴하는 다리와 함께 숨겨진다. 외곽 가림 여부를 전체 경로 노드에서 미리 계산해 스트리밍 중 일부 노드만 도착해도 일관되게 처리한다.

맵은 place에 저장된 편집 가능 모델이다. 다시 만들 때는 `Tools/BuildMapArtInstaller.ps1 -MapId <맵 이름>`이 출력한 Luau를 전용 사본의 Edit 모드에서 실행한다. 맵 작업 후 `-RuntimeOnly`의 출력을 적용하면 조명·장애물 경고·소개 사진·배경 가림 정보도 갱신된다. 해식 아치의 Blender 원본과 재생성 스크립트는 `Assets/MapGeometry`에 있다. 실제 맵에는 충돌 없는 정적 UnionOperation 한 개만 들어간다.

[같은 구도의 맵별 전후 비교](../../Tests/MapArtReview/BeforeAfter.jpg) · [맵 소개 이미지](../../Tests/MapArtReview/Introductions.jpg) · [휴대폰 가로 주행 캡처](../../Tests/MapArtReview/Mobile)

성능 기록은 `Tests/MapArtReview`의 PC 및 iPhone13 JSON 쌍을 사용한다. 각 맵 출발 후 같은 시간 범위에서 클라이언트 RenderStepped를 샘플링했다. 개선 후에는 랜드마크 구간에서도 별도로 기록했다. 경로 검사는 실제 패들 입력 후 서버가 카약을 각 체크포인트 전후에 순차 배치해 결승 판정까지 확인하는 방식이다. 디바이스 시뮬레이터 수치는 호스트 PC에서 측정한 값이다.

| Studio 측정 | 변경 전 프레임 중앙값 / p95 | 변경 후 프레임 중앙값 / p95 | 변경 전후 로딩 중앙값 |
|---|---:|---:|---:|
| PC | 66.64 / 68.09 ms | 66.66 / 68.10 ms | 386 → 387.5 ms |
| iPhone 13 시뮬레이터 | 16.63 / 18.11 ms | 66.60 / 68.03 ms | 386 → 386 ms |

각 열은 12개 맵 측정값의 중앙값이다. 모바일 시뮬레이터는 같은 749×388 뷰포트에서 3초당 표본이 약 181개에서 46개로 줄었다. 최종 PC 측정도 3초에 약 46개였다. 호스트의 백그라운드 렌더링 제한과 맵 자체의 비용을 이 기록으로 분리할 수 없어 모바일 실기기 프레임 성능은 미확정이다.
