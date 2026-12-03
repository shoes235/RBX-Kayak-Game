local Config={
 Ink=Color3.fromHex("243047"),
 Rarities={
  Common={Card="FFF6E5",Badge="98A2B3"},
  Uncommon={Card="E5F6D9",Badge="48BD75"},
  Rare={Card="DCEEFF",Badge="438EF4"},
  Epic={Card="EEDFFF",Badge="A064E8",Shine=true},
  Legendary={Card="FFF0BD",Badge="F4AC22",Shine=true},
 },
 Profiles={
  Default={Direction=Vector3.new(.4,.2,1),FOV=30,Fill=.95,Rotation=12},
  Kayak={Direction=Vector3.new(1,.28,.1),FOV=26,Fill=.97,Roll=-5,Rotation=12,Swing=22},
  Paddle={Direction=Vector3.new(.15,.12,1),FOV=28,Fill=.96,Roll=-23,Rotation=12,Swing=24},
  Character={Direction=Vector3.new(0,.04,-1),FOV=28,Fill=.96,Character=true},
  PaddleAnimation={Direction=Vector3.new(.85,.06,-1),FOV=28,Fill=.96,Character=true},
  Aura={Direction=Vector3.new(.3,.6,-1),FOV=28,Fill=.96,Rotation=10,Ambient=Color3.fromRGB(210,225,235)},
  Trail={Direction=Vector3.new(1,.4,.15),FOV=28,Fill=.96,Rotation=10,Swing=20,Ambient=Color3.fromRGB(215,225,240)},
 },
 LightColor=Color3.fromRGB(255,247,226),
 Ambient=Color3.fromRGB(175,185,205),
 LightDirection=Vector3.new(-1,-1,-1),
}
function Config.profile(item)
 return Config.Profiles[item.PaddleAnimationId and "PaddleAnimation"
  or (item.VictoryId or item.Category=="Victory" or item.Category=="Emote") and "Character"
  or item.Category] or Config.Profiles.Default
end
return Config
