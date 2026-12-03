local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local player=Players.LocalPlayer
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local gui=player.PlayerGui:WaitForChild("SessionHUD")
local remote=shared:WaitForChild("SessionAction")
local lobby=gui.Lobby
local server=gui.ServerPopup
local party=gui.PartyPopup
local shop=gui.ShopPopup
local uiTheme=require(shared:WaitForChild("UITheme"))
local popup
local localNotice,noticeUntil
lobby.ShopButton.Activated:Connect(function() if popup=="Shop" then popup=nil else popup="Shop" end end)
shop.Close.Activated:Connect(function() popup=nil end)
lobby.ServerButton.Activated:Connect(function() if popup=="Server" then popup=nil else popup="Server" end end)
lobby.PartyButton.Activated:Connect(function() if popup=="Party" then popup=nil else popup="Party" end end)
server.Close.Activated:Connect(function() popup=nil end)
party.Close.Activated:Connect(function() popup=nil end)
gui.Dim.Activated:Connect(function() popup=nil end)
game:GetService("UserInputService").InputBegan:Connect(function(input,processed) if not processed and input.KeyCode==Enum.KeyCode.Escape then popup=nil end end)
local function send(action,value) remote:FireServer(action,value) end
server.Solo.Activated:Connect(function() send("Switch","SOLO") end)
server.Duo.Activated:Connect(function() send("Switch","DUO") end)
party.Create.Activated:Connect(function() send("Create") end)
party.Leave.Activated:Connect(function() send("Leave") end)
party.Invite.Activated:Connect(function()
 local input=party.Target.Text
 local id=tonumber(input)
 if not id then
  local ok,result=pcall(function() return Players:GetUserIdFromNameAsync(input) end)
  if not ok then localNotice="Username not found";noticeUntil=os.clock()+3;return end
  id=result
 end
 send("Invite",id)
end)
local selection=0
party.Next.Activated:Connect(function()
 local list={}
 for _,p in Players:GetPlayers() do if p~=player then table.insert(list,p) end end
 if #list==0 then party.Target:CaptureFocus();return end
 selection=selection%#list+1;party.Target.Text=tostring(list[selection].UserId)
 localNotice=list[selection].DisplayName;noticeUntil=os.clock()+3
end)
gui.Invitation.Accept.Activated:Connect(function() send("Accept") end)
gui.Invitation.Decline.Activated:Connect(function() send("Decline") end)
local options={}
local modeConfig=require(shared:WaitForChild("ModeConfig"))
local votePortraits=require(shared:WaitForChild("VotePortraits"))
local voteButtons={}
for i=1,math.max(modeConfig.MaxModeCandidates,modeConfig.MaxMapCandidates) do
 local button=gui.Vote:WaitForChild("Option"..i,10)
 assert(button,"Missing authored vote button Option"..i)
 voteButtons[i]=button
 button.Activated:Connect(function() if options[i] then send("Vote",options[i].Id) end end)
end
local function decode(attribute)
 local ok,value=pcall(Http.JSONDecode,Http,shared:GetAttribute(attribute) or "{}")
 return ok and value or {}
end
local function votes()
 options=decode("VoteOptions");local counts=decode("VoteCounts");local voters=decode("VoteVoters")
 for i,b in voteButtons do
  local option=options[i]
  b.Visible=option~=nil
  votePortraits.update(b,option and voters[option.Id] or {})
  if option then
   b.Title.Text=option.Name
   b.Description.Text=option.Description
   b.Count.Text=(player:GetAttribute("VoteChoice")==option.Id and "SELECTED · " or "")..tostring(counts[option.Id] or 0).." votes"
   b.Thumbnail.Image=option.Thumbnail or "";b.Thumbnail.Visible=b.Thumbnail.Image~=""
  end
 end
