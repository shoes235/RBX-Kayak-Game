-- Edit-mode persistent settings and GUI objects. Does not create runtime UI.
local C=Color3.fromRGB
local shared=game.ReplicatedStorage.PaddlePanic
local function settings(parent,name,values)
 local f=parent:FindFirstChild(name) or Instance.new('Folder');f.Name=name
 for k,v in values do f:SetAttribute(k,v) end
 f.Parent=parent;return f
end
local themes={
 TropicalIsland={13.5,C(20,166,172),C(207,238,255),C(119,157,175),.16},
 RapidCanyon={14,C(47,153,180),C(213,230,216),C(145,145,129),.18},
 FrozenOcean={10,C(88,163,200),C(220,240,255),C(130,166,200),.19},
 FloodedCity={16,C(45,131,150),C(223,226,232),C(132,143,155),.2},
 PirateBay={16.3,C(24,149,158),C(255,224,186),C(152,135,128),.17},
 StormySea={18.5,C(42,87,123),C(150,177,209),C(70,94,135),.25},
 VolcanicIsland={17.3,C(61,111,123),C(244,196,157),C(146,101,100),.21},
}
for name,t in themes do
 local map=game.ServerStorage.Maps[name]
 settings(map,'LightingSettings',{ClockTime=t[1],Brightness=name=='StormySea' and 1.7 or 2.5,Ambient=t[4],OutdoorAmbient=t[3]:Lerp(C(110,130,150),.6),EnvironmentDiffuseScale=.7,EnvironmentSpecularScale=.5,ExposureCompensation=0})
 settings(map,'WaterSettings',{WaterColor=t[2],WaterTransparency=.28,WaterReflectance=.18,WaterWaveSize=name=='StormySea' and .4 or .12,WaterWaveSpeed=name=='StormySea' and 17 or 8})
 settings(map,'AtmosphereSettings',{Density=t[5],Offset=.15,Color=t[3],Decay=t[4],Haze=name=='StormySea' and 1.5 or .8,Glare=.05})
 settings(map,'SkySettings',{StarCount=name=='StormySea' and 0 or 1500,SunAngularSize=12,MoonAngularSize=10,CelestialBodiesShown=name~='StormySea'})
 settings(map,'ColorSettings',{TintColor=name=='FrozenOcean' and C(230,245,255) or C(255,250,242),Saturation=.12,Contrast=.04,Brightness=0})
end
local l=game.Lighting
l.ClockTime=13.5;l.Brightness=2.5;l.Ambient=C(118,139,151);l.OutdoorAmbient=C(145,165,176)
l.EnvironmentDiffuseScale=.7;l.EnvironmentSpecularScale=.5
l.Atmosphere.Density=.16;l.Atmosphere.Haze=.8;l.Atmosphere.Offset=.15;l.Atmosphere.Color=C(207,238,255);l.Atmosphere.Decay=C(119,157,175)
l.Bloom.Intensity=.12;l.Bloom.Size=24;l.Bloom.Threshold=1.2
l.DepthOfField.Enabled=false
local cc=l:FindFirstChild('RaceColor') or Instance.new('ColorCorrectionEffect');cc.Name='RaceColor';cc.Saturation=.1;cc.Contrast=.04;cc.Parent=l
workspace.Terrain.WaterColor=C(20,166,172);workspace.Terrain.WaterTransparency=.28;workspace.Terrain.WaterReflectance=.18;workspace.Terrain.WaterWaveSize=.12;workspace.Terrain.WaterWaveSpeed=8
local base=workspace:FindFirstChild('Baseplate');if base then base.Color=C(41,148,168);base.Material=Enum.Material.SmoothPlastic end
local effects=shared.VisualAssets.Effects
for _,e in effects:GetChildren() do if e:IsA('ParticleEmitter') then e.Rate=0;e.LockedToPart=false;e.Enabled=false end end
local splash=effects.Splash
splash.Texture='rbxasset://textures/particles/sparkles_main.dds';splash.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.24),NumberSequenceKeypoint.new(.35,.65),NumberSequenceKeypoint.new(1,0)});splash.Speed=NumberRange.new(5,12);splash.Drag=2
effects.Wake.Texture='rbxasset://textures/particles/smoke_main.dds';effects.Wake.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,1)})

-- Preserve the new HUD/minimap layout and state logic; unify existing panel trims.
local navy=C(19,43,57);local teal=C(24,201,173);local cream=C(255,244,208)
for _,screen in game.StarterGui:GetChildren() do
 for _,obj in screen:GetDescendants() do
  if obj:IsA('UICorner') then obj.CornerRadius=UDim.new(0,10)
  elseif obj:IsA('UIStroke') and obj.ApplyStrokeMode==Enum.ApplyStrokeMode.Border then obj.Color=teal;obj.Transparency=.55;obj.Thickness=1.2
  elseif obj:IsA('TextLabel') or obj:IsA('TextButton') then obj.Font=Enum.Font.GothamBold end
 end
end
local hud=game.StarterGui.PaddleHUD
local coins=game.StarterGui.SessionHUD.Coins
coins.Size=UDim2.new(.22,0,0,44)
local coinSize=coins:FindFirstChild('ResponsiveBounds') or Instance.new('UISizeConstraint')
coinSize.Name='ResponsiveBounds';coinSize.MinSize=Vector2.new(70,44);coinSize.MaxSize=Vector2.new(170,44);coinSize.Parent=coins
for _,name in {'RoundInfo','Spectator'} do hud[name].BackgroundColor3=navy end
local overlay=Instance.new('ScreenGui');overlay.Name='RacePresentation';overlay.ResetOnSpawn=false;overlay.DisplayOrder=6;overlay.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets;overlay.Parent=game.StarterGui
local function label(name,y,height,width,color)
 local g=Instance.new('TextLabel');g.Name=name;g.AnchorPoint=Vector2.new(.5,0);g.Position=UDim2.new(.5,0,0,y);g.Size=UDim2.new(width,0,0,height);g.BackgroundTransparency=1;g.TextColor3=color;g.Font=Enum.Font.GothamBold;g.TextScaled=true;g.TextWrapped=true;g.TextStrokeTransparency=.55;g.Visible=false;g.Parent=overlay
 local clamp=Instance.new('UITextSizeConstraint');clamp.MinTextSize=12;clamp.MaxTextSize=24;clamp.Parent=g
 return g
end
label('Crew',82,22,.45,teal)
label('Notice',109,30,.48,cream)
local countdown=label('Countdown',0,95,.25,cream);countdown.Position=UDim2.fromScale(.5,.36);countdown.UITextSizeConstraint.MaxTextSize=72
return 'Environment presets and editable presentation overlay authored'
