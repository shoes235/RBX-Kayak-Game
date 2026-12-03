local shared=game.ReplicatedStorage:WaitForChild('PaddlePanic')
local remote=shared:WaitForChild('VisualTest')
local Players=game:GetService('Players')
remote.OnClientEvent:Connect(function(command,value)
 if command=='stroke' then shared.Action:FireServer(value)
 elseif command=='showcase' then
  for i=1,80 do
   if shared:GetAttribute('VisualCaptureDone') then break end
   shared.Action:FireServer((i+Players.LocalPlayer.UserId)%2==0 and 'Left' or 'Right');task.wait(.28)
  end
 elseif command=='observe' then
  local report={paddles=0,peerAnimation=false,tracks={}}
  local seen={}
  for i=1,20 do
   shared.Action:FireServer(i%2==0 and 'Left' or 'Right');task.wait(.17)
   report.paddles=0
   for _,p in Players:GetPlayers() do
   local c=p.Character
   if c and c:FindFirstChild('EquippedPaddle') then report.paddles+=1 end
   if c and c:FindFirstChild('Humanoid') then
    for _,track in c.Humanoid.Animator:GetPlayingAnimationTracks() do
     local id=track.Animation.AnimationId
     if id=='rbxassetid://109629499396325' or id=='rbxassetid://99876104228448' then
      if not seen[p.Name..id] and track.Length>0 then
       seen[p.Name..id]=true;table.insert(report.tracks,{player=p.Name,id=id,length=track.Length})
      end
      if p~=Players.LocalPlayer and track.Length>0 then report.peerAnimation=true end
     end
    end
   end
  end
  end
  remote:FireServer('report',report)
  local boat=workspace.PaddlePanic.Kayaks:FindFirstChild(value)
  if boat then
   game:GetService('RunService'):BindToRenderStep('VisualTestCamera',Enum.RenderPriority.Camera.Value+10,function()
    if boat.Parent then workspace.CurrentCamera.CameraType=Enum.CameraType.Scriptable;workspace.CurrentCamera.CFrame=CFrame.lookAt(boat.Hull.Position+Vector3.new(13,9,-14),boat.Hull.Position+Vector3.new(0,2,0)) end
   end)
  end
 end
end)
