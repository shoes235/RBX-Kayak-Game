-- Install on an isolated map template in Edit mode. Route nodes supply the horizontal frame.
local themes = {
	WildRiver={"mill",85,121,76}, TropicalIsland={"pavilion",220,161,78},
	RapidCanyon={"trestle",165,92,57}, FrozenOcean={"fossil",128,204,226},
	FloodedCity={"crane",223,163,53}, PirateBay={"ship",132,76,49},
	StormySea={"radar",140,161,161}, VolcanicIsland={"basalt",86,66,73},
	Sewer={"pump",91,145,116}, HauntedMansion={"chapel",112,87,143},
	EgyptianOasis={"altar",223,183,112}, LostOcean={"astrolabe",79,171,171},
}
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local tau=math.pi*2
local function build(map)
	local t=assert(themes[map.Name],map.Name)
	local nodes=map.RouteNodes:GetChildren()
	table.sort(nodes,function(a,b) return (a:GetAttribute("Order") or tonumber(a.Name:match("%d+"))) < (b:GetAttribute("Order") or tonumber(b.Name:match("%d+"))) end)
	local out=Instance.new("Folder")
	out.Name="CourseLandmarks"
	local tint=Color3.fromRGB(t[2],t[3],t[4])
	local dark=tint:Lerp(Color3.fromRGB(23,32,44),0.65)
	local light=tint:Lerp(Color3.fromRGB(255,241,208),0.52)
	local gold=Color3.fromRGB(255,196,72)
	local wood,rock,metal=Enum.Material.WoodPlanks,Enum.Material.Rock,Enum.Material.Metal
	local width=map:GetAttribute("ChannelWidth") or 140
	local function frame(f,offset)
		local i=math.clamp(math.round(#nodes*f),1,#nodes)
		local p=nodes[i].Position
		local delta=nodes[math.min(#nodes,i+1)].Position-nodes[math.max(1,i-1)].Position
		local y=p.Y
		local levels=map:FindFirstChild("WaterLevels")
		if levels then for _,l in levels:GetChildren() do
			if l:IsA("BasePart") then
				local q=l.CFrame:PointToObjectSpace(p)
				if math.abs(q.X)<=l.Size.X/2 and math.abs(q.Z)<=l.Size.Z/2 then y=l:GetAttribute("SurfaceHeight") or y break end
			end
		end end
		local pos=V(p.X,y,p.Z)
		return CFrame.lookAt(pos,pos+V(delta.X,0,delta.Z))*CF(offset,0,0)
	end
	local base,parent
	local count=0
	local function group(name,cf)
		base=cf
		parent=Instance.new("Model")
		parent.Name=name
		parent.Parent=out
	end
	local function part(name,size,cf,color,mat,shape)
		local p=Instance.new(shape=="wedge" and "WedgePart" or "Part")
		if shape=="round" then p.Shape=Enum.PartType.Cylinder elseif shape=="ball" then p.Shape=Enum.PartType.Ball end
		p.Name=name
		p.Size=size
		p.CFrame=base*cf
		p.Color=color or tint
		p.Material=mat or metal
		p.Anchored=true
		p.CanCollide=false
		p.CanTouch=false
		p.CanQuery=false
		p:SetAttribute("KeepRaceBackdrop",true)
		p.Parent=parent
		count+=1
	end
	local function beam(name,a,b,w,c,m)
		part(name,V(w,w,(b-a).Magnitude),CFrame.lookAt((a+b)/2,b),c,m)
	end
	local function ring(name,x,y,z,r,n,c,m)
		for i=1,n do
			local a,b=tau*i/n,tau*(i+1)/n
			beam(name,V(x,y+r*math.cos(a),z+r*math.sin(a)),V(x,y+r*math.cos(b),z+r*math.sin(b)),1.3,c,m)
		end
	end
	local function post(name,x,z,h,w,c,m)
		part(name,V(w,h,w),CF(x,h/2,z),c,m)
	end
	local function roof(x,y,z,s)
		for _,side in {-1,1} do
			part("Roof slope",V(s*.62,1.2,s*1.35),CF(x+side*s*.25,y,z)*A(0,0,-side*.47),dark,wood)
		end
	end
	local k=t[1]
	local landmarkFrame=frame(.38,width/2+30)
	if k=="mill" then
		local floor=landmarkFrame.Position.Y
		for _,ground in map:GetDescendants() do
			if ground:IsA("BasePart") and ground.Name=="ContinuousOuterGround" then
				local up=ground.CFrame.UpVector
				if up.Y>.65 then
					local top=ground.Position+up*(ground.Size.Y/2)
					local p=landmarkFrame.Position
					local y=top.Y-(up.X*(p.X-top.X)+up.Z*(p.Z-top.Z))/up.Y
					local q=ground.CFrame:PointToObjectSpace(V(p.X,y,p.Z))
					if math.abs(q.X)<=ground.Size.X/2+3 and math.abs(q.Z)<=ground.Size.Z/2+3 then floor=math.max(floor,y) end
				end
			end
		end
		landmarkFrame+=V(0,floor-landmarkFrame.Position.Y+1,0)
	end
	-- Surveyed open shoulders inside the tunnel and manor walls.
	if k=="pump" then landmarkFrame=frame(.41,width*.34)
	elseif k=="chapel" then landmarkFrame=frame(.38,width*.34) end
	group(k,landmarkFrame)
	if k=="pump" or k=="chapel" then
		part("Raised plinth",V(22,3,29),CF(0,.7,0),dark,k=="pump" and metal or rock)
	else
		part("Shore foundation",V(47,10,57),CF(2,-3,0)*A(0,.11,0),dark,rock,"ball")
	end
	if k=="mill" or k=="pavilion" then
		for _,x in {-8,8} do for _,z in {-10,10} do post("Timber pile",x,z,18,1.8,dark,wood) end end
		part("Raised deck",V(20,2,25),CF(0,5,0),light,wood)
		roof(0,20,0,23)
		if k=="mill" then
			part("Millhouse",V(14,13,17),CF(0,11,0),light,wood)
			ring("Waterwheel rim",-11,8,0,8,16,dark,wood)
			for i=1,10 do local a=tau*i/10
				beam("Wheel spoke",V(-11,8,0),V(-11,8+8*math.cos(a),8*math.sin(a)),.8,light,wood)
				part("Wheel bucket",V(4,1.5,3),CF(-11,8+8*math.cos(a),8*math.sin(a))*A(a,0,0),tint,wood)
			end
		else
			for i=-2,2 do part("Surfboard",V(1,10,2.7),CF(-9,9,i*3)*A(.14*i,0,.18),i%2==0 and gold or light,wood,"ball") end
		end
	elseif k=="trestle" or k=="crane" then
		for i=-2,2 do local z=i*8
			for _,x in {-5,5} do post("Trestle bent",x,z,19,1.6,dark,k=="crane" and metal or wood)
				if i<2 then beam("Truss diagonal",V(x,3,z),V(x,18,z+8),1.3,light,metal) end
			end
		end
		part("Upper deck",V(14,2,39),CF(0,19,0),tint,wood)
		if k=="crane" then
			beam("Crane jib",V(0,21,-14),V(-13,38,13),2.4,gold,metal)
			beam("Hoist line",V(-13,38,13),V(-13,17,13),.45,dark,metal)
			part("Suspended cargo",V(6,5,7),CF(-13,15,13),light,metal)
		else for _,x in {-3,3} do part("Rail",V(.55,.65,42),CF(x,20.4,0),dark,metal) end end
	elseif k=="fossil" or k=="ship" then
		for i=-3,3 do local z=i*4 local h=11-math.abs(i)*1.2
			for _,s in {-1,1} do
				beam("Curved rib",V(0,2,z),V(s*6,5,z),1.8,light,k=="ship" and wood or rock)
				beam("Rising rib",V(s*6,5,z),V(s*9,h,z),1.55,light,k=="ship" and wood or rock)
				if k=="fossil" then beam("Rib tip",V(s*9,h,z),V(s*6,h+4,z),1.15,light,rock) end
			end
		end
		beam("Keel",V(0,2,-18),V(0,2,18),2.4,dark,wood)
		if k=="ship" then for _,z in {-7,9} do
			post("Mast",0,z,24,1.2,dark,wood)
			part("Furled sail",V(13,8,.65),CF(0,18,z)*A(.12,.25,0),light,Enum.Material.Fabric,"wedge")
		end end
	elseif k=="radar" or k=="pump" or k=="astrolabe" then
		local y=k=="pump" and 11 or 22
		post("Bearing pedestal",0,0,y,4,dark,metal)
		ring("Outer assembly",-2,y,0,9,20,light,metal)
		ring("Inner assembly",-2,y,0,6,16,tint,metal)
		for i=1,8 do local a=tau*i/8
			beam("Radial spar",V(-5,y,0),V(-2,y+9*math.cos(a),9*math.sin(a)),.85,gold,metal)
		end
		if k=="pump" then part("Pump casing",V(18,16,16),CF(8,y,0),dark,metal,"round")
		elseif k=="astrolabe" then part("Globe",V(7,7,7),CF(-2,y,0),gold,metal,"ball")
		else beam("Receiver",V(-2,y,0),V(-10,y+2,0),1.15,dark,metal) end
	elseif k=="basalt" then
		for i=-4,4 do for j=0,1 do local h=9+17*math.abs(math.cos(i*.52+j))
			post("Basalt column",j*6,i*4,h,4.5,dark,Enum.Material.Basalt)
			part("Hot fissure",V(.4,h*.58,.75),CF(j*6-2.3,h*.41,i*4),gold,Enum.Material.Neon)
		end end
	elseif k=="chapel" or k=="altar" then
		for _,z in {-12,12} do for _,x in {-5,5} do
			post("Carved pillar",x,z,18,3.4,light,rock)
			part("Capital",V(5,2,5),CF(x,18,z),tint,rock)
			if k=="chapel" then part("Needle spire",V(5,10,5),CF(x,24,z),dark,rock,"wedge") end
		end end
		part("Lintel",V(12,3,29),CF(0,20,0),dark,rock)
		ring("Carved medallion",-6,23,0,6,16,k=="altar" and gold or light,metal)
	end
	if k=="pump" or k=="chapel" then
		parent.WorldPivot=base
		parent:ScaleTo(k=="pump" and .52 or .65)
	end
	local primary=base.Position
	group("Distant silhouette",frame(.70,-width/2-61))
	for i=-3,3 do
		local h=15+17*math.abs(math.sin(i*1.73+2))
		local z=i*11
		if k=="crane" or k=="chapel" or k=="pump" then
			post("Distant tower",i%2*7,z,h,8,dark,k=="pump" and metal or rock)
			for j=1,3 do part("Lit opening",V(.55,1.8,3),CF(i%2*7+4,h*j/4,z),light,metal) end
		else
			part("Shore bluff",V(23,h,20),CF(i%2*6,h*.23,z)*A(.13,i*.48,.18),i%2==0 and tint or dark,rock,k=="fossil" and "wedge" or "ball")
			if k=="mill" then for j=1,3 do part("Evergreen crown",V(8-j,8,9-j),CF(0,h*.65+j*2,z)*A(0,1.2,0),dark,Enum.Material.Grass,"wedge") end end
		end
	end
	local distant=base.Position
	-- Layer the bank lips where the solid screen opens, with the long edge along the current.
	for _,site in {{.38,1},{.70,-1}} do
		local f,s=site[1],site[2]
		group("Scenic shoreline",frame(f,s*(width/2+16)))
		for i=-3,3 do
			local z=i*9
			local rise=2.5+math.abs(math.sin(i*1.9))*3
			part("Eroded ledge",V(13,rise,14),CF(s*(i%2*2),rise*.15,z)*A(.08,i*.13,s*.19),i%2==0 and dark or tint,rock,"wedge")
			part("Waterline stone",V(5,2.2,7),CF(-s*(6+i%3),.1,z+2)*A(.2,i*.5,.18),light,rock,"ball")
		end
	end
	if k=="trestle" then
		-- Canyon screens typically sit 24 studs beyond the navigable half width.
		-- Trace each bank so even long or skewed wall panels get a contiguous rock face.
		for j,f in {.015,.075,.14,.21,.28,.34,.45,.52,.59,.65,.76,.82,.89,.96,.995} do
			for _,s in {-1,1} do
				local track=frame(f,0)
				local bank=width/2+24
				local closest=65
				for _,wall in map.TrackSideScreens:GetChildren() do
					if wall:IsA("BasePart") then
						local q=wall.CFrame:PointToObjectSpace(track.Position)
						local hit=wall.CFrame:PointToWorldSpace(V(0,0,math.clamp(q.Z,-wall.Size.Z/2,wall.Size.Z/2)))
						local relative=track:PointToObjectSpace(hit)
						local err=math.abs(relative.Z)+math.abs(s*relative.X-bank)*.35
						if s*relative.X>width*.45 and err<closest then
							closest=err
							bank=math.clamp(s*relative.X,width/2+13,width/2+42)
						end
					end
				end
				group("Sandstone riverbank",track*CF(s*(bank-8),0,0))
				local h=26+((j*7+s*3)%5)*3
				part("Sloping talus",V(19,14,48),CF(0,3,0)*A(.09,s*.1,-s*.19),tint,Enum.Material.Sandstone,"ball")
				part("Layered mesa",V(18,h,34),CF(s*4,h*.37,2)*A(.09,s*.12,.07),dark,Enum.Material.Sandstone)
				part("Sandstone cap",V(22,6,39),CF(s*3,h*.87,1)*A(.09,s*.12,.07),tint,Enum.Material.Sandstone)
				part("Exposed bedding",V(19,3,36),CF(s*3,h*.52,2)*A(.09,s*.12,.07),light,Enum.Material.Sandstone)
				if j%4==1 and s==1 then
					part("Landing deck",V(9,1.5,14),CF(-8,3,0),light,wood)
					for _,z in {-5,5} do post("Mooring pile",-11,z,7,1.4,dark,wood) end
				end
			end
		end
	end
	if k=="altar" then
		group("Processional water gate",frame(.38,0))
		for _,s in {-1,1} do
			local x=s*(width/2+7)
			post("Papyrus shaft",x,0,37,5,light,rock)
			part("Papyrus capital",V(9,4,9),CF(x,36,0),gold,rock)
		end
		part("High carved architrave",V(width+23,5,8),CF(0,40,0),light,rock)
		part("Painted cornice",V(width+25,1.5,9),CF(0,43,0),tint,rock)
		part("Winged sun",V(8,8,1.5),CF(0,40,4.6),gold,metal,"ball")
	end
	for _,f in {0,1} do
		for _,s in {-1,1} do
			group(f==0 and "Start gate flank" or "Finish gate flank",frame(f,s*(width/2+4)))
			local h=f==0 and 15 or 21
			local c=f==0 and tint or gold
			local tip=V(0,h,0)
			if k=="mill" or k=="trestle" then
				post("Log pier",0,0,h,2.6,dark,wood)
				beam("Slant brace",V(0,3,4),tip,1.4,light,wood)
				if k=="mill" then ring("Sawmill crest",0,h,0,3.5,8,c,wood)
				else for _,z in {-4,4} do beam("Bridge truss",tip,V(0,h-5,z),1.3,c,metal) end end
			elseif k=="pavilion" or k=="ship" then
				post("Signal mast",0,0,h,1.7,dark,wood)
				for _,z in {-1,1} do
					part(k=="ship" and "Swallowtail sail" or "Palm frond",V(.8,4,6),CF(0,h-1,z*2.5)*A(z*.32,0,0),c,k=="ship" and Enum.Material.Fabric or Enum.Material.Grass,"wedge")
				end
			elseif k=="fossil" or k=="basalt" then
				for j=-1,1 do
					part("Stratified spire",V(3.4,h*.8-math.abs(j)*3.2,4),CF(j*2.4,h*.37,j*.75)*A(.1,j*.6,j*.12),j==0 and c or dark,k=="fossil" and Enum.Material.Ice or Enum.Material.Basalt,"wedge")
				end
			elseif k=="crane" or k=="radar" or k=="pump" then
				for _,z in {-2.5,2.5} do beam("Lattice leg",V(0,0,z),tip,1.4,dark,metal) end
				for j=1,3 do beam("Tie strut",V(0,h*j/5,-2),V(0,h*(j+1)/5,2),.8,light,metal) end
				if k=="crane" then part("Traffic beacon",V(4,3,4),CF(0,h,0),c,Enum.Material.Neon)
				elseif k=="pump" then ring("Pressure valve",0,h,0,3,8,c,metal)
				else part("Antenna dish",V(1.5,6,6),CF(0,h,0)*A(0,0,.35),c,metal,"ball") end
			elseif k=="chapel" then
				post("Gothic pier",0,0,h-6,3,dark,rock)
				part("Finial",V(5,11,5),CF(0,h-2,0),c,rock,"wedge")
			elseif k=="altar" then
				post("Obelisk shaft",0,0,h-3,3,light,rock)
				part("Gilded cap",V(3.5,5,3.5),CF(0,h-1,0),gold,metal,"wedge")
			else
				post("Observatory plinth",0,0,h-4,3,dark,rock)
				ring("Meridian hoop",0,h-3,0,4,12,c,metal)
			end
			if f==1 then
				for j=0,3 do for row=0,1 do
					part("Finish chequer",V(.9,1.6,1.6),CF(-s*1.65,h-7+row*1.6,(j-1.5)*1.6),(row+j)%2==0 and light or dark,metal)
				end end
			end
		end
	end
	-- Keep original side-wall geometry and collision. Reveal only sections facing the new landmarks.
	local screens=map:FindFirstChild("TrackSideScreens")
	if screens then for _,p in screens:GetChildren() do if p:IsA("BasePart") and p.Name=="SideWall" then
		local q1=p.CFrame:PointToObjectSpace(primary)
		local q2=p.CFrame:PointToObjectSpace(distant)
		local function near(q) return math.abs(q.X)<95 and math.abs(q.Z)<math.min(75,p.Size.Z/2+25) end
		if near(q1) or near(q2) then
			local rim=p:Clone()
			rim:ClearAllChildren()
			rim.Name="Scenic embankment"
			rim.Size=V(p.Size.X,math.min(8,p.Size.Y),p.Size.Z)
			rim.CFrame=p.CFrame*CF(0,-(p.Size.Y-rim.Size.Y)/2,0)
			rim.Transparency=0
			rim.CanCollide=false
			rim.CanQuery=false
			rim.CanTouch=false
			rim:SetAttribute("KeepRaceBackdrop",true)
			rim.Parent=out
			-- Taper the cut face into the opening wherever an adjoining wall stays tall.
			for _,sign in {-1,1} do
				local edge=p.CFrame:PointToWorldSpace(V(0,0,sign*p.Size.Z/2))
				for _,other in screens:GetChildren() do
					if other~=p and other:IsA("BasePart") and other.Name=="SideWall" then
						local rel=other.CFrame:PointToObjectSpace(edge)
						if math.abs(rel.X)<9 and math.abs(math.abs(rel.Z)-other.Size.Z/2)<11 then
							local a1=other.CFrame:PointToObjectSpace(primary)
							local a2=other.CFrame:PointToObjectSpace(distant)
							local function reveal(q) return math.abs(q.X)<95 and math.abs(q.Z)<math.min(75,other.Size.Z/2+25) end
							if not reveal(a1) and not reveal(a2) then
								local span=math.min(42,p.Size.Z*.62)
								group("Tapered ridge",p.CFrame*CF(0,0,sign*(p.Size.Z-span)/2)*A(0,sign==1 and 0 or math.pi,0))
								part("Descending ridge",V(p.Size.X+6,p.Size.Y,span),CF(),p.Color,k=="mill" and Enum.Material.Grass or rock,"wedge")
								for j=1,3 do
									local u=j/4
									part("Weathered ridge crest",V(p.Size.X+8,6,span*.35),CF(0,p.Size.Y*(u-.5),span*(u-.5)),p.Color,k=="mill" and Enum.Material.Grass or rock,"ball")
								end
							end
							break
						end
					end
				end
			end
			p.Transparency=1
		end
	end end end
	local old=map:FindFirstChild(out.Name)
	if old then old:Destroy() end
	out.Parent=map
	return {map=map.Name,landmark=k,parts=count}
end
return build
