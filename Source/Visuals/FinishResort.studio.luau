local decor=workspace.PaddleLobby.ResortVisuals
assert(not decor:FindFirstChild('SafetyDisplay'),'Safety display already authored')
local display=Instance.new('Model');display.Name='SafetyDisplay';display.Parent=decor
for _,p in decor:GetChildren() do
 if p.Name=='BoardPillar' then p.Size=Vector3.new(1,22,1);p.Position=Vector3.new(p.Position.X,46,p.Position.Z) end
end
for _,x in {-31,31} do
 for i=0,7 do
  local angle=i*math.pi/4
  local p=Instance.new('Part');p.Name='LifeRingSegment';p.Size=Vector3.new(1,1.7,1)
  p.CFrame=CFrame.new(x,40+math.sin(angle)*2,182-math.cos(angle)*2)*CFrame.Angles(angle,0,0)
  p.Color=i%2==0 and Color3.fromRGB(255,126,62) or Color3.fromRGB(255,244,208)
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Material=Enum.Material.SmoothPlastic;p.Parent=display
 end
 local paddle=game.ReplicatedStorage.PaddlePanic.VisualAssets.DoublePaddle:Clone();paddle.Name='DisplayPaddle'
 for _,p in paddle:GetDescendants() do if p:IsA('BasePart') then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false end end
 paddle:PivotTo(CFrame.new(x,40,177)*CFrame.Angles(0,0,math.rad(55)));paddle.Parent=display
end
return 'Decorative safety rings and paddles authored'
