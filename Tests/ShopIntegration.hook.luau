if game:GetService("RunService"):IsStudio() then
 local args=game:GetService("StudioTestService"):GetTestArgs()
 if type(args)=="table" and args.name=="ShopIntegration" then
  task.spawn(function()
   local ok,result=xpcall(function()
    return require(game.ServerStorage.ShopIntegration)({round=round,active=active,kayaks=kayaks,physics=physics,voting=voting,modes=modes,sessions=sessions,data=Data})
   end,debug.traceback)
   game:GetService("StudioTestService"):EndTest(ok and result or {ok=false,error=tostring(result)})
  end)
 end
end
