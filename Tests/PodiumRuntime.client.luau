local player=game.Players.LocalPlayer
local report={maxRanks=0,maxActors=0,loadedTracks=0,fixed=true,hudHidden=false,seen=false}
local firstCamera
local cameraFrames=0
local Run=game:GetService("RunService")
Run:BindToRenderStep("PodiumTestCamera",Enum.RenderPriority.Last.Value+100,function()
 if player:GetAttribute("ViewingVictory") then
  cameraFrames+=1
  if cameraFrames>2 then
   local cf=workspace.CurrentCamera.CFrame
   if firstCamera then report.fixed=report.fixed and (cf.Position-firstCamera.Position).Magnitude<.01 else firstCamera=cf end
  end
 end
end)
local start=os.clock()
while os.clock()-start<12 do
 task.wait(.05)
 if player:GetAttribute("ViewingVictory") then
  report.seen=true
  local ranks,actors,loaded=0,0,0
  for _,v in workspace:GetChildren() do if v.Name=="VictoryPresentation" then
   ranks+=1
   for _,m in v:GetChildren() do if m:IsA("Model") then
    actors+=1
    local h=m:FindFirstChildOfClass("Humanoid")
    for _,track in h.Animator:GetPlayingAnimationTracks() do if track.Length>0 and track.TimePosition>0 then loaded+=1 end end
   end end
  end end
  report.maxRanks=math.max(report.maxRanks,ranks);report.maxActors=math.max(report.maxActors,actors);report.loadedTracks=math.max(report.loadedTracks,loaded)
  report.hudHidden=not player.PlayerGui.SessionHUD.Enabled

 elseif report.seen then break end
end
Run:UnbindFromRenderStep("PodiumTestCamera")
report.restoredHUD=player.PlayerGui.SessionHUD.Enabled
report.restoredCamera=workspace.CurrentCamera.CameraType==Enum.CameraType.Custom
report.cleaned=true;for _,v in workspace:GetChildren() do if v.Name=="VictoryPresentation" then report.cleaned=false end end
report.Passed=report.maxRanks==3 and report.maxActors==6 and report.loadedTracks==6 and report.fixed and report.hudHidden and report.restoredHUD and report.restoredCamera and report.cleaned
script:SetAttribute("Report",game.HttpService:JSONEncode(report))