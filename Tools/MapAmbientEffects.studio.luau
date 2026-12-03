-- A single local emitter at a point of interest, alongside existing volcanic smoke.
local specs={
	WildRiver={"Wheel bucket","Water mist","D2F5F0",5,1.4,2.5,Vector3.new(0,1,0)},
	RapidCanyon={"Waterfall","Fall spray","DBF6F5",6,1.3,3,Vector3.new(1,1,0)},
	Sewer={"Pump casing","Valve steam","C6DFD5",3,1.9,2.3,Vector3.new(0,2,0)},
	EgyptianOasis={"Carved pillar","Windblown sand","F0D29E",2,1.7,1.3,Vector3.new(3,0,1)},
	HauntedMansion={"Needle spire","Spirit wisps","B9EAD3",1,2.2,1.1,Vector3.new(0,.8,0)},
	FrozenOcean={"Rib tip","Spindrift","E3F7FF",3,1.5,1.5,Vector3.new(2,-.5,0)},
}
return function(map)
	local s=specs[map.Name]
	if not s then return 0 end
	local container=map.Name=="RapidCanyon" and map.Scenery or map.CourseLandmarks
	local host=assert(container:FindFirstChild(s[1],true),map.Name.." missing "..s[1])
	local attachment=host:FindFirstChild("CourseAtmospherics") or Instance.new("Attachment")
	attachment.Name="CourseAtmospherics"
	attachment.Position=Vector3.new(0,host.Size.Y*(map.Name=="RapidCanyon" and -.45 or .3),0)
	attachment.Parent=host
	local emitter=attachment:FindFirstChildWhichIsA("ParticleEmitter") or Instance.new("ParticleEmitter")
	emitter.Name=s[2];emitter.Texture="rbxasset://textures/particles/smoke_main.dds"
	emitter.Color=ColorSequence.new(Color3.fromHex(s[3]))
	emitter.Rate=s[4];emitter.Lifetime=NumberRange.new(s[5]*.7,s[5]);emitter.Speed=NumberRange.new(.9,2.4)
	emitter.Size=NumberSequence.new(.35,s[6]);emitter.Acceleration=s[7];emitter.Drag=1
	emitter.SpreadAngle=Vector2.new(32,32);emitter.Rotation=NumberRange.new(0,360)
	emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.28,.64),NumberSequenceKeypoint.new(1,1)})
	emitter.LightInfluence=.55;emitter.Parent=attachment
	return 1
end
