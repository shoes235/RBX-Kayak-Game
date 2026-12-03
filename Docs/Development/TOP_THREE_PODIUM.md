# 1~3위 승리 단상 — 2026-12-03
## 적용
사용자가 확인한 은색 2위(화면 왼쪽), 금색 1위(가운데), 동색 3위(오른쪽) 단상을 승인 후 ReplicatedStorage.PaddlePanic.VictoryAssets.Stage에 적용했다.
서버가 확정한 완주 순위 1~3위만 표시한다. 미완주/4위 이하/중복 순위는 제외하며, 순위가 비면 해당 자리를 다른 순위로 채우지 않는다.
솔로는 순위당 1명, 듀오는 팀당 최대 2명의 관람용 아바타를 사용한다. 실제 캐릭터와 레이스 물리는 이동하지 않는다.
공통 서버 시각으로 재생하고 고정 카메라를 사용한다. 연출 중 기존 HUD를 숨기며, 자연 종료/건너뛰기/캐릭터 제거/Results 종료 때 카메라와 HUD를 복원한다.
## 모션과 승인 범위
이번 승인은 단상 외형에만 적용했다. 신규 R6 이모트 36종은 PendingReview/비활성 상태를 유지한다.
기본 모션은 기존에 승인된 VictoryCheer 애니메이션(실제 ID 85832294109910)을 재사용한다. 이 기존 모션은 R15이므로 기본 단상 아바타도 R15이다. 신규 R6 이모트는 승인 후 R6 관절 렌더러를 사용한다.
VictoryConfig.Enabled=true, MaxRank=3. 기존 별도 착용물 스크립트의 Results 모션은 중복 재생을 막았다.
## 검증
- Edit 검증 통과: 상위 3위 필터, 누락 순위 유지, 중복 라운드 방지, 듀오 6명 패킷, 승인된 기본 모션 선택, 단일 완주자, 캐릭터 제거 정리, 미완주 제외.
- 실제 Play 단일 클라이언트: 테스트 아바타를 6곳에 배치하여 3개 단상/6개 로드된 애니메이션, 최종 렌더 시점 고정 카메라, HUD 숨김, 종료 후 HUD/카메라 복원 및 모델 제거 통과. 이 검사는 6명의 실제 접속자가 아니다.
- 실제 독립 3클라이언트 테스트: 각 클라이언트의 실제 플레이어가 솔로 레이스를 완주한 뒤, 실제 결과 함수에서 전달한 순위와 플레이어 ID가 일치함을 확인했다. 모든 클라이언트에서 3명의 아바타/3개의 애니메이션, 카메라 고정, 종료 정리, 보상 추가 없음, 로비 리셋 통과.
- 위 레이스 완주는 스크립트 체크포인트 통과를 사용했다. 전체 코스 수동 주행/6클라이언트 듀오 완주/모바일 실기기 테스트는 이번에 하지 않았다.
- 테스트용 서버 훅, RemoteEvent, LocalScript, ModuleScript를 제거했다. 실제 프로덕션 DataStore는 사용하지 않았다.
- 콘솔에 기존 자산 203785492의 타입 불일치 경고가 남아 있으며 이번 단상과 무관하다.
## 파일
VictoryService/Client/Config/Renderer, PaddleServer, PaddleShopWearables 변경.
BuildTopThreeReview/InstallApprovedPodium은 승인 단상 재현·적용 코드다.
TopThreePodium.studio, PodiumRuntime.client, PodiumRace.server/client는 테스트 코드다. PodiumRace 서버 함수에는 기존 PaddleServer의 data/round/physics/kayaks/sessions/voting/modes/victory 컨텍스트가 필요하다.
## Git
codex/victory-system에서 분기한 codex/victory-podium 격리 worktree 사용.
검증 후 codex/victory-system에 통합한다. master는 여전히 최초 커밋 없는 활성 체크아웃이므로 변경하지 않는다. 원격 push 및 Roblox 게시는 하지 않는다.
