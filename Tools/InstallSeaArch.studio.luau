-- Pass the text of Assets/MapGeometry/SeaArch.obj to this Edit mode installer.
-- Native wedges keep the authored faces available offline when reopening the place.
return function(map, obj)
	assert(map.Name=="LostOcean","SeaArch is authored for the LostOcean outer reef")
	local vertices,faces={},{}
	for line in obj:gmatch("[^\r\n]+") do
		if line:sub(1,2)=="v " then
			local x,y,z=line:match("^v ([%d%.%-]+) ([%d%.%-]+) ([%d%.%-]+)")
			table.insert(vertices,Vector3.new(tonumber(x),tonumber(y),tonumber(z)))
		elseif line:sub(1,2)=="f " then
			local f={}
			for i in line:gmatch(" (%d+)//%d+") do table.insert(f,tonumber(i)) end
			assert(#f==3,"Expected triangulated OBJ")
			table.insert(faces,f)
		end
	end
	assert(#vertices==45 and #faces==86,"Unexpected SeaArch topology")
	local nodes=map.RouteNodes:GetChildren()
	table.sort(nodes,function(a,b)return a.Name<b.Name end)
	local i=math.round(#nodes*.58)
	local d=nodes[i+1].Position-nodes[i-1].Position
	local pos=nodes[i].Position
	local bank=CFrame.lookAt(pos,pos+Vector3.new(d.X,0,d.Z))*CFrame.new(map:GetAttribute("ChannelWidth")/2+8,0,0)
	local y=pos.Y
	for _,p in map:GetDescendants() do
		if p:IsA("BasePart") and (p.Name=="WaterSegment" or p.Name=="IslandGrassCap" or p.Name=="OffshoreIslandRock") then
			local up=p.CFrame.UpVector
			if up.Y>.7 then
				local top=p.Position+up*p.Size.Y/2
				local v=bank.Position
				local height=top.Y-(up.X*(v.X-top.X)+up.Z*(v.Z-top.Z))/up.Y
				local q=p.CFrame:PointToObjectSpace(Vector3.new(v.X,height,v.Z))
				if math.abs(q.X)<=p.Size.X/2 and math.abs(q.Z)<=p.Size.Z/2 then y=math.max(y,height) end
			end
		end
	end
	bank=(bank+Vector3.new(0,y-pos.Y,0))*CFrame.Angles(0,math.pi/2,0)
	local model=Instance.new("Model")
	model.Name="SeaArch"
	local palette={Color3.fromRGB(73,104,111),Color3.fromRGB(83,118,120),Color3.fromRGB(91,130,130)}
	local function wedge(cf,h,w,c)
		if h<.05 or w<.05 then return end
		local p=Instance.new("WedgePart")
		p.Name="Reef facet"
		p.Size=Vector3.new(.06,h,w)
		p.CFrame=bank*cf
		p.Color=c
		p.Material=Enum.Material.Slate
		p.Anchored=true
		p.CanTouch=false
		p.CanQuery=false
		p.CanCollide=false
		p:SetAttribute("KeepRaceBackdrop",true)
		p.Parent=model
	end
	for index,f in faces do
		local a,b,c=vertices[f[1]],vertices[f[2]],vertices[f[3]]
		local ab,ac,bc=b-a,c-a,c-b
		if ab:Dot(ab)>ac:Dot(ac) and ab:Dot(ab)>bc:Dot(bc) then a,c=c,a
		elseif ac:Dot(ac)>bc:Dot(bc) then a,b=b,a end
		ab,ac,bc=b-a,c-a,c-b
		local right=ac:Cross(ab).Unit
		local up=bc:Cross(right).Unit
		local back=bc.Unit
		local h=math.abs(ab:Dot(up))
		local color=palette[(math.floor((index-1)/10)%3)+1]
		wedge(CFrame.fromMatrix((a+b)/2,right,up,back),h,math.abs(ab:Dot(back)),color)
		wedge(CFrame.fromMatrix((a+c)/2,-right,up,-back),h,math.abs(ac:Dot(back)),color)
	end
	-- Bake while detached, so the map receives only a single static CSG instance.
	local facets=model:GetChildren()
	local main=table.remove(facets)
	local solids=game:GetService("GeometryService"):UnionAsync(main,facets,{
		SplitApart=false,
		CollisionFidelity=Enum.CollisionFidelity.Box,
	})
	assert(#solids==1,"SeaArch union must produce one solid")
	local solid=solids[1]
	solid.Name="SeaArchReef"
	solid.UsePartColor=false
	solid.Material=Enum.Material.Slate
	solid.Anchored=true
	solid.CanCollide=false
	solid.CanQuery=false
	solid.CanTouch=false
	solid:SetAttribute("KeepRaceBackdrop",true)
	model:ClearAllChildren()
	solid.Parent=model
	local old=map:FindFirstChild(model.Name)
	if old then old:Destroy() end
	model.Parent=map
	return {triangles=#faces,parts=#model:GetChildren()}
end
