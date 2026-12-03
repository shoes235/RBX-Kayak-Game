-- Temporary Studio-only module called from the end of PaddleServer on the QA copy.
return function(round,voting,modes,physics,active,remote)
	local shared=game.ReplicatedStorage.PaddlePanic
	local test=game:GetService("StudioTestService")
	local duo=test:GetTestArgs()=="MapArtDuo"
	local function untilReady(label,fn,timeout)
		local deadline=os.clock()+timeout
		repeat
			local value=fn()
			if value then return value end
			task.wait(.05)
		until os.clock()>deadline
		error(label)
	end
	local ready,samples={},{}
	remote.OnServerEvent:Connect(function(p,id,stats)
		if id=="Ready" then ready[p]=true else samples[id]=stats end
	end)
	local results={}
	round.busy=true
	local function run()
		for _,name in {"WildRiver","RapidCanyon","TropicalIsland","PirateBay","FrozenOcean","LostOcean","StormySea","FloodedCity","VolcanicIsland","Sewer","HauntedMansion","EgyptianOasis"} do
			local crew=untilReady("lobby ready",function()
				local roster={}
				for _,candidate in round.events.candidates() do
					if ready[candidate] then table.insert(roster,candidate) end
					if #roster==(duo and 2 or 1) then return roster end
				end
			end,60)
			local p=crew[1]
			voting.map=name
			voting.mode="Classic"
			modes:choose("Classic")
			round:set("Preparing")
			local begin=os.clock()
			assert(round.events.prepare(crew,workspace:GetServerTimeNow()+1),name.." prepare")
			local loadMs=math.round((os.clock()-begin)*1000)
			local boat=next(active)
			assert(boat and shared:GetAttribute("MapId")==name)
			assert(#boat.members==#crew,name.." crew size")
			local grade=game.Lighting:FindFirstChild("PaddleCourseGrade")
			if physics.map:FindFirstChild("CourseLandmarks") then
				assert(grade and grade.TintColor==physics.map.LightingSettings:GetAttribute("GradeTint"),name.." lighting")
				assert(workspace.Terrain.WaterColor==physics.map.WaterSettings:GetAttribute("WaterColor"),name.." water")
			end
			round.events.start(workspace:GetServerTimeNow())
			round:set("Playing",workspace:GetServerTimeNow()+180)
			for _,rider in crew do
				untilReady("seat "..name,function() return physics:canPaddle(rider,boat) end,20)
			end
			local before=boat.hull.Position
			remote:FireClient(p,name)
			if duo then remote:FireClient(crew[2],name.."_partner") end
			local stats=untilReady("frame sample "..name,function() return samples[name] end,30)
			local distance=(boat.hull.Position-before).Magnitude
			assert(boat.strokes>0,name.." no accepted strokes")
			if duo then
				untilReady("partner sample",function() return samples[name.."_partner"] end,30)
				for _,rider in crew do assert(boat.contributions[rider].strokes>0,name.." rider strokes") end
			end
			-- Drive the real checkpoint sampler across every remaining gate in sequence.
			local midpoint
			for i=boat.race.index+1,#boat.race.route do
				local gate=boat.race.route[i]
				local pos=gate.CFrame:PointToWorldSpace(Vector3.new(0,0,2))
				boat.model:PivotTo(boat.model:GetPivot()+(pos-boat.hull.Position))
				boat.hull.AssemblyLinearVelocity=Vector3.zero
				boat.hull.AssemblyAngularVelocity=Vector3.zero
				boat.race:resetSample(workspace:GetServerTimeNow())
				boat.model:PivotTo(boat.model:GetPivot()+gate.CFrame.LookVector*4)
				untilReady("gate "..name.."/"..i,function() return boat.race.index>=i end,3)
				if i==math.round(#boat.race.route*.38) then
					local key=name.."_mid"
					remote:FireClient(p,key)
					midpoint=untilReady("mid-course sample "..name,function() return samples[key] end,30)
				end
			end
			untilReady("finish "..name,function() return boat.race.finishRank==1 end,3)
			results[name]={crew=#crew,frames=stats,landmarkFrames=midpoint,loadMs=loadMs,strokes=boat.strokes,travel=math.round(distance),gates=boat.race.index}
			shared:SetAttribute("ArtRaceResults",game:GetService("HttpService"):JSONEncode(results))
			if duo then print("MAP_ART_DUO_FINISH",name,boat.strokes,boat.race.index) end
			round:set("Resetting")
			round.events.reset()
			assert(not game.Lighting:FindFirstChild("PaddleCourseGrade"),name.." unload")
			round:set("WaitingForPlayers")
			task.wait(1)
		end
	end
	local ok,err=xpcall(run,debug.traceback)
	shared:SetAttribute("ArtRaceStatus",ok and "complete" or err)
	if duo then
		local result=game:GetService("HttpService"):JSONEncode({ok=ok,error=err,maps=results})
		print("MAP_ART_DUO "..result)
		test:EndTest(result)
	end
end
