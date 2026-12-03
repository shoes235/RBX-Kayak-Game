# Place 및 병행 작업 조사

2026-12-03 기준. 기준 커밋 `c80ffe3`의 바이너리를 비교 기준으로 사용했다. 아래 수치는 디스크에 저장된 place의 직렬화된 객체에 대한 값이다. 실행 중 생성되는 객체와 Studio의 미저장 변경은 별도 검증이 필요하다.

## 조사 범위

등록 worktree 33개, 로컬 및 원격 추적 브랜치 55개, 통합 이전 디스크 place 315개, 브랜치가 참조하는 place blob 27개를 조사했다. 디스크 사본과 브랜치 파일을 합친 SHA-256 고유 내용은 39개다. 조사 도중 갱신 중이던 이 작업의 격리 사본은 수량에서 제외했다. 각 바이너리의 INST, PROP, PRNT, SSTR 청크를 해독해 스크립트 계층 경로 및 개행·끝 공백을 정규화한 Source SHA-256을 비교했다. 아래 스크립트 수는 고유 계층 경로 수다.

## 바이너리 내용

|SHA-256 앞 12자리|파일명|인스턴스|스크립트 경로|기준과 다른 스크립트(공통 경로)|기준에 없는 스크립트 경로|디스크 위치|
|---|---|---:|---:|---:|---:|---|
8a8e6dbe2715|Paddle Panic.before-hud.rbxl|26902|36|22|0|25개 작업본
40c4395d3aef|Paddle Panic.before-five-themes.rbxl|27229|45|25|0|25개 작업본
f703e2344cb3|Paddle Panic.before-curves.rbxl|2084|17|13|0|25개 작업본
45377e87ed34|Paddle Panic.before-coop.rbxl|7731|18|13|0|25개 작업본
c9478f135f77|Paddle Panic.before-spectator.rbxl|26821|29|17|0|25개 작업본
8ef48ccbe3ca|Paddle Panic.before-rewards.rbxl, Paddle Panic.before-visuals.rbxl|7736|20|15|0|25개 작업본
aa1b62e77103|Paddle Panic.before-physics.rbxl|316|10|9|0|25개 작업본
6cc5aa7eba66|Paddle Panic.before-modes.rbxl|27120|38|22|0|25개 작업본
6d443c2af666|Paddle Panic.before-maps.rbxl|345|15|12|0|25개 작업본
16bbbdbe978f|Paddle Panic.before-swim-fix.rbxl|2084|17|14|0|25개 작업본
e26b757e6bd1|Paddle Panic.rbxl, VisualPolishReview.rbxl|27267|47|26|0|., 외부/tsunami-multi-wave/RBX-카약게임, .worktrees/cash-shop-design, .worktrees/cash-shop-integration, .worktrees/race-item-expansion, .worktrees/visual-polish, 외부/ChatGPT/RBX-카약게임-codex-race-visibility
2e43b72512e5|Paddle Panic.rbxl|149811|158|18|0|.worktrees/apply-draw-tabs
2c32630a2076|AppliedTabsCheck.rbxl, Race42Review.rbxl, BeforeRace42Active.rbxl|149536|153|26|0|.worktrees/apply-draw-tabs, .worktrees/race-items-42
de761af15078|BeforeTabs.rbxl|149430|153|26|0|.worktrees/apply-draw-tabs
28c68e4f7426|BubblePickupIntegration.rbxl, Paddle Panic.rbxl|27298|49|26|0|.worktrees/bubble-pickup-review
94136a4aad36|DrawComicIntegrated.rbxl, Paddle Panic.rbxl|158859|161|0|0|.worktrees/draw-comic, .worktrees/integrate-dec03
1f5ad2cfafc6|ReelReview.rbxl, Paddle Panic.rbxl|151644|158|6|0|.worktrees/draw-reel, .worktrees/marina-draw-polish
3e552e9cfdbb|Paddle Panic.rbxl|151645|159|6|0|.worktrees/draw-reel
c6fdc1dbae03|Duo16CycleReview.rbxl|149430|153|25|0|.worktrees/duo16-cycle
7b3ef093814a|Paddle Panic.rbxl, ForgeAssetsReview.rbxl|149708|153|16|0|.worktrees/duo16-cycle, .worktrees/forge-assets, .worktrees/gameplay-polish-2
52e5657d9c7f|ForgeAssetsScreenQA.rbxl|149549|150|23|0|.worktrees/forge-assets
d6bcd941ae10|Paddle Panic.rbxl|149667|150|18|0|.worktrees/forge-assets
f67cc4a3a370|Paddle Panic.rbxl|27267|47|26|0|.worktrees/larger-lobby-icons
62ad2fc923f3|Paddle Panic.rbxl|27320|47|24|0|.worktrees/lobby-arcade
461188a86f4d|Paddle Panic.rbxl|27314|47|24|0|.worktrees/lobby-comic-icons
895ced986253|MarinaReview.rbxl|151647|161|3|0|.worktrees/marina-draw-polish
0058fabaa244|Paddle Panic.rbxl|27314|47|24|0|.worktrees/mobile-lobby-scale
82349b8491ef|AnimationReview.rbxl|152499|152|31|27|.worktrees/paddle-animation
88e8a5f90b03|Paddle Panic.rbxl|27796|48|24|0|.worktrees/party-server-ui
2e61f4c45e42|Paddle Panic.rbxl|150696|158|8|0|.worktrees/race-items-42
eee87b7ef3d6|Race42GitReview.rbxl, Paddle Panic.rbxl|150696|158|8|0|.worktrees/race-items-42, .worktrees/remove-item-mode
29b59e302459|Paddle Panic.rbxl|28416|48|24|0|.worktrees/session-polish
1f1f024aa38c|패들패닉-통합.rbxl|158577|157|10|0|.worktrees/visual-polish
bab553265764|KayakPolish12.rbxl|149327|146|21|0|.worktrees/visual-polish
3f8340067e95|Paddle Panic.rbxl|27267|47|26|0|Git 전용
1ae22811cc3d|Paddle Panic.rbxl|27273|47|26|0|Git 전용
56a2bf35c3ac|Paddle Panic.rbxl|27267|47|26|0|Git 전용
415315697d0a|Paddle Panic.rbxl|158857|159|4|0|Git 전용
dea80c74530c|Paddle Panic.rbxl|149327|146|21|0|Git 전용

