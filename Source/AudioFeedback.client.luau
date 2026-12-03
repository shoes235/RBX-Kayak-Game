local Players=game:GetService("Players")
local SoundService=game:GetService("SoundService")
local player=Players.LocalPlayer
local clickSound=SoundService:WaitForChild("ButtonClickSound")
local fallSound=SoundService:WaitForChild("FallSound")

local function play(sound)
 sound:Stop()
 sound:Play()
end

local function bind(object)
 if object:IsA("GuiButton") then
  object.Activated:Connect(function()
   if not object:GetAttribute("OwnsClickSound") then play(clickSound) end
  end)
 end
end

for _,object in player:WaitForChild("PlayerGui"):GetDescendants() do bind(object) end
player.PlayerGui.DescendantAdded:Connect(bind)

local lastState=player:GetAttribute("PaddleState")
player:GetAttributeChangedSignal("PaddleState"):Connect(function()
 local state=player:GetAttribute("PaddleState")
 if state=="Ragdoll" and lastState~="Ragdoll" then play(fallSound) end
 lastState=state
end)