end
shared:GetAttributeChangedSignal("VoteOptions"):Connect(votes)
shared:GetAttributeChangedSignal("VoteCounts"):Connect(votes)
shared:GetAttributeChangedSignal("VoteVoters"):Connect(votes)
player:GetAttributeChangedSignal("VoteChoice"):Connect(votes)
votes()
local lastHazard,lastItem
local nextUpdate=0
game:GetService("RunService").Heartbeat:Connect(function()
 if os.clock()<nextUpdate then return end
 nextUpdate=os.clock()+.1
 local phase=shared:GetAttribute("Phase")
 local inLobby=phase=="WaitingForPlayers" or phase=="Intermission" or phase=="ModeVote" or phase=="MapVote"
 local voting=phase=="ModeVote" or phase=="MapVote"
 lobby.Visible=inLobby and not voting
 if not inLobby or voting then popup=nil end
 server.Visible=popup=="Server"
 party.Visible=popup=="Party"
 shop.Visible=popup=="Shop"
 gui.Coins.Value.Text="COINS  "..tostring(player:GetAttribute("Coins") or "--")
 gui.Vote.Visible=voting
 local seconds=math.max(0,math.ceil((shared:GetAttribute("PhaseUntil") or 0)-workspace:GetServerTimeNow()))
 gui.Vote.Title.Text=(phase=="ModeVote" and "CHOOSE GAME MODE" or "CHOOSE MAP").." · "..seconds.."s"
 local serverType=shared:GetAttribute("ServerType") or "SOLO"
 server.Server.Text=serverType.." SERVER"
 party.Party.Text=player:GetAttribute("PartyMembers") or "No party"
 party.Notice.Text=noticeUntil and os.clock()<noticeUntil and localNotice or player:GetAttribute("SessionNotice") or ""
 server.Notice.Text=party.Notice.Text
 party.Create.Visible=player:GetAttribute("PartyLeader")==nil
 party.Leave.Visible=player:GetAttribute("PartyLeader")~=nil
 server.Matching.Text=player:GetAttribute("Transferring") and "Moving..." or serverType=="SOLO" and "Solo ready" or player:GetAttribute("PartyMembers") and "Waiting with party" or "Auto matching · odd player waits"
 gui.Invitation.Visible=inLobby and player:GetAttribute("InviteFrom")~=nil and (player:GetAttribute("InviteExpires") or 0)>os.time()
 gui.Dim.Visible=server.Visible or party.Visible or shop.Visible or gui.Invitation.Visible
 gui.Invitation.Message.Text=(player:GetAttribute("InviteName") or "Friend").." invited you to a party"
 gui.Status.Visible=false
 gui.Status.Mode.Text=serverType.." · "..(shared:GetAttribute("GameMode") or "Classic")..(shared:GetAttribute("Modifier") and " + "..shared:GetAttribute("Modifier") or "")
 local boat=workspace.PaddlePanic.Kayaks:FindFirstChild(player:GetAttribute("Boat") or "")
 gui.Status.Team.Text=serverType=="DUO" and boat and (boat:GetAttribute("TeamNames") or "") or ""
 local hazard=shared:GetAttribute("DisasterAt")
 local item=boat and boat:GetAttribute("ItemUsedAt")
 if (hazard and hazard~=lastHazard) or (item and item~=lastItem) then
  if gui:FindFirstChild("Feedback") then gui.Feedback:Play() end
 end
 lastHazard=hazard;lastItem=item
 if item and workspace:GetServerTimeNow()-item<1.5 then gui.Status.Team.Text="USED: "..(boat:GetAttribute("ItemUsed") or "") end
 local size=gui.AbsoluteSize
 local layout=size.X<600 and size.Y>size.X and "Compact" or "Wide"
 if phase=="ModeVote" then layout="Mode"..layout end
 gui.Vote.Size=gui.Vote:GetAttribute(layout.."Size")
 for _,b in voteButtons do b.Size=b:GetAttribute(layout.."Size");b.Position=b:GetAttribute(layout.."Position") end
 gui.Vote.ResponsiveScale.Scale=math.min(gui.Vote:GetAttribute("PreferredScale"),(size.X-24)/gui.Vote.Size.X.Offset,(size.Y-90)/gui.Vote.Size.Y.Offset)
 shop.ResponsiveScale.Scale=math.min(1,(size.X-uiTheme.ViewportMargin)/shop.Size.X.Offset,(size.Y-uiTheme.ViewportMargin)/shop.Size.Y.Offset)
 gui.Coins.ResponsiveScale.Scale=math.min(1,(size.X-24)/400)
 server.ResponsiveScale.Scale=math.min(1,(size.X-24)/400,(size.Y-24)/230)
 party.ResponsiveScale.Scale=math.min(1,(size.X-24)/400,(size.Y-24)/300)
 lobby.ResponsiveScale.Scale=math.min(1,(size.Y-100)/164)
 gui.Invitation.ResponsiveScale.Scale=math.min(1,(size.X-24)/340)
 gui.Status.ResponsiveScale.Scale=math.min(gui.Status:GetAttribute("PreferredScale"),(size.X-24)/330)
end)