## 브랜치와 기존 통합 이력

|브랜치|HEAD|기준 커밋의 조상|Paddle Panic.rbxl SHA-256 앞 12자리|
|---|---|---|---|
codex/apply-draw-tabs|297aa69|예|2e43b72512e5
codex/bubble-pickup-review|23db054|아니오|28c68e4f7426
codex/canonical-place|c80ffe3|예|94136a4aad36
codex/cash-shop-design|2681dae|아니오|e26b757e6bd1
codex/draw-box-tiers|384158f|예|2e43b72512e5
codex/draw-comic|c80ffe3|예|94136a4aad36
codex/draw-reel|6f08892|예|3e552e9cfdbb
codex/duo16-cycle|fe57790|예|7b3ef093814a
codex/feat-victory-cheer|043e53f|예|없음
codex/fix-paddle-loop|d58cb6e|아니오|없음
codex/fix-race-visibility|cbc2bcb|예|e26b757e6bd1
codex/forge-assets|8e9a9c3|예|d6bcd941ae10
codex/gameplay-polish-2|36601d7|예|7b3ef093814a
codex/integrate-dec03|c80ffe3|예|94136a4aad36
codex/kayak-speed|8a1a71c|예|e26b757e6bd1
codex/larger-lobby-icons|f9b564c|예|3f8340067e95
codex/lobby-arcade|e357596|예|1ae22811cc3d
codex/lobby-comic-icons|dab2dd5|예|56a2bf35c3ac
codex/map-art-12|eeb8690|예|415315697d0a
codex/map-introduction|3d22add|예|없음
codex/marina-draw-polish|dd5bd73|예|1f5ad2cfafc6
codex/meme-kayaks|67dc28b|예|40c4395d3aef
codex/mobile-lobby-scale|c033c31|예|e26b757e6bd1
codex/paddle-animation|25ad409|아니오|없음
codex/party-server-ui|2f5b838|예|88e8a5f90b03
codex/r6-emote|043e53f|예|없음
codex/race-item-expansion|90895d5|예|e26b757e6bd1
codex/race-items-42|3158acb|예|2e61f4c45e42
codex/remove-item-mode|7b19abf|예|eee87b7ef3d6
codex/robux-shop|b80218d|예|없음
codex/session-polish|95ca9cc|예|29b59e302459
codex/shop-blue-palette|ce48158|아니오|없음
codex/shop-card-layout|b80218d|예|없음
codex/shop-dither|9ac8e8a|아니오|없음
codex/shop-dot-size|54abfcb|아니오|없음
codex/shop-dots30|daa8063|아니오|없음
codex/shop-gradient|202754c|아니오|없음
codex/shop-halftone|536d057|아니오|없음
codex/shop-mixed|d58cb6e|아니오|없음
codex/shop-navigation|fe4b651|예|없음
codex/shop-palette|cb32a3d|아니오|없음
codex/shop-preview-readability|2145baf|아니오|없음
codex/shop-round-dots|fa8aeed|아니오|없음
codex/shop-trail-aura|ef5e0a3|아니오|없음
codex/shop-visual2|aaeb7e8|아니오|없음
codex/shop-white-border|ffbd342|아니오|없음
codex/skin-team-tints|b0c9a91|예|e26b757e6bd1
codex/victory-podium|dccbab4|예|없음
codex/victory-system|aaeb7e8|아니오|없음
codex/visual-polish|a3e17b3|아니오|e26b757e6bd1
codex/vote-profiles|5a6ef78|아니오|없음
main|8a1a71c|예|e26b757e6bd1
origin/codex/integrate-dec03|b092dbe|예|dea80c74530c
origin/codex/session-polish|95ca9cc|예|29b59e302459
origin/main|90895d5|예|e26b757e6bd1

