if game:GetService("RunService"):IsStudio() then
	local test=game:GetService("StudioTestService")
	if test:GetTestArgs()=="DuoCycleFour" then
		task.defer(function()
			local ok,result=pcall(require(game.ServerStorage.DuoCyclePlaytest),{round=round,active=active,physics=physics,collectBox=collectBox,modes=modes})
			test:EndTest(ok and result or {ok=false,error=tostring(result)})
		end)
	end
end
