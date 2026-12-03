-- Fingerprint authored collision, route gates, water and hazard geometry before and after installation.
local maps={}
for _,map in game.ServerStorage.Maps:GetChildren() do
	local records={}
	local partCount=0
	for _,p in map:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		partCount+=1
		local group=p
		while group.Parent~=map do group=group.Parent end
		local protected=p.CanCollide or p.Name=="River" or p.Name=="WaterSegment" or p.Name=="Start"
			or group.Name=="Checkpoints" or group.Name=="RouteNodes" or group.Name=="WaterLevels"
			or ((group.Name=="Gimmicks" or group.Name=="MovingObstacles") and not p:FindFirstAncestor("CourseObstacleArt"))
		if protected then
			local values={p:GetFullName(),p.ClassName,tostring(p.Size),tostring(p.CFrame),tostring(p.Anchored),
				tostring(p.CanCollide),tostring(p.CanTouch),tostring(p.CanQuery),tostring(p:GetAttribute("Order"))}
			table.insert(records,table.concat(values,"|"))
		end
	end
	table.sort(records)
	local digest=0
	for _,s in records do
		for i=1,#s do digest=(digest*31+string.byte(s,i))%4294967291 end
	end
	maps[map.Name]={protected=#records,hash=string.format("%08x",digest),parts=partCount}
end
return game:GetService("HttpService"):JSONEncode(maps)