## 작업 디렉터리 변경

|작업 디렉터리|브랜치|HEAD|변경/미추적 파일 수|변경된 소스 및 미추적 place|
|---|---|---|---:|---|
.|main|8a1a71ce|35|M Source/ApplyLobbyArcade.studio.luau, M Source/ApplyUITheme.studio.luau, M Source/BuildMapIntroUI.studio.luau, M Source/BuildShopUI.studio.luau, M Source/ConfigureSessionPopups.studio.luau, M Source/MapIntroduction.luau, M Source/PaddleClient.luau, M Source/PaddleDisasters.luau, M Source/PaddleLoadingClient.client.luau, M Source/PaddleMaps.luau, M Source/PaddleServer.luau, M Source/PaddleShopClient.client.luau, M Source/RoundManager.luau, M Source/ShopCatalog.luau, M Source/Visuals/EnvironmentConfig.luau
외부/tsunami-multi-wave/RBX-카약게임|detached|c033c313|1|M Source/PaddleDisasters.luau
.worktrees/apply-draw-tabs|codex/apply-draw-tabs|297aa690|12|?? AppliedTabsCheck.rbxl, ?? BeforeTabs.rbxl
.worktrees/bubble-pickup-review|codex/bubble-pickup-review|23db0544|3|?? BubblePickupIntegration.rbxl
.worktrees/canonical-place|codex/canonical-place|c80ffe3d|5|M Source/Visuals/EnvironmentConfig.luau, M Source/Visuals/PaddlePresentation.client.luau, ?? Source/Visuals/GraphicsQuality.client.luau, ?? Source/Visuals/InstallGraphicsQuality.studio.luau
.worktrees/cash-shop-design|codex/cash-shop-design|2681daee|0|—
.worktrees/cash-shop-integration|detached|0001f042|0|—
.worktrees/draw-comic|codex/draw-comic|c80ffe3d|9|?? DrawComicIntegrated.rbxl
.worktrees/draw-reel|codex/draw-reel|6f08892a|5|?? ReelReview.rbxl
.worktrees/duo16-cycle|codex/duo16-cycle|fe57790e|1|?? Duo16CycleReview.rbxl
.worktrees/forge-assets|codex/forge-assets|8e9a9c32|91|?? ForgeAssetsReview.rbxl, ?? ForgeAssetsScreenQA.rbxl
.worktrees/gameplay-polish-2|codex/gameplay-polish-2|36601d7a|0|—
.worktrees/integrate-dec03|codex/integrate-dec03|c80ffe3d|0|—
.worktrees/larger-lobby-icons|codex/larger-lobby-icons|f9b564c0|1|—
.worktrees/lobby-arcade|codex/lobby-arcade|e3575967|3|—
.worktrees/lobby-comic-icons|codex/lobby-comic-icons|dab2dd55|1|—
.worktrees/marina-draw-polish|codex/marina-draw-polish|dd5bd732|20|?? MarinaReview.rbxl
.worktrees/mobile-lobby-scale|codex/mobile-lobby-scale|c033c313|1|—
.worktrees/paddle-animation|codex/paddle-animation|25ad4098|19|?? AnimationReview.rbxl
.worktrees/paddle-loop|codex/fix-paddle-loop|d58cb6eb|1|—
.worktrees/party-server-ui|codex/party-server-ui|2f5b8389|0|—
.worktrees/r6-emote|codex/r6-emote|043e53f4|0|—
.worktrees/race-item-expansion|codex/race-item-expansion|90895d58|0|—
.worktrees/race-items-42|codex/race-items-42|3158acb4|68|?? BeforeRace42Active.rbxl, ?? Race42GitReview.rbxl, ?? Race42Review.rbxl
.worktrees/remove-item-mode|codex/remove-item-mode|7b19abf3|0|—
.worktrees/robux-shop|codex/robux-shop|b80218d4|9|M Source/PaddleData.luau, M Source/PaddleShop.server.luau, M Source/PaddleShopClient.client.luau, ?? Source/ApplyCashShopUI.studio.luau, ?? Source/CashShopConfig.luau, ?? Source/PaddleCashShop.server.luau
.worktrees/session-polish|codex/session-polish|95ca9cc1|0|—
.worktrees/shop-trail-aura|codex/shop-trail-aura|ef5e0a34|17|—
.worktrees/victory-cheer|codex/feat-victory-cheer|043e53f4|0|—
.worktrees/victory-system|codex/victory-system|aaeb7e8c|0|—
.worktrees/visual-polish|codex/visual-polish|a3e17b38|3|?? KayakPolish12.rbxl, ?? VisualPolishReview.rbxl, ?? 패들패닉-통합.rbxl
.worktrees/vote-profiles|codex/vote-profiles|5a6ef786|0|—
외부/ChatGPT/RBX-카약게임-codex-race-visibility|codex/fix-race-visibility|cbc2bcb9|0|—

