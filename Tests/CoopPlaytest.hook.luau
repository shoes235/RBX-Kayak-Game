if game:GetService("RunService"):IsStudio() then
 local args=game:GetService("StudioTestService"):GetTestArgs()
 if type(args)=="table" and args.name=="CoopIntegration" then
  task.spawn(function()
   local ok,result=pcall(require(game.ServerStorage.CoopPlaytest),{physics=physics,round=round,active=active,disasters=function() return disasters end,count=args.count})
   game:GetService("StudioTestService"):EndTest(ok and result or {ok=false,error=tostring(result)})
  end)
 end
end
