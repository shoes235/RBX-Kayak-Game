-- A real client leaves. A separate lobby observer exercises the reservation
-- branch with a test-only key substitution after verifying spectator isolation.
return function(ctx,boat,ready,report,check,waitFor,ask)
	local players=game:GetService("Players")
	local remote=game.ReplicatedStorage.PaddlePanic.SpectatorTest
	local slot=2
	local survivor=boat.members[1]
	local leaving=boat.members[slot]
	local roundId,boatName=boat.roundId,boat.model.Name
	local initialProgress=boat.race.index
	local departureId=leaving.UserId
	local entrant=assert(ctx.reserve)
	if entrant:GetAttribute("AFK") then ask(entrant,"action","AFK") end
	if not entrant:GetAttribute("Spectating") then ask(entrant,"action","Spectate") end
	remote:FireClient(leaving,"leave")
	waitFor("in-race real disconnect",function()
		return leaving.Parent~=players and not boat.members[slot] and not boat.model:GetAttribute("PartnerConnected")
	end,45)
	check("surviving racer keeps original boat and progress",boat.members[1]==survivor and boat.roundId==roundId and boat.race.index==initialProgress and not boat.race.dnf)
	local strokes=boat.strokes
	ask(survivor,"action","Right")
	check("remaining racer can paddle the vacant side",boat.strokes>strokes)
	local natural=entrant.UserId==departureId
	report.reconnect={departedUserId=departureId,joinedUserId=entrant.UserId,sameNetworkIdentity=natural,seat=slot}
	if not natural then
		waitFor("unrelated reconnect spectator",function() return entrant:GetAttribute("Spectating")==true and not entrant:GetAttribute("Boat") end)
		local state=ask(entrant,"inspect")
		check("unrelated client cannot take reserved seat",boat.members[slot]==nil and state.spectating and state.visible)
		waitFor("new profile and character registered",function() return ctx.profileReady(entrant) and ctx.physics.players[entrant]~=nil end,30)
		assert(ctx.aliasAndRestore,"Reconnect test hook missing")
		assert(ctx.aliasAndRestore(departureId,entrant),"Original reconnect handler rejected isolated ticket")
		report.reconnect.branch="production handler with test-only reservation-key substitution"
	else
		report.reconnect.branch="production join event with identical UserId"
	end
	waitFor("original crew slot restored",function()
		return boat.members[slot]==entrant and entrant:GetAttribute("Boat")==boatName and boat.model.Seat2.Occupant==entrant.Character.Humanoid and ctx.physics:canPaddle(entrant,boat)
	end,20)
	check("team and course restored",boat.members[1]==survivor and boat.roundId==roundId and boat.race.index>=initialProgress and boat.model:GetAttribute("PartnerConnected")==true and not entrant:GetAttribute("Spectating"))
	strokes=boat.strokes
	ask(entrant,"action","Right")
	check("restored second seat submits valid strokes",boat.strokes>strokes)
end
