-- Place the distant sea below the playable seabed. It has no physics or raycast surface.
local sea={
	LostOcean="426E86", StormySea="455C76", PirateBay="59959D",
	TropicalIsland="6BAEB4", FrozenOcean="9EBECD", VolcanicIsland="597783",
}
local grades={
	WildRiver={"FFF9EE",.035}, RapidCanyon={"FFF3E6",.025}, TropicalIsland={"F3FFFA",.045},
	PirateBay={"FFF6EA",.035}, FrozenOcean={"F3FAFF",.02}, LostOcean={"EAF6FF",.025},
	StormySea={"EDF1FF",-.015}, FloodedCity={"F1F8FF",.01}, VolcanicIsland={"FFF1EC",.025},
	Sewer={"F4FFF2",.015}, HauntedMansion={"F9F2FF",.015}, EgyptianOasis={"FFF7E6",.04},
}
return function(map)
	local grade=assert(grades[map.Name])
	map.LightingSettings:SetAttribute("GradeTint",Color3.fromHex(grade[1]))
	map.LightingSettings:SetAttribute("GradeSaturation",grade[2])
	local color=sea[map.Name]
	if not color then return 0 end
	local folder=map:FindFirstChild("DistantSea")
	if not folder then folder=Instance.new("Folder");folder.Name="DistantSea";folder.Parent=map end
	local minX,minZ,maxX,maxZ,y=math.huge,math.huge,-math.huge,-math.huge,math.huge
	for _,point in map.RouteNodes:GetChildren() do
		local p=point.Position
		minX=math.min(minX,p.X);maxX=math.max(maxX,p.X)
		minZ=math.min(minZ,p.Z);maxZ=math.max(maxZ,p.Z)
		y=math.min(y,p.Y)
	end
	local tile=1536
	local count=0
	for x=math.floor(minX/tile)-1,math.floor(maxX/tile)+1 do
		for z=math.floor(minZ/tile)-1,math.floor(maxZ/tile)+1 do
			local name=x.."_"..z
			local p=folder:FindFirstChild(name) or Instance.new("Part")
			p.Name=name;p.Anchored=true;p.CastShadow=false
			p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
			p.Material=Enum.Material.SmoothPlastic;p.Color=Color3.fromHex(color)
			p.Size=Vector3.new(tile,.2,tile)
			p.Position=Vector3.new((x+.5)*tile,y-45,(z+.5)*tile)
			p:SetAttribute("KeepRaceBackdrop",true)
			p.Parent=folder;count+=1
		end
	end
	return count
end
