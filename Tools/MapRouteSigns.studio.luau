-- Preserve the authored route instructions. A paddler approaching the rear
-- of a bend must be able to read the sign from that side as well.
local colors={WildRiver="275D4A",Sewer="345454",HauntedMansion="51405F",LostOcean="31556B",EgyptianOasis="695832"}
return function(map)
	if not colors[map.Name] then return 0 end
	local color=Color3.fromHex(colors[map.Name])
	local count=0
	for _,sign in map.Routes:GetChildren() do
		if not sign:IsA("BasePart") or sign.Name~="RouteSign" then continue end
		local face=sign:FindFirstChild("SurfaceGui")
		if not face then continue end
		sign.Color=color
		face.LightInfluence=.15
		face.MaxDistance=420
		local label=face:FindFirstChildWhichIsA("TextLabel")
		label.BackgroundColor3=color
		label.TextColor3=Color3.fromHex("FFF9DE")
		label.Font=Enum.Font.GothamBold
		local back=sign:FindFirstChild("CourseSignReverse")
		if not back then
			back=face:Clone()
			back.Name="CourseSignReverse"
			back.Face=Enum.NormalId.Back
			back.Parent=sign
		end
		for _,side in {-1,1} do
			local name=side==1 and "RightSupport" or "LeftSupport"
			local p=sign:FindFirstChild(name) or Instance.new("Part")
			p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
			p.Size=Vector3.new(.8,15,.8)
			p.CFrame=sign.CFrame*CFrame.new(side*sign.Size.X*.39,-sign.Size.Y/2-7.4,0)
			p.Material=Enum.Material.Metal;p.Color=color;p.Parent=sign
		end
		count+=1
	end
	return count
end
