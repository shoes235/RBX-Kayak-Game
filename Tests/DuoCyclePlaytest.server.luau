-- Temporary ServerStorage module. Use the existing SpectatorPlaytest.client and SpectatorTest remote.
return function(ctx)
	local Players=game:GetService("Players")
	local test=game:GetService("StudioTestService")
	local shared=game.ReplicatedStorage.PaddlePanic
	local remote=shared.SpectatorTest
	local report={checks={},clients={},joins={}}
	local ready,replies={},{}
	local function check(label,ok)
		assert(ok,label)
		table.insert(report.checks,label)
		if ctx.reconnect then print("Duo16Check "..label) end
	end
	local function waitFor(label,probe,seconds)
		local deadline=os.clock()+(seconds or 15)
		repeat
			local value=probe()
			if value then return value end
			task.wait(.05)
		until os.clock()>deadline
		error("Timeout: "..label.." (phase "..tostring(ctx.round.phase)..")")
	end
	local serial=0
	local connection=remote.OnServerEvent:Connect(function(p,id,data)
		if id=="ready" then ready[p]=true
		elseif replies[id] and replies[id].player==p then replies[id].data=data end
	end)
	local function ask(p,kind,param)
		serial+=1
		local id=tostring(serial)
		replies[id]={player=p}
		remote:FireClient(p,kind,kind=="inspect" and id or {id=id,action=param})
		local value=waitFor(p.Name.." "..kind,function() return replies[id].data end)
		replies[id]=nil
		return value
	end
	local function gate(boat,index)
		assert(not boat.race.finished and boat.race.index+1==index)
		local target=boat.race.route[index]
		local before=target.CFrame:PointToWorldSpace(Vector3.new(0,0,2))
		boat.model:PivotTo(boat.model:GetPivot()+(before-boat.hull.Position))
		boat.hull.AssemblyLinearVelocity=Vector3.zero
		boat.hull.AssemblyAngularVelocity=Vector3.zero
		boat.race:resetSample(workspace:GetServerTimeNow())
		boat.model:PivotTo(boat.model:GetPivot()+target.CFrame.LookVector*4)
		waitFor("gate "..index,function() return boat.race.index>=index end,4)
	end
	local function collect()
		local pair={}
		for boat in ctx.active do
			assert(#boat.members==2 and boat.model:GetAttribute("Mode")=="Duo","Expected two racers per boat")
			table.insert(pair,boat)
		end
		assert(#pair==2,"Expected two independent duo boats")
		return pair
	end
	local function run()
		ctx.round.busy=true
		assert(shared:GetAttribute("ServerType")=="DUO","Use DUO in the isolated Studio copy")
		waitFor("four ready lobby clients",function()
			local all=Players:GetPlayers()
			local expected=ctx.reconnect and 5 or 4
			if #all~=expected or #ctx.round.events.candidates()~=expected then return false end
			for _,p in all do if not ready[p] then return false end end
			return true
		end,120)
		if ctx.reconnect then
			local roster=Players:GetPlayers()
			ctx.reserve=roster[#roster]
			ask(ctx.reserve,"action","AFK")
			waitFor("reserve observer in lobby",function() return ctx.reserve:GetAttribute("AFK") and #ctx.round.events.candidates()==4 end)
		end
		for _,p in Players:GetPlayers() do
			table.insert(report.joins,p.UserId)
			local state=ask(p,"inspect")
			check(p.Name.." lobby controls outside spectator mode",not state.spectating and not state.visible)
		end
		-- Only shorten presentation delays in this disposable test server.
		local config=table.clone(ctx.round.config)
		config.MinimumPlayers=4
		for _,key in {"Intermission","VoteSeconds","MapVoteSeconds","RevealSeconds","MinimumSeconds","PreviewSeconds","Countdown"} do config[key]=1 end
		config.Results=7
		ctx.round.config=config
		ctx.round.busy=false
		waitFor("round one",function() return ctx.round.phase=="Playing" end,100)
		ctx.round.busy=true
		local teams=collect()
		local a,b=teams[1],teams[2]
		for _,boat in teams do
			for slot,p in boat.members do
				waitFor("seated "..p.Name,function() return ctx.physics:canPaddle(p,boat) end)
				local strokes=boat.strokes
				ask(p,"action",slot==1 and "Left" or "Right")
				check(p.Name.." stroke accepted",boat.strokes>strokes)
			end
		end
		require(game.ServerStorage.DuoPickupRuntime)(ctx,a,check,waitFor)
		gate(a,1)
		waitFor("team A leads",function() return a.model:GetAttribute("Rank")==1 end)
		gate(b,1)
		gate(b,2)
		waitFor("team B overtakes",function() return b.model:GetAttribute("Rank")==1 and a.model:GetAttribute("Rank")==2 end)
		check("rank switches following ordered gate crossings",true)
		if ctx.reconnect then
			require(game.ServerStorage.DuoReconnectRuntime)(ctx,b,ready,report,check,waitFor,ask)
		end
		for index=3,#b.race.route do gate(b,index) end
		waitFor("first team classified",function() return b.race.finishRank==1 end)
		for _,p in b.members do
			waitFor("finisher spectator target",function() return p:GetAttribute("SpectateBoat")==a.model.Name end)
			local state=ask(p,"inspect")
			report.clients[p.Name]=state
			check(p.Name.." spectates active team",state.visible and state.camera=="Enum.CameraType.Scriptable" and state.target==a.model.Name and not state.item and not state.paddles)
		end
		for index=2,#a.race.route do gate(a,index) end
		waitFor("second team classified",function() return a.race.finishRank==2 end)
		ctx.round.busy=false
		waitFor("results",function() return ctx.round.phase=="Results" end)
		for _,p in Players:GetPlayers() do check(p.Name.." received result",p:GetAttribute("Result")~=nil) end
		local left=b.members[2]
		local beforeDeparture={}
		for _,p in Players:GetPlayers() do beforeDeparture[p]=true end
		report.leftUserId=left.UserId
		remote:FireClient(left,"leave")
		waitFor("disconnect",function() return left.Parent~=Players end,30)
		ctx.round.busy=true
		test:AddPlayers(1)
		local replacement=waitFor("replacement client ready",function()
			for _,p in Players:GetPlayers() do if not beforeDeparture[p] and ready[p] then return p end end
		end,90)
		report.returnedUserId=replacement.UserId
		report.sameIdentity=left.UserId==replacement.UserId
		ctx.round.busy=false
		waitFor("reset cleanup",function() return ctx.round.phase=="WaitingForPlayers" or ctx.round.phase=="Intermission" end)
		check("previous boats removed",a.model.Parent==nil and b.model.Parent==nil)
		waitFor("second round",function() return ctx.round.phase=="Playing" end,100)
		local counted={}
		for _,boat in collect() do for _,p in boat.members do counted[p]=true end end
		check("newly connected client enters round two",counted[replacement] and not replacement:GetAttribute("Spectating"))
		for _,p in Players:GetPlayers() do check(p.Name.." second-round assignment",counted[p] and p:GetAttribute("Boat")~=nil and p:GetAttribute("Result")==nil) end
	end
	local ok,err=xpcall(run,debug.traceback)
	connection:Disconnect()
	ctx.round.busy=false
	report.ok=ok
	if not ok then report.error=err end
	return report
end
