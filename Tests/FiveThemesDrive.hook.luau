-- Temporary ModuleScript in ServerScriptService. Require BEFORE PaddleServer's first line.
-- Invoke StudioTestService multiplayer test with 3 clients and "FiveThemesDrive:<MapId>".
local run=game:GetService("RunService")
if not run:IsStudio() then return false end
local ts=game:GetService("StudioTestService")
local args=ts:GetTestArgs()
if type(args)~="string" or string.sub(args,1,16)~="FiveThemesDrive:" then return false end
local mapId=string.sub(args,17)
local canonical={"WildRiver","RapidCanyon","TropicalIsland","PirateBay","FrozenOcean","LostOcean","StormySea","FloodedCity","VolcanicIsland","Sewer","HauntedMansion","EgyptianOasis"}
assert(table.find(canonical,mapId) or ({Remaining=true,AvatarContacts=true,BatchAvatars=true,FinalRegression=true,Canonical=true,CanonicalStability=true})[mapId],"Unknown test map")
local avatarContacts=mapId=="AvatarContacts"
local mapIds=mapId=="Canonical" and canonical
 or mapId=="CanonicalStability" and {"WildRiver","RapidCanyon","TropicalIsland"}
 or mapId=="Remaining" and {"Sewer","HauntedMansion","EgyptianOasis","LostOcean"}
 or mapId=="FinalRegression" and {"WildRiver","HauntedMansion","EgyptianOasis"}
 or (avatarContacts or mapId=="BatchAvatars") and {"HauntedMansion","EgyptianOasis"} or {mapId}
local shared=game.ReplicatedStorage.PaddlePanic
local remote=Instance.new("RemoteEvent");remote.Name="FiveThemesDriveTest";remote.Parent=shared
local route=script.Parent.PaddleRoute:Clone();route.Name="FiveThemesDriveRoute";route.Parent=game.ReplicatedStorage
local context={mapId=mapIds[1],remote=remote,ready={},clients={},recoveries=0,reboardRequests=0,recoveryDiagnostics={}}
local results=Instance.new("Folder");results.Name="FiveThemesDriveResults";results.Parent=game.ReplicatedStorage
local function capture(name,key)
 local module=require(script.Parent[name]);local original=module.new
 module.new=function(...)
  local instance=original(...);context[key]=instance;return instance
 end
 return module
end
local Physics=capture("PaddlePhysics","physics")
local recover=Physics.recoverBoat
Physics.recoverBoat=function(self,boat)
 context.recoveries+=1
 local point=boat.hull.Position
 local diagnostic={phase=shared:GetAttribute("Phase"),map=context.mapId,mode=boat.model:GetAttribute("Mode"),
  position=tostring(point),waterHeight=self:waterHeight(point),anchored=boat.hull.Anchored,
  up=boat.hull.CFrame.UpVector.Y,speed=boat.hull.AssemblyLinearVelocity.Magnitude,
  angularSpeed=boat.hull.AssemblyAngularVelocity.Magnitude,capsized=boat.capsized==true,
  checkpoint=boat.race.index,elapsed=workspace:GetServerTimeNow()-boat.startsAt,
  outOfBounds=self:outOfBounds(point),source=debug.traceback("recover observer",2)}
 table.insert(context.recoveryDiagnostics,diagnostic)
 print("FIVE_THEMES_RECOVERY",game:GetService("HttpService"):JSONEncode(diagnostic))
 return recover(self,boat)
end
capture("PaddleMaps","maps")
capture("PaddleModes","modes")
capture("PaddleVoting","voting")
capture("PaddleSessions","sessions")
capture("PaddleMapEvents","mapEvents")
-- Fixture only: current production matchmaking separates solo and duo servers.
local Matching=require(script.Parent.PaddleMatchmaking)
Matching.build=function(_,players)
 local sorted=table.clone(players)
 table.sort(sorted,function(a,b)return a.UserId<b.UserId end)
 assert(#sorted==3,"Three clients required")
 return {{sorted[1],sorted[2]},{sorted[3]}}
end
remote.OnServerEvent:Connect(function(player,kind,value)
 if kind=="ready" then context.ready[player]=true
 elseif kind=="status" and type(value)=="table" and value.mapId==context.mapId then context.clients[player.Name]=value
 elseif kind=="reboard" and context.physics then
  local record=context.physics.players[player]
  local boat=record and record.boat
  if boat then
   context.reboardRequests+=1
   -- Use the existing distance, state and race validation; never move a character here.
   if boat.capsized then context.physics:interact(player,boat,nil)
   else context.physics:interact(player,boat,boat.members[1]==player and 1 or 2) end
  end
 end
end)
local Rounds=require(script.Parent.RoundManager);local original=Rounds.new
Rounds.new=function(...)
 local round=original(...);round.busy=true;context.round=round
 task.defer(function()
  local batch={ok=true,maps={}}
  for _,id in mapIds do
   local stats=game:GetService("Stats")
   local startMemoryMB=stats:GetTotalMemoryUsageMb()
   context.mapId=id;context.clients={};context.recoveries=0;context.reboardRequests=0;context.recoveryDiagnostics={}
   local ok,result=pcall(function()
    return require(avatarContacts and script.Parent.AvatarContactServer or script.Parent.FiveThemesDriveServer)(context)
   end)
   if not ok then result={ok=false,error=tostring(result),map=id,clients=context.clients,recoveries=context.recoveries,cleanupOk=false} end
   result.beforeMapMemoryMB=startMemoryMB
   result.afterReset={
    serverMemoryMB=stats:GetTotalMemoryUsageMb(),serverInstances=stats.InstanceCount,
    workspaceDescendants=#workspace:GetDescendants(),boats=#workspace.PaddlePanic.Kayaks:GetChildren(),
    activeMapPresent=workspace.PaddlePanic:FindFirstChild("ActiveMap")~=nil,
   }
   print("FIVE_THEMES_RESET",game.HttpService:JSONEncode({map=id,ok=result.ok,afterReset=result.afterReset}))
   result.recoveryDiagnostics=context.recoveryDiagnostics
   table.insert(batch.maps,result)
   if not result.ok then batch.ok=false end
   local json=game:GetService("HttpService"):JSONEncode(result)
   local value=Instance.new("StringValue");value.Name=id;value.Value=json;value.Parent=results
   print("FIVE_THEMES_DRIVE_RESULT",json)
   if not result.cleanupOk then batch.aborted="Round cleanup failed; remaining maps were not started";break end
  end
  ts:EndTest(#mapIds==1 and batch.maps[1] or batch)
 end)
 return round
end
return true
