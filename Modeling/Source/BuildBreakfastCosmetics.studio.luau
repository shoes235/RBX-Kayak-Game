-- Run in Edit mode. Builds two editable cosmetics from the existing boat and grip templates.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local assets=game.ReplicatedStorage.PaddlePanic.ShopAssets
local function piece(model,name,size,position,color)
	local p=Instance.new("Part")
	p.Name=name
	p.Size=size
	p.CFrame=model:GetPivot()*CFrame.new(position)
	p.Color=Color3.fromHex(color)
	p.Material=Enum.Material.SmoothPlastic
	p.Anchored=true
	p.CanCollide=false
	p.CanTouch=false
	p.CanQuery=false
	p.Massless=true
	p.EnableFluidForces=false
	p.Parent=model
	return p
end
local V=Vector3.new
if not assets:FindFirstChild("ToasterKayak") then
	local boat=assets.ClassicKayak:Clone()
	boat.Name="ToasterKayak"
	for _,p in boat:GetDescendants() do
		if p:IsA("BasePart") then
			p.EnableFluidForces=false
			p.CanCollide=false
			p.CanTouch=false
			p.CanQuery=false
			p.Massless=true
			if p.Name=="Deck" or p.Name=="TaperedHull" then p.Color=Color3.fromHex("78CDD1") end
			if p.Name=="DeckStripe" then p.Color=Color3.fromHex("FFDB88");p:SetAttribute("TeamTint",true) end
			if p.Name=="SoloCargoCover" then p:SetAttribute("SeatMode","Solo") end
			if p.Name=="Cushion2" or p.Name=="Cockpit2" or p.Name=="Backrest2" then p:SetAttribute("SeatMode","Duo") end
		end
	end
	for _,side in {-1,1} do
		piece(boat,"EnamelShell",V(.34,1.35,7.35),V(side*2.11,.64,0),"F47865")
		piece(boat,"PolishedRim",V(.38,.17,7.45),V(side*2.11,1.35,0),"FFEFCF")
		piece(boat,"ChromeFoot",V(.35,.17,7.25),V(side*2.11,-.04,0),"314756")
		for i=-1,1 do
			piece(boat,"Vent",V(.03,.09,.72),V(side*2.29,.55,i*.97),"873E39")
		end
		-- Bread pops up outside the two cockpit envelopes.
		local z=side*4.02
		piece(boat,"ToastSlot",V(2.48,.1,.68),V(0,.72,z),"32343C")
		piece(boat,"Crust",V(1.82,1.38,.39),V(0,1.46,z),"AD6033")
		piece(boat,"BreadCrown",V(2.03,.54,.43),V(0,2.11,z),"B96D38")
		for _,face in {-1,1} do
			piece(boat,"GoldenCrumb",V(1.55,1.22,.035),V(0,1.52,z+face*.21),"FFC776")
			piece(boat,"GoldenCrown",V(1.77,.32,.035),V(0,2.11,z+face*.231),"FFDA90")
			piece(boat,"ToastMark",V(.19,.45,.04),V(-.39,1.65,z+face*.238),"E8A45D")
			piece(boat,"ToastMark",V(.18,.3,.04),V(.35,1.37,z+face*.238),"E8A45D")
		end
	end
	piece(boat,"LeverTrack",V(.08,1.02,.2),V(2.33,.74,2.36),"304858")
	piece(boat,"LeverHandle",V(.6,.26,.82),V(2.55,.97,2.36),"F6C454")
	boat:SetAttribute("Approved",true)
	boat.Parent=assets
end
if not assets:FindFirstChild("SpatulaPaddle") then
	local paddle=assets.DefaultPaddle:Clone()
	paddle.Name="SpatulaPaddle"
	local shaft=paddle.Shaft
	shaft.Color=Color3.fromHex("A55D37")
	for _,side in {-1,1} do
		local original=paddle[side==-1 and "LeftBlade" or "RightBlade"]
		original.Transparency=1
		local function welded(name,size,x,z,color)
			local p=piece(paddle,name,size,V(side*x,0,z),color)
			p.Anchored=false
			local weld=Instance.new("WeldConstraint")
			weld.Part0=shaft
			weld.Part1=p
			weld.Parent=p
		end
		welded("SteelNeck",V(.85,.13,.23),3.34,0,"728E9F")
		welded("BladeHeel",V(.45,.13,1.27),3.9,0,"CCDDE5")
		for i=-2,2 do welded("SlottedBlade",V(1.26,.14,.17),4.72,i*.275,"DDEBF0") end
		welded("BladeLip",V(.18,.14,1.28),5.3,0,"ACC7D7")
		welded("SiliconeGrip",V(.75,.29,.29),2.52,0,"F47865")
	end
	for _,p in paddle:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true;p.EnableFluidForces=false
		end
	end
	paddle:SetAttribute("Approved",true)
	paddle.Parent=assets
end
