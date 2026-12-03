-- Edit-mode authored UI; runtime only clones the saved avatar template.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local vote=game.StarterGui.SessionHUD.Vote
local theme=require(game.ReplicatedStorage.PaddlePanic.UITheme)
for _,button in vote:GetChildren() do
 if not button:IsA("TextButton") or not button.Name:match("^Option%d+$") then continue end
 if button:FindFirstChild("Voters") then continue end
 local row=Instance.new("ScrollingFrame")
 row.Name="Voters"
 row.BackgroundTransparency=1
 row.BorderSizePixel=0
 row.Position=UDim2.fromOffset(8,104)
 row.Size=UDim2.new(1,-16,0,38)
 row.CanvasSize=UDim2.new()
 row.AutomaticCanvasSize=Enum.AutomaticSize.X
 row.ScrollingDirection=Enum.ScrollingDirection.X
 row.ScrollBarThickness=3
 row.ScrollBarImageColor3=theme.Colors.Ink
 row.ZIndex=button.Count.ZIndex
 local layout=Instance.new("UIListLayout")
 layout.FillDirection=Enum.FillDirection.Horizontal
 layout.SortOrder=Enum.SortOrder.LayoutOrder
 layout.Padding=UDim.new(0,4)
 layout.Parent=row
 local avatar=Instance.new("ImageLabel")
 avatar.Name="AvatarTemplate"
 avatar.Size=UDim2.fromOffset(32,32)
 avatar.BackgroundColor3=theme.Colors.Cream
 avatar.BorderSizePixel=0
 avatar.Image=""
 avatar.Visible=false
 avatar.ZIndex=row.ZIndex
 local corner=Instance.new("UICorner")
 corner.CornerRadius=UDim.new(1,0)
 corner.Parent=avatar
 avatar.Parent=row
 row.Parent=button
 local index=tonumber(button.Name:match("%d+"))-1
 for _,layoutName in {"Wide","Compact","ModeWide","ModeCompact"} do
  local size=button:GetAttribute(layoutName.."Size")
  local position=button:GetAttribute(layoutName.."Position")
  local columns=layoutName=="Wide" and 3 or layoutName=="ModeWide" and 2 or 1
  button:SetAttribute(layoutName.."Size",size+UDim2.fromOffset(0,42))
  button:SetAttribute(layoutName.."Position",position+UDim2.fromOffset(0,math.floor(index/columns)*42))
 end
 button.Size=button:GetAttribute("WideSize")
 button.Position=button:GetAttribute("WidePosition")
end
if not vote:GetAttribute("VoterPortraitsConfigured") then
 local config=require(game.ReplicatedStorage.PaddlePanic.ModeConfig)
 for _,layoutName in {"Wide","Compact","ModeWide","ModeCompact"} do
  local mode=layoutName:sub(1,4)=="Mode"
  local columns=layoutName=="Wide" and 3 or layoutName=="ModeWide" and 2 or 1
  local count=mode and config.MaxModeCandidates or config.MaxMapCandidates
  vote:SetAttribute(layoutName.."Size",vote:GetAttribute(layoutName.."Size")+UDim2.fromOffset(0,math.ceil(count/columns)*42))
 end
 vote:SetAttribute("VoterPortraitsConfigured",true)
 vote.Size=vote:GetAttribute("WideSize")
end
return "Authored voter portrait rows configured"