## 통합 판단에 필요한 차이

- 기존 루트 `main` 사본에는 27,267개 인스턴스와 47개 스크립트 경로가 있다. 맵 아트 및 추첨 연출 통합 커밋 `c80ffe3`에는 158,859개와 161개가 있다.
- `패들패닉-통합.rbxl`의 전체 계층을 비교했을 때 기준 사본에 없는 하위 트리는 `ServerStorage.BeforeMarinaFestival.MarinaVisuals.MarinaTrim` 한 개다. 이 백업에는 기준 사본에 없는 경로 14개가 있고 그 경로에 속한 인스턴스는 40개다. 이름이 같은 객체의 시각 속성은 별도 비교가 필요하다.
- 두 대형 사본에서 내용이 다른 공통 스크립트는 PaddlePresentation, UIVisualMotion, ModeConfig, EnvironmentConfig, ShopCatalog, PaddleData, PaddlePhysics, PaddleRewards, LegacyPaddleGear, PaddleServer다. 기준 사본에만 RaceDeckController, LobbyDotLoading, ProductArt, RaceDeck이 있다.
- `c80ffe3` place 안의 BubblePickupClient는 bubble-pickup-review와 동일하다. CashShopConfig 및 PaddleCashShop은 cash-shop-design과 동일하다. ShopPreviewCamera 및 ShopVisualConfig는 shop-visual2와 동일하다. PaddleAnimationData, PaddleAnimationPlayback, PaddleAnimationPose, PaddleAnimationPreview, PaddleR6Grip, PaddleShopWearables, PaddleVisualClient, PaddleVisualServer, ShopRotationConfig는 fix-paddle-loop와 동일하다. 이 비교에는 직렬화된 Source의 정규화 해시를 사용했다. Git 조상 여부만으로 해당 기능의 보존 여부를 판단하면 이 변경들을 중복 적용할 수 있다.
- 외부 tsunami 작업본의 미커밋 변경에는 쓰나미 3파, 파도 간격 26이 있다. 기준 소스의 PaddleDisasters에도 같은 설정과 파도별 위치 갱신이 있다.
- 기준 place의 Workspace에 ShopReview, ShopReviewV2, PaddleReviewV2, PaddleReviewV3, PaddleReviewFinal, ShopEffectsReview, WearableReview, EmotePackReview, ExplosionAssetReview, VictorySystemReview가 남아 있다. ServerStorage에는 VisualVerification, EnvironmentVerification, DailyShopVerification, MemeKayakReviewOriginals, MemeKayakReview, MemeSeatedReview가 있다. 정리 시 실사용 모델 및 모듈 참조를 확인해야 한다.

