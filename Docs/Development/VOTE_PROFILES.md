# 투표 선택자 프로필 — 2026-12-03

- 서버 PaddleVoting이 VoteVoters 속성에 후보별 UserId 목록을 정렬하여 전달한다. 기존 투표 수와 투표 판정은 유지한다.
- PaddleSessionClient는 목록 변경을 구독하고 VotePortraits로 각 카드의 사진을 갱신한다. 같은 수의 표가 다른 사용자에게 바뀌어도 갱신된다.
- StarterGui.SessionHUD.Vote.Option1~6.Voters는 편집 가능한 가로 스크롤 영역이다. AvatarTemplate은 숨겨진 원형 32px 이미지이며 런타임에는 이 템플릿만 복제한다. 기존 모드/맵 공통 투표 UI에 적용된다.
- Roblox AvatarHeadShot 썸네일 URL을 사용한다. 별도 생성 그림이나 업로드가 없다.
- ConfigureVotePortraits.studio.luau는 Edit 모드 전용이며 적용 여부를 기록해 중복 확장을 방지한다. 카드 높이를 42px 늘리고 기존 PC/세로 화면 레이아웃을 함께 조정한다.

## 검증

- 연결된 Studio의 Edit 모드에서 적용했다. Play Mode는 시작하거나 중단하지 않았다.
- 분리된 메모리 객체로 Tests/VotePortraits.studio.luau 실행: 초기 상태, 2인 투표, 재투표, 중복 갱신, 잘못된 후보, 퇴장, 초기화, 30명 목록 생성/정리, 6개 카드의 4개 레이아웃 영역 검사 통과.
- 변경된 런타임 스크립트 3개 loadstring 문법 검사 통과.
- 실제 다중 클라이언트 동기화, 네트워크 썸네일 로딩, 모바일 터치/가로 스크롤의 시각 검증은 미실시.

## 작업 환경

- codex/shop-mixed의 04c6053을 기준으로 codex/vote-profiles 작업 브랜치와 별도 worktree를 사용했다.
- 사용자 기본 checkout의 master는 최초 커밋이 없고 파일이 모두 추적되지 않은 상태다. 기본 checkout 파일을 덮어쓰거나 브랜치를 전환하지 않았다.
- 기본 브랜치 통합은 보류한다. Git 원격은 설정되어 있지 않으며 푸시하지 않는다.
- Source의 서버/클라이언트 파일은 연결된 Studio의 최신 원문을 확인한 뒤 이번 변경을 적용한 사본이다.
