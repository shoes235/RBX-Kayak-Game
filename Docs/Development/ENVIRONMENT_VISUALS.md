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
