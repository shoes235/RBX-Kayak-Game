-- Disposable copy only. Install RaceItemDuo42.server as ServerStorage.Race42MultiTest
-- (ModuleScript), install RaceItemDuo42.client as a StarterPlayerScripts LocalScript,
-- and create Race42MultiProbe (RemoteFunction) and Race42MultiReady (RemoteEvent)
-- under ReplicatedStorage.PaddlePanic. Set SessionConfig.StudioServerType="DUO" with
-- DataConfig.StudioSessionOnly=true. Append this hook to PaddleServer in memory and run
-- StudioTestService:ExecuteMultiplayerTestAsync(2,"Race42Multi") from Edit mode.
if game:GetService("RunService"):IsStudio() and game:GetService("StudioTestService"):GetTestArgs()=="Race42Multi" then
 local listening={}
 shared.Race42MultiReady.OnServerEvent:Connect(function(p)listening[p]=true end)
 round.busy=true
 task.defer(function()
  local ok,result=pcall(require(game.ServerStorage.Race42MultiTest),{round=round,active=active,physics=physics,data=Data,ready=listening,voting=voting,getMap=function()return map end})
  game:GetService("StudioTestService"):EndTest(ok and result or {ok=false,error=tostring(result)})
 end)
end
