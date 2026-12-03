-- Render a detached or authored display model to RGB pixels using its actual mesh and texture.
-- Run in a Studio plugin context with access to the model's mesh and image assets.
local function render(model, resolution, direction)
	local assets = game:GetService("AssetService")
	local camera = CFrame.lookAt(Vector3.zero, -direction.Unit)
	local tris = {}
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	local function tri(part, a, b, c, tex, uv)
		local cf = camera:Inverse() * part.CFrame
		a, b, c = cf*a, cf*b, cf*c
		minX = math.min(minX,a.X,b.X,c.X)
		maxX = math.max(maxX,a.X,b.X,c.X)
		minY = math.min(minY,a.Y,b.Y,c.Y)
		maxY = math.max(maxY,a.Y,b.Y,c.Y)
		local n = (b-a):Cross(c-a)
		if n.Magnitude < 0.000001 then return end
		local normal = n.Unit * (n.Z < 0 and -1 or 1)
		local light = .72+.28*math.max(0,normal:Dot(Vector3.new(-.4,.8,.45).Unit))
		table.insert(tris,{a,b,c,part.Color,light,tex,uv})
	end
	for _,p in model:GetDescendants() do
		if not p:IsA("BasePart") or p.Transparency >= .95 then continue end
		if p:IsA("MeshPart") then
			local mesh = assets:CreateEditableMeshAsync(p.MeshContent)
			local uvIds = mesh:GetUVs()
			local texture
			if p.TextureID ~= "" and #uvIds>0 then
				local img = assets:CreateEditableImageAsync(p.TextureContent)
				texture = {img.Size, img:ReadPixelsBuffer(Vector2.zero,img.Size)}
				img:Destroy()
			end
			local scale = p.Size / p.MeshSize
			for _,face in mesh:GetFaces() do
				local v = mesh:GetFaceVertices(face)
				local uv
				if texture then
					local u = mesh:GetFaceUVs(face)
					uv = {mesh:GetUV(u[1]),mesh:GetUV(u[2]),mesh:GetUV(u[3])}
				end
				tri(p,mesh:GetPosition(v[1])*scale,mesh:GetPosition(v[2])*scale,mesh:GetPosition(v[3])*scale,texture,uv)
			end
			mesh:Destroy()
		elseif p:IsA("WedgePart") or (p:IsA("Part") and p.Shape == Enum.PartType.Block) then
			local v = {}
			for _,z in {-1,1} do for _,y in {-1,1} do for _,x in {-1,1} do
				table.insert(v,Vector3.new(x,y,z)*p.Size*.5)
			end end end
			local faces = {{1,2,4,3},{5,7,8,6},{1,5,6,2},{3,4,8,7},{1,3,7,5},{2,6,8,4}}
			if p:IsA("WedgePart") then
				v[3],v[4]=v[1],v[2]
			end
			for _,f in faces do
				tri(p,v[f[1]],v[f[2]],v[f[3]])
				tri(p,v[f[1]],v[f[3]],v[f[4]])
			end
		else
			error("Use a Studio capture for unsupported shape: " .. p:GetFullName())
		end
	end
	assert(#tris>0,"Model has no visible geometry")
	local fit = .85*(resolution-1)/math.max(maxX-minX,maxY-minY)
	local function screen(v)
		return Vector3.new((v.X-(minX+maxX)*.5)*fit+resolution*.5,((minY+maxY)*.5-v.Y)*fit+resolution*.5,v.Z)
	end
	local pixels=buffer.create(resolution*resolution*3)
	local depth=table.create(resolution*resolution,-math.huge)
	for y=0,resolution-1 do for x=0,resolution-1 do
		local pos=3*(y*resolution+x)
		local f=y/(resolution-1)
		buffer.writeu8(pixels,pos,100-6*f)
		buffer.writeu8(pixels,pos+1,158-13*f)
		buffer.writeu8(pixels,pos+2,205-16*f)
	end end
	for _,t in tris do
		local a,b,c=screen(t[1]),screen(t[2]),screen(t[3])
		local d=(b.Y-c.Y)*(a.X-c.X)+(c.X-b.X)*(a.Y-c.Y)
		if math.abs(d)<.00001 then continue end
		for y=math.max(0,math.floor(math.min(a.Y,b.Y,c.Y))),math.min(resolution-1,math.ceil(math.max(a.Y,b.Y,c.Y))) do
			for x=math.max(0,math.floor(math.min(a.X,b.X,c.X))),math.min(resolution-1,math.ceil(math.max(a.X,b.X,c.X))) do
				local u=((b.Y-c.Y)*(x+.5-c.X)+(c.X-b.X)*(y+.5-c.Y))/d
				local v=((c.Y-a.Y)*(x+.5-c.X)+(a.X-c.X)*(y+.5-c.Y))/d
				local w=1-u-v
				local i=y*resolution+x+1
				local z=u*a.Z+v*b.Z+w*c.Z
				if u<0 or v<0 or w<0 or z<=depth[i] then continue end
				local color=t[4]
				local r,g,bv=color.R*255,color.G*255,color.B*255
				if t[6] then
					local size,buf=t[6][1],t[6][2]
					local uv=t[7][1]*u+t[7][2]*v+t[7][3]*w
					local offset=4*(math.floor((uv.Y%1)*size.Y)*size.X+math.floor((uv.X%1)*size.X))
					if buffer.readu8(buf,offset+3)<100 then continue end
					r=color.R*buffer.readu8(buf,offset)
					g=color.G*buffer.readu8(buf,offset+1)
					bv=color.B*buffer.readu8(buf,offset+2)
				end
				depth[i]=z
				local pos=(i-1)*3
				buffer.writeu8(pixels,pos,r*t[5])
				buffer.writeu8(pixels,pos+1,g*t[5])
				buffer.writeu8(pixels,pos+2,bv*t[5])
			end
		end
	end
	return pixels
end
return render
