if game:GetService("RunService"):IsStudio() then
 local args=game:GetService("StudioTestService"):GetTestArgs()
 if type(args)=="table" and args.name=="RewardsIntegration" then
  task.delay(150,function() game:GetService("StudioTestService"):EndTest({ok=false,error="Test timeout"}) end)
  task.spawn(function()
   local ok,result=pcall(require(game.ServerStorage.RewardPlaytest),{physics=physics,round=round,active=active,data=Data,count=args.count,disasters=function() return disasters end})
   game:GetService("StudioTestService"):EndTest(ok and result or {ok=false,error=tostring(result)})
  end)
 end
end
