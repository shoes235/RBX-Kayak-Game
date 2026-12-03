-- Four small bankside scenes. Each piece reuses geometry/material from the map itself.
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local kits={
	WildRiver={"WoodlandOutcrop","MossyRockCrown","RootedTrunk","FernBank"},
	TropicalIsland={"ShoreBoulder","PalmStem","PalmFrond","Reef"},
	FrozenOcean={"SnowShelf","GlacierFacet","IceSpire","SnowCap"},
	FloodedCity={"Roof","Building","WindowRibbon","RoofTank"},
	PirateBay={"ShipDeck","Mast","Sail","PirateFlag"},
	StormySea={"SeaStack","WarningBeacon","BeaconLens","BasaltPinnacle"},
	VolcanicIsland={"LavaCrater","BasaltPinnacle","LavaGlow","SmokeVent"},
	Sewer={"RustPipe","FanGuardRim","LadderRung","UtilityLamp"},
	HauntedMansion={"Gravestone","GraveCrown","CandleHolder","CandleFlame"},
	EgyptianOasis={"Dune","TempleColumn","ColumnCapital","TurquoiseInlay"},
	LostOcean={"OffshoreIslandRock","CoralBranch","CoralTip","Reef"},
}
local groundNames={Bank=true,Shore=true,ShoreTerrace=true,ContinuousOuterGround=true,WaterSegment=true}
return function(map)
	local kit=kits[map.Name]
	if not kit then assert(map.Name=="RapidCanyon",map.Name) return {map=map.Name,parts=0} end
	local nodes=map.RouteNodes:GetChildren()
	table.sort(nodes,function(a,b)return a.Name<b.Name end)
	local source,terrain={},{}
	local previous=map:FindFirstChild("CourseVistas")
	for _,p in map:GetDescendants() do
		if p:IsA("BasePart") and (not previous or not p:IsDescendantOf(previous)) then
			if groundNames[p.Name] then table.insert(terrain,p) end
			if not source[p.Name] and table.find(kit,p.Name) then source[p.Name]=p end
		end
	end
	for _,n in kit do assert(source[n],map.Name.." missing "..n) end
	local folder=Instance.new("Folder")
	folder.Name="CourseVistas"
	local count=0
	for index,f in {.12,.26,.54,.86} do
		local i=math.round(#nodes*f)
		local pos=nodes[i].Position
		local d=nodes[i+1].Position-nodes[i-1].Position
		local side=index%2==0 and 1 or -1
		local cf=CFrame.lookAt(pos,pos+V(d.X,0,d.Z))*CF(side*(map:GetAttribute("ChannelWidth")/2+7),0,0)
		local y=pos.Y
		for _,p in terrain do
			local up=p.CFrame.UpVector
			if up.Y>.6 then
				local top=p.Position+up*p.Size.Y/2
				local v=cf.Position
				local height=top.Y-(up.X*(v.X-top.X)+up.Z*(v.Z-top.Z))/up.Y
				local q=p.CFrame:PointToObjectSpace(V(v.X,height,v.Z))
				if math.abs(q.X)<=p.Size.X/2 and math.abs(q.Z)<=p.Size.Z/2 then y=math.max(y,height) end
			end
		end
		cf=(cf+V(0,y-pos.Y,0))*A(0,side==-1 and math.pi or 0,0)
		local group=Instance.new("Model")
		group.Name=kit[1].." bank "..index
		group.Parent=folder
		local function piece(n,size,x,h,z,rx,ry,rz)
			local p=source[kit[n]]:Clone()
			p:ClearAllChildren()
			for _,tag in p:GetTags() do p:RemoveTag(tag) end
			for key in p:GetAttributes() do p:SetAttribute(key,nil) end
			p.Size=size
			p.CFrame=cf*CF(x,h,z)*A(rx or 0,ry or 0,rz or 0)
			p.Anchored=true
			p.CanCollide=false
			p.CanTouch=false
			p.CanQuery=false
			p:SetAttribute("KeepRaceBackdrop",true)
			p.Parent=group
			count+=1
		end
		local m=map.Name
		if m=="Sewer" then
			piece(1,V(19,4,4),0,5,0,0,math.pi/2)
			for _,z in {-8,8} do piece(2,V(1.2,5.3,5.3),0,5,z,0,math.pi/2) end
			for j=-2,2 do piece(3,V(.65,4,.5),-2.2,5,j*1.1) end
			piece(4,V(1.4,2,1.4),-2,9,5)
		elseif m=="EgyptianOasis" then
			piece(1,V(16,5,27),0,1,0)
			for _,z in {-7,7} do
				piece(2,V(3.5,12,3.5),0,7,z)
				piece(3,V(5,2.5,5),0,14,z)
				piece(4,V(4,1.2,4),0,12.7,z)
			end
		elseif m=="HauntedMansion" then
			for j=-1,1 do
				local h=5+j
				piece(1,V(2,h,3.6),j%2*3,h/2,j*5,0,j*.23)
				piece(2,V(2.3,1.7,4),j%2*3,h,j*5,0,j*.23)
			end
			piece(3,V(1,5,1),-3,2.5,6)
			piece(4,V(1,2,1),-3,5.6,6)
		elseif m=="PirateBay" then
			piece(1,V(8,1.8,21),0,1,0)
			piece(2,V(1.1,16,1.1),0,9,-4)
			piece(3,V(.6,6,8),0,12,0,.1)
			piece(4,V(.4,3,4),0,17,-2)
			for _,z in {-7,0,7} do piece(2,V(1,5,1),-3,2.5,z) end
		elseif m=="FloodedCity" then
			for j=-1,1 do local h=7+3*(j+1)
				piece(2,V(8,h,7),j%2*2,h/2,j*8)
				piece(1,V(9,1,8),j%2*2,h,j*8)
				piece(3,V(.6,2,5),j%2*2-4,h*.66,j*8)
			end
			piece(4,V(4,4,4),2,15.5,8)
		elseif m=="TropicalIsland" then
			piece(1,V(14,5,20),0,1,0)
			piece(2,V(2,14,2),0,8,0,0,0,.12)
			for j=1,5 do local a=j*math.pi*.4
				piece(3,V(3,1.5,9),-1+3*math.sin(a),14,3*math.cos(a),.15,a)
			end
			piece(4,V(6,3,8),-2,1,8)
		elseif m=="LostOcean" then
			piece(1,V(14,4,23),0,1,0)
			for j=-1,1 do
				piece(2,V(1.5,7,1.5),j,5,j*4,0,0,j*.32)
				piece(3,V(2.6,3,2.6),j*2,9,j*4)
			end
			piece(4,V(6,3,8),-3,1,8)
		elseif m=="WildRiver" then
			for j=-1,1 do
				piece(1,V(8,5,9),j%2*2,2,j*6,0,j*.42)
				piece(2,V(7,2,8),j%2*2,4.3,j*6)
				piece(4,V(4,3,4),-3,2,j*6+2)
			end
			piece(3,V(2,15,2),0,3,0,1.25,.3)
		else
			piece(1,V(15,5,23),0,1,0)
			for j=-1,1 do local h=9+(j+1)*2
				piece(2,V(4,h,4),j%2*3,h/2+2,j*6,0,j*.4,j*.08)
				piece(m=="FrozenOcean" and 4 or 3,V(4.3,2,4.3),j%2*3,h+2,j*6)
			end
			piece(m=="FrozenOcean" and 3 or 4,V(5,6,5),-3,3,7)
		end
	end
	if previous then previous:Destroy() end
	folder.Parent=map
	return {map=map.Name,parts=count}
end
