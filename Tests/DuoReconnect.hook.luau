-- Append only to the disposable Studio server after InstallDuoReconnect.
if game:GetService("RunService"):IsStudio() then
	local test=game:GetService("StudioTestService")
	if test:GetTestArgs()=="DuoMidraceReconnect" then
		local function aliasAndRestore(oldId,player)
			local ticket=assert(departedCrew[oldId],"No ticket for disconnected racer")
			local newId=player.UserId
			assert(oldId~=newId and not departedCrew[newId] and ticket.boat.returningCrew[ticket.slot]==oldId)
			assert(ticket.counted and ticket.roundId==roundId and ticket.boat.members[ticket.slot]==nil)
			assert(not restoreCrew(player),"Foreign identity accepted prior to test substitution")
			departedCrew[oldId]=nil
			departedCrew[newId]=ticket
			ticket.boat.returningCrew[ticket.slot]=newId
			local restored=restoreCrew(player)
			assert(restored and not departedCrew[newId] and not ticket.boat.returningCrew[ticket.slot])
			assert(ticket.boat.loadouts[player]==ticket.loadout and ticket.boat.contributions[player]==ticket.contribution)
			assert(not restoreCrew(player),"Consumed ticket accepted twice")
			return restored
		end
		task.defer(function()
			local ok,result=pcall(require(game.ServerStorage.DuoCyclePlaytest),{
				reconnect=true,round=round,physics=physics,active=active,collectBox=collectBox,modes=modes,
				profileReady=function(p) return Data:ready(p) end,aliasAndRestore=aliasAndRestore,
			})
			local report=ok and result or {ok=false,error=tostring(result)}
			local encoded=game:GetService("HttpService"):JSONEncode(report)
			print("DUO16_RECONNECT_RESULT "..encoded)
			test:EndTest(encoded)
		end)
	end
end
