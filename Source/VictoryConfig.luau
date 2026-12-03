return table.freeze({
 Enabled=true, -- Approved top-three podium; draft shop emotes remain disabled.
 FallbackEmote={Id="victory_cheer",DisplayName="승리 환호",Mode="Any",Duration=6,RigType="R15",AnimationAsset="VictoryCheer",IsEnabled=true,AssetStatus="Approved"},
 MaxRank=3,InviteSeconds=1.5,StartDelay=.35,MaxDuration=7,RequestInterval=.35,
 ShoulderExtraWidth=.15,PreviewFieldOfView=38,CollisionGroup="VictoryPresentation",
 LaunchVelocity=Vector3.new(0,95,65),LaunchSpin=Vector3.new(-16,3,2),
 CameraOffset=Vector3.new(0,13,-42),CameraTarget=Vector3.new(0,4,0),
})
