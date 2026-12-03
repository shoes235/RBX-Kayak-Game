-- Edit-mode only: extend existing authored controls, never construct runtime UI.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local vote=game.StarterGui.SessionHUD.Vote
local source=assert(vote:FindFirstChild("Option4"),"Existing Option4 is required")
for i=5,6 do
 if not vote:FindFirstChild("Option"..i) then
  local button=source:Clone();button.Name="Option"..i;button.Parent=vote
 end
end
vote.Position=UDim2.fromScale(.5,.5)
vote:SetAttribute("WideSize",UDim2.fromOffset(924,288))
vote:SetAttribute("CompactSize",UDim2.fromOffset(360,744))
vote:SetAttribute("ModeWideSize",UDim2.fromOffset(620,172))
vote:SetAttribute("ModeCompactSize",UDim2.fromOffset(360,288))
vote:SetAttribute("MapWideSize",UDim2.fromOffset(924,172))
vote:SetAttribute("MapCompactSize",UDim2.fromOffset(360,402))
vote:SetAttribute("PreferredScale",.85)
vote.ResponsiveScale.Scale=.85
local status=game.StarterGui.SessionHUD.Status
status:SetAttribute("PreferredScale",.8)
status.ResponsiveScale.Scale=.8
vote.Size=vote:GetAttribute("WideSize")
vote.Title.Size=UDim2.new(1,-24,0,32)
local definitions=require(game.ReplicatedStorage.PaddlePanic.ModeConfig).Modes
for i=1,6 do
 local button=assert(vote:FindFirstChild("Option"..i),"Missing authored option "..i)
 local widePosition=UDim2.fromOffset(12+((i-1)%3)*300,48+math.floor((i-1)/3)*116)
 button:SetAttribute("WidePosition",widePosition)
 button:SetAttribute("WideSize",UDim2.fromOffset(296,108))
 button:SetAttribute("CompactPosition",UDim2.fromOffset(12,48+(i-1)*114))
 button:SetAttribute("CompactSize",UDim2.fromOffset(336,108))
 button:SetAttribute("ModeWidePosition",UDim2.fromOffset(12+((i-1)%2)*300,48+math.floor((i-1)/2)*116))
 button:SetAttribute("ModeWideSize",button:GetAttribute("WideSize"))
 button:SetAttribute("ModeCompactPosition",button:GetAttribute("CompactPosition"))
 button:SetAttribute("ModeCompactSize",button:GetAttribute("CompactSize"))
 button:SetAttribute("MapWidePosition",UDim2.fromOffset(12+(i-1)*300,48))
 button:SetAttribute("MapWideSize",UDim2.fromOffset(296,108))
 button:SetAttribute("MapCompactPosition",UDim2.fromOffset(12,48+(i-1)*114))
 button:SetAttribute("MapCompactSize",UDim2.fromOffset(336,108))
 button.Position=widePosition;button.Size=button:GetAttribute("WideSize")
 button.Visible=true
 if definitions[i] then
  button.Title.Text=definitions[i].Name
  button.Description.Text=definitions[i].Description
  button.Count.Text="0 votes"
 end
 for _,name in {"Title","Description","Count"} do
  local label=button[name];label.Size=UDim2.new(1,-16,0,label.Size.Y.Offset)
 end
end
return "Two-mode and six-map voting layouts configured"
