-- Run this chunk on the server of the isolated Studio playtest.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer())
local shared = game.ReplicatedStorage.PaddlePanic
local tune = require(shared.KayakConfig)
local coopTune = require(shared.CoopConfig)
local Drive = require(game.ServerScriptService.PaddleDrive)
local Coop = require(game.ServerScriptService.PaddleCoop)
local Physics = require(game.ServerScriptService.PaddlePhysics)
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "PaddleHandlingProbe", workspace
local ok, result = xpcall(function()
 local model = game.ServerStorage.PaddlePanicKayak:Clone()
 model:PivotTo(CFrame.new(19000,9,19000))
 model.Parent = folder
 model.Hull.Anchored = true
 local boat = {model=model,hull=model.Hull,last={},members={},pairedStrokes=0}
 assert(Drive.accept(boat,"A","Left",1)==false)
 assert(Drive.accept(boat,"A","Right",1.01)==nil,"Opposite-key spam bypassed cadence")
 assert(Drive.accept(boat,"A","Left",1.02)==nil,"Same-key spam bypassed cadence")
 assert(Drive.accept(boat,"A","Right",1.16)==true,"Deliberate alternation missed")
 assert(Drive.accept(boat,"A","Right",1.32)==false)
 assert(Drive.accept(boat,"A","Left",2)==false,"Stale alternation bonus")
 boat.capsized=true
 assert(Drive.accept(boat,"A","Left",3)==nil)
 boat.capsized=false
 assert(Drive.accept(boat,"B","Right",2.01)==true,"Crew cooldowns were shared")
 local forward=-Vector3.zAxis
 local straight,left=Drive.motion(forward,Vector3.zero,0,"Left",false,1,1,1)
 local _,right=Drive.motion(forward,Vector3.zero,0,"Right",false,1,1,1)
 local alternate,correction=Drive.motion(forward,Vector3.zero,left,"Right",true,1,1,1)
 assert(left==-right and left>0)
 assert(alternate.Magnitude>straight.Magnitude and math.abs(correction)<math.abs(left))
 local yaw=0
 for _=1,20 do
  local _,nextYaw=Drive.motion(forward,Vector3.zero,yaw,"Left",false,1,1,1)
  yaw=nextYaw
 end
 assert(math.abs(yaw-tune.MaxPaddleYaw)<1e-5)
 local limit=Drive.motion(forward,forward*tune.MaxSpeed,0,"Left",true,2,1,1)
 assert(limit.Magnitude==0)
 local perfect=Coop.stroke(boat,"A",3,2)
 assert(perfect==1)
 perfect=Coop.stroke(boat,"B",3.03,2)
 assert(perfect==coopTune.PerfectMultiplier and model:GetAttribute("Sync")=="PERFECT" and boat.pairedStrokes==2)
 Coop.stroke(boat,"A",4,2)
 Coop.expire(boat,4+coopTune.SyncWindow+.01,2)
 assert(model:GetAttribute("Sync")=="MISS")
 local physics=Physics.new(folder)
 local hazard=Instance.new("Part")
 hazard.Anchored=true
 hazard.Position=boat.hull.Position+Vector3.xAxis*15
 hazard:SetAttribute("CapsizeOnImpact",true)
 hazard.Parent=folder
 boat.startsAt,boat.race,boat.capsizes,boat.balanceLast=0,{},0,{}
 boat.previousVelocity=Vector3.xAxis*(require(shared.PhysicsConfig).StrongImpact+2)
 boat.hull.Anchored=false
 physics.boats[boat]=true
 physics:collision(boat,hazard)
 assert(boat.capsized and boat.capsizes==1 and model:GetAttribute("LastImpactAt"),"Strong obstacle failed to capsize hull")
 physics:collision(boat,hazard)
 assert(boat.capsizes==1,"Same collision bypassed cooldown")
 physics:right(boat)
 assert(not boat.capsized and boat.hull.CFrame.UpVector.Y>.99 and boat.hull.AssemblyLinearVelocity.Magnitude<.01,"Righting failed")
 boat.hull.Anchored=true
 local character=Instance.new("Model")
 local root=Instance.new("Part")
 root.Name,root.Anchored,root.Parent="HumanoidRootPart",true,character
 character.PrimaryPart=root
 local hum=Instance.new("Humanoid")
 hum.Parent,character.Parent=character,folder
 local force=Instance.new("VectorForce",root)
 local r={state="Recovering",player=character,root=root,character=character,humanoid=hum,boat=boat,force=force,recoverAt=workspace:GetServerTimeNow()+99}
 physics:recover(r)
 assert(r.state=="Recovering","Normal recovery ignored its timer")
 physics:recover(r,true)
 assert(r.state=="Swimming" and r.recoverAt==nil,"Immediate recovery stayed blocked by the old timer")
 assert((root.Position-boat.hull.Position).Magnitude < 15)
 return {sameSideYawCap=yaw,firstImpulse=straight.Magnitude,alternatingImpulse=alternate.Magnitude,
  correctionYaw=correction,duoPerfect=perfect,antiSpam=true,capsizes=boat.capsizes,recovery=r.state}
end,debug.traceback)
folder:Destroy()
assert(ok,result)
return result
