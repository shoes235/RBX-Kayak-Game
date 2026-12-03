local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local Renderer={}
local random=Random.new()
local function fade(model,delta,lifetime)
 for _,p in model:GetDescendants() do
  if p:IsA("BasePart") then
   p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
   TweenService:Create(p,TweenInfo.new(lifetime,Enum.EasingStyle.Linear),{CFrame=p.CFrame+delta,Transparency=1}):Play()
  end
 end
 Debris:AddItem(model,lifetime)
end
function Renderer.emit(template,cf,parent)
 local kind=template:GetAttribute("EffectKind")
 local lifetime=template:GetAttribute("Lifetime") or 1.5
 if kind=="Confetti" then
  local papers=template:GetChildren()
  for i=1,template:GetAttribute("Count") or 28 do
   local p=papers[(i-1)%#papers+1]:Clone()
   p.CFrame=cf*CFrame.Angles(random:NextNumber(-3,3),random:NextNumber(-3,3),random:NextNumber(-3,3))
   p.Parent=parent
   local horizontal=Vector3.new(random:NextNumber(-5,5),0,random:NextNumber(-5,5))
   local peak=p.CFrame+horizontal+Vector3.new(0,random:NextNumber(3,6),0)
   local rise=TweenService:Create(p,TweenInfo.new(.45,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{CFrame=peak})
   rise:Play()
   task.delay(.45,function()
    if p.Parent then TweenService:Create(p,TweenInfo.new(lifetime-.45,Enum.EasingStyle.Sine),{CFrame=(peak+Vector3.new(0,-5,0))*CFrame.Angles(4,3,2),Transparency=1}):Play() end
   end)
   Debris:AddItem(p,lifetime)
  end
 elseif kind=="Bubbles" or kind=="Rainbow" then
  local m=template:Clone()
  local offset=kind=="Bubbles" and Vector3.new(random:NextNumber(-1,1),0,random:NextNumber(-.4,.4)) or Vector3.zero
  m:PivotTo(cf+offset);m.Parent=parent
  fade(m,kind=="Bubbles" and Vector3.new(0,2.4,1) or Vector3.new(0,0,2.5),lifetime)
 elseif kind=="GhostMist" then
  local m=template:Clone();m:PivotTo(cf);m.Parent=parent
  local emitter=m:FindFirstChildWhichIsA("ParticleEmitter",true);emitter.Enabled=false;emitter:Emit(3)
  Debris:AddItem(m,lifetime)
 end
end
return Renderer
