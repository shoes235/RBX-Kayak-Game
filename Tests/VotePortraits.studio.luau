-- Detached fixtures: does not change live vote state or start Play Mode.
local Http=game:GetService("HttpService")
local votingSource=game.ServerScriptService.PaddleVoting:Clone()
local portraitSource=game.ReplicatedStorage.PaddlePanic.VotePortraits:Clone()
local state=Instance.new("Folder")
local button=game.StarterGui.SessionHUD.Vote.Option1:Clone()
local ok,result=pcall(function()
 local Voting=require(votingSource)
 local Portraits=require(portraitSource)
 local config={Modes={{Id="Classic"},{Id="Chaos"}},MaxModeCandidates=2}
 local voting=Voting.new(state,config,nil)
 function voting:maps() return {true} end
 local function player(id) return {UserId=id,SetAttribute=function() end} end
 local alice,bob=player(101),player(202)
 local function voters() return Http:JSONDecode(state:GetAttribute("VoteVoters")) end
 local function count(id) return Http:JSONDecode(state:GetAttribute("VoteCounts"))[id] end
 local function shown()
  local n=0
  for _,child in button.Voters:GetChildren() do if child:IsA("ImageLabel") and child.Visible then n+=1 end end
  return n
 end
 voting:begin("ModeVote")
 assert(#voters().Classic==0 and #voters().Chaos==0)
 assert(voting:cast(alice,"Classic") and voting:cast(bob,"Classic"))
 assert(count("Classic")==2 and #voters().Classic==2)
 Portraits.update(button,voters().Classic)
 assert(shown()==2 and button.Voters.User_101.Image=="rbxthumb://type=AvatarHeadShot&id=101&w=150&h=150")
 local existing=button.Voters.User_101
 Portraits.update(button,voters().Classic)
 assert(shown()==2 and button.Voters.User_101==existing)
 voting:cast(alice,"Chaos")
 assert(count("Classic")==1 and voters().Chaos[1]==101)
 Portraits.update(button,voters().Classic)
 assert(shown()==1 and not button.Voters:FindFirstChild("User_101"))
 assert(not voting:cast(alice,"Invalid"))
 voting:remove(bob)
 assert(count("Classic")==0 and #voters().Classic==0)
 Portraits.update(button,voters().Classic)
 assert(shown()==0)
 voting:begin("ModeVote")
 assert(#voters().Classic==0 and #voters().Chaos==0)
 local many={}
 for i=1,30 do table.insert(many,i) end
 Portraits.update(button,many)
 assert(shown()==30 and button.Voters.AutomaticCanvasSize==Enum.AutomaticSize.X)
 Portraits.update(button,{})
 assert(shown()==0 and not button.Voters.AvatarTemplate.Visible)
 for _,card in game.StarterGui.SessionHUD.Vote:GetChildren() do
  if card:IsA("TextButton") and card.Name:match("^Option%d+$") then
   assert(card.Voters.AvatarTemplate and card.Voters.UIListLayout)
   for _,layout in {"Wide","Compact","ModeWide","ModeCompact"} do
    assert(card.Voters.Position.Y.Offset+card.Voters.Size.Y.Offset<=card:GetAttribute(layout.."Size").Y.Offset)
   end
  end
 end
 return "PASS: initial state, two voters, repeat update, recast, invalid choice, departure, reset, 30 portraits, authored layout bounds"
end)
button:Destroy();state:Destroy();votingSource:Destroy();portraitSource:Destroy()
assert(ok,result)
return result
