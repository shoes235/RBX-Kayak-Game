local service=game:GetService("StudioTestService")
local args=service:GetTestArgs()
if type(args)=="table" and args.name=="MemeKayakPersistence" then
 task.spawn(function()
  local ok,r=xpcall(function() return require(game.ServerStorage.MemeKayakPersistence)(args) end,debug.traceback)
  service:EndTest(ok and r or {ok=false,error=tostring(r)})
 end)
end