## 검증본에만 있는 스크립트 경로

- AnimationReview.rbxl (82349b8491ef) — `StarterPlayer.StarterPlayerScripts.MemeKayakIntegrationClient`, `StarterPlayer.StarterPlayerScripts.PaddleAnimationIntegration`, `StarterPlayer.StarterPlayerScripts.TrailAuraReview`, `StarterPlayer.StarterPlayerScripts.TrailAuraIntegration`, `StarterPlayer.StarterPlayerScripts.PaddleLoopReview`, `ServerStorage.Maps.HauntedMansion.Gimmicks.ZombieAvatar01.Animate`, `ServerStorage.Maps.HauntedMansion.Gimmicks.ZombieAvatar02.Animate`, `ServerStorage.Maps.HauntedMansion.Gimmicks.ZombieAvatar03.Animate`, `ServerStorage.Maps.HauntedMansion.Gimmicks.ZombieAvatar04.Animate`, `ServerStorage.Maps.HauntedMansion.Gimmicks.ZombieAvatar05.Animate`, `ServerStorage.Maps.HauntedMansion.Gimmicks.ZombieAvatar06.Animate`, `ServerStorage.Maps.HauntedMansion.Gimmicks.ZombieAvatar07.Animate`, `ServerStorage.Maps.HauntedMansion.Gimmicks.ZombieAvatar08.Animate`, `ServerStorage.Maps.EgyptianOasis.Gimmicks.MummyAvatar01.Animate`, `ServerStorage.Maps.EgyptianOasis.Gimmicks.MummyAvatar02.Animate`, `ServerStorage.Maps.EgyptianOasis.Gimmicks.MummyAvatar03.Animate`, `ServerStorage.Maps.EgyptianOasis.Gimmicks.MummyAvatar04.Animate`, `ServerStorage.Maps.EgyptianOasis.Gimmicks.MummyAvatar05.Animate`, `ServerStorage.Maps.EgyptianOasis.Gimmicks.MummyAvatar06.Animate`, `ReplicatedStorage.PaddlePanic.PreviousPlayback`, `ServerStorage.PaddleAnimationIntegration`, `ServerStorage.MemeKayakIntegration`, `ServerStorage.MemeKayakData`, `ServerStorage.MemeKayakPersistence`, `ServerStorage.MemeKayakFall`, `ServerStorage.DailyShopVerification.PaddleAnimationData`, `ServerScriptService.MemeKayakPersistenceRunner`
