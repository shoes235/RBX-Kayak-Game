# 승리 이모트 시스템 — 2026-12-03
## 구현 상태
36개 정의(개인/공용 28, 듀오 8)와 R6 절차식 동작 초안을 구현했다. 기존 PaddleData, ShopCatalog, 결과 처리와 연동한다. 서버 구매 검증, 중복 방지, 랜덤 장착 저장, 듀오 초대, 동기화 시각, 개인 건너뛰기, 고정 카메라 및 종료 정리를 지원한다.
VictoryConfig.Enabled=true로 승인된 1~3위 단상과 기존 victory_cheer를 재생한다. 신규 36종 정의는 PendingReview/IsEnabled=false를 유지한다. 단상 적용 및 최신 검증은 TOP_THREE_PODIUM.md를 참고한다.
AnimationId, PartnerAnimationId, IconId, SFXId는 빈 값이다. 동작은 SequenceId를 통한 자체 관절 연출이다. 개별 표정 자산과 효과음은 미완성이며 업로드된 썸네일 대신 ViewportFrame 포즈를 사용한다. 신규 시각 자산은 사용자 승인 전 판매/승리 연출에 활성화하지 않는다.
## 책임과 변경 파일
- VictoryEmoteData/Config: 36종 정의, 가격, 시간, 관절/발사 설정.
- VictorySequences/Renderer: R6 동작, 소품, 파티클, 래그돌. VictoryPresentation 충돌 그룹은 기존 레이스 그룹과 충돌하지 않는다.
- VictoryService/Client: 서버 확정 순위, 초대, 공통 시각, 관람, 카메라 복원.
- 기존 PaddleServer/Data/Shop/ShopClient/ShopWearables/ShopCatalog: 기존 결과·저장·상점 재사용.
- BuildVictoryUI: 편집 가능한 UI 및 충돌 그룹 설정. BuildVictoryReview: 검토 영역 자산 생성.
## 실제 검증
- 데이터/구매/장착/저장 실패 복구: 162개 검사 통과. 이 검사는 메모리 저장소 사용.
- 실제 DataStore: VictoryEmoteVerification_v1의 별도 테스트 키로 구매/장착/랜덤 저장 후 Play 종료, 새 Play에서 750코인 및 보유/장착/랜덤 복원 확인. 기존 사용자 저장소는 수정하지 않았다.
- 2클라이언트 자동 플레이: 21개 검사 통과. 솔로/듀오 실제 서버 결과 흐름, 패들 네트워크 입력, 양쪽 관람, 동기화, 고정 카메라, 보상 중복 없음, 정리, 미보유 팀원 참여, 팀원 종료 및 개인 대체. 완주는 스크립트 체크포인트 이동을 사용했으며 수동 전체 코스 주행은 아니다.
- 승인된 GUI 클릭: 상점 카테고리/등급/상품 선택, Viewport 미리보기, 건너뛰기 후 연출 제거와 CameraType 복원 확인.
- 모바일: Studio iPhone 17 Pro 가로 750x381 화면 배치 검사. 실제 모바일 기기 터치 검증은 아니다.
- 최종 렌더러: 36종 각 3회 반복, 종료 후 잔여 모델 없음, 충돌 그룹 할당 검사 통과.
- 아직 미검증: 연출 중 실제 리스폰, 모바일 실기기, 최종 변경 후 전체 레이스 회귀. 최종 변경은 충돌 분리, 반복 미리보기 효과 제거, 중복 round 방지다.
## 테스트 재실행
VictoryData.studio 및 VictoryRenderer.studio는 Edit MCP에서 실행한다. Renderer 테스트는 검토 자산과 충돌 그룹이 필요하다.
Persistence는 서버 테스트 모듈이며 분리된 카탈로그/데이터 모듈 fixture를 사용한다. Integration 서버 함수는 PaddleServer의 round/data/victory 등 실제 컨텍스트를 받으며 두 클라이언트 테스트 fixture와 함께 실행했다. 프로덕션 서버에 테스트 훅을 남기지 않았다.
실 서비스 DataConfig.StudioSessionOnly=true는 유지된다. 별도 실제 저장소 테스트 성공을 실제 서비스 설정 변경으로 오해하지 않는다.
## 승인 및 Git
AGENTS 17.3에 따라 신규 외형 승인 후 승인된 항목만 활성화해야 한다. 효과음/표정과 동작 품질 검토는 남아 있다.
작업 브랜치 codex/victory-system, 격리 worktree 사용. 기준 스냅샷 64a6c07. 대상 master는 커밋이 없는 활성 체크아웃이며 전체 프로젝트가 미추적 상태여서 안전한 병합을 수행할 수 없다. 사용자 파일을 덮어쓰거나 master를 강제로 이동하지 않는다. 원격 push는 하지 않았다.
