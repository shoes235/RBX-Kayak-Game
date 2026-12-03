-- MEME_KAYAK_TEST_BEGIN
if game:GetService("RunService"):IsStudio() then
 local service=game:GetService("StudioTestService")
 local args=service:GetTestArgs()
 if type(args)=="table" and args.name=="MemeKayakIntegration" then
  task.spawn(function()
   local ok,result=xpcall(function()
    return require(game.ServerStorage.MemeKayakIntegration)({round=round,active=active,kayaks=kayaks,physics=physics,voting=voting,modes=modes,sessions=sessions,data=Data})
   end,debug.traceback)
   if not ok then result={ok=false,error=tostring(result)} end
   local summary={ok=result.ok,error=result.error,mode=result.mode,checks=result.checks and #result.checks,load=result.load,baselineLoad=result.baselineLoad,skins={}}
   for _,skin in result.skins or {} do
    table.insert(summary.skins,{id=skin.id,mass=skin.mass,centerError=skin.centerError,speed=skin.speed,yaw=skin.yaw,fallPassed=skin.fall and skin.fall.ok,fallChecks=skin.fall and #skin.fall.checks})
   end
   print("MEME_KAYAK_TEST_RESULT "..game:GetService("HttpService"):JSONEncode(summary))
   service:EndTest(game:GetService("HttpService"):JSONEncode(result))
  end)
 end
end
-- MEME_KAYAK_TEST_END
