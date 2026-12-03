# 레이스 진행 및 팀 순위 — 2026-12-02

## 구현

- `PaddleRace`: 맵 `Checkpoints`의 `Order`를 1부터 연속 검증한다. 마지막 게이트가 결승선이다. 카약 Hull이 다음 게이트의 로컬 +Z에서 -Z로 폭·높이 안을 통과해야 진행한다. 역방향, 순서 건너뛰기, 한 샘플의 과도한 위치 이동은 인정하지 않는다.
- 실시간 순위는 카약 팀 단위다. 통과 체크포인트 수와 다음 게이트까지 항로 선분에 투영한 진행률을 비교한다. 미완주 동률은 카약 ID로 안정적으로 정렬한다.
- 결승 교차 시각을 서버 샘플 사이에서 보간한다. 같은 프레임의 완주 팀도 이 시각으로 정렬해 `finishRank`를 확정한다. 정확히 같은 교차 시각은 카약 ID로 정한다. 팀원이 나가도 해당 라운드 기록은 남긴다.
- `PaddleServer`: 실제 출발 시각으로 시간을 측정한다. 완주 카약은 물리 업데이트·충돌·재탑승 대상에서 제외한다. 완주자는 로비에서 남은 팀을 관전한다. `PaddleSpectators`가 팀 선택과 추가 스트리밍 포커스를 관리한다.
- `PaddleClient`: 관전 중 패들·아이템 입력을 숨기고 `PaddleSpectatorCamera`에 시점을 맡긴다. Studio에 저장된 `PaddleHUD.Spectator` 패널에 팀원·순위·체크포인트를 표시한다. 최신 관전 구현 및 검증은 [관전 시스템](SPECTATING.md)을 참고한다.
- 제한시간 종료 시 미완주 팀은 `RaceStatus=DNF`로 확정한다. 기존 결과 패널에 순위와 완주 시간 또는 DNF를 표시한다. 기본 제한시간 300초와 결과 10초는 `RoundConfig`를 유지한다.
- 물에 빠진 팀원은 기존 래그돌·수영·재탑승을 사용한다. 카약 유실·복구 불능은 마지막 체크포인트로 돌아가며 진행도는 유지한다. 캐릭터 재생성 시에도 팀 소속을 유지하고 체크포인트로 복구한다. 사망 탈락 처리를 제거했으며 HP·회복 시스템은 추가하지 않았다.

## 설정

- `ReplicatedStorage.PaddlePanic.RaceConfig`: `MaxSampleDistance=45`, `RespawnOffset=7`, `RankInterval=0.2`.
- 체크포인트는 Studio에서 편집 가능한 각 맵의 기존 Part를 사용한다. `Order`는 중복 없이 연속이어야 하며 게이트의 LookVector가 전진 방향이다. 진행률은 인접 게이트 중심을 연결한 수평 선분 기준이므로 굽은 항로에는 굽이에 게이트를 배치한다.
- 서버 소유 카약으로 판정한다. 이 검증은 체크포인트 생략과 큰 단일 샘플 이동을 거부하며, 모든 종류의 치트 탐지를 보장하는 시스템은 아니다.

## 검증

- Studio Edit 실행: `Tests/RaceRules.luau` 29개 통과. 7개 맵의 순차 완주·순서 생략·게이트 범위 이탈, 회전 항로, 역주행, 큰 순간 이동, 보간 시각, 최종 순위 고정, 중복 Order를 검증했다.
- Studio 3클라이언트 실행: `Tests/RacePlaytest.server.luau`와 클라이언트 스크립트로 17개 통과. 듀오·솔로 팀 배정, 생략 완주 거부, 래그돌 후 재탑승, 체크포인트 복구, 캐릭터 교체, 듀오 완주, 두 클라이언트의 실제 관전 대상 및 조작 숨김, 순위 고정, DNF, 결과, 리셋을 검증했다.
- 결과 원문: `Tests/RacePlaytest.results.json`. 통합 테스트는 서버에서 카약을 게이트 앞뒤로 이동하고 제한시간을 단축한다. 자연 주행 전체 코스·최대 인원 부하·실기기 검증은 이번 범위에 포함하지 않았다.
- 재실행 시 테스트 두 스크립트를 각각 ServerScriptService와 StarterPlayerScripts에 임시 설치하고, 공유 폴더에 `RaceTestReport` RemoteEvent를 만든 뒤 `StudioTestService:ExecuteMultiplayerTestAsync(3,"RaceIntegration")`를 실행한다. 테스트 완료 후 세 임시 객체를 제거한다. 테스트용 시간·최소 인원 변경은 테스트 서버에만 적용한다.
- 프로젝트의 기존 에셋 `203785492` 타입 불일치 경고가 클라이언트 로그에 남아 있다. 이번 레이스 기능과 별개이며 에셋을 교체하지 않았다.

## 변경 범위

`Source/PaddleRace.luau`, `RaceConfig.luau`, `PaddleServer.luau`, `PaddleClient.luau`, `PaddlePhysics.luau`의 복구 샘플 초기화 연결, 검증 스크립트, README와 이 문서. 동시에 반영된 수영 자세 및 자유 시점 카메라 변경을 유지했다. Source 사본과 Studio의 해당 5개 스크립트가 일치함을 확인했다.
