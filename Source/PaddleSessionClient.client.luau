local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local player=Players.LocalPlayer
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local gui=player.PlayerGui:WaitForChild("SessionHUD")
local remote=shared:WaitForChild("SessionAction")
local lobby=gui.Lobby
local inputService=game:GetService("UserInputService")
local mobileLobbyScale=lobby:GetAttribute("MobileScale") or 0.85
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
gui.Dim.Activated:Connect(function(input)
 -- A second tap can land on the backdrop as the purchase button leaves the screen.
 if popup=="Shop" and (input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1) then
  local point=input.Position
  local origin,size=shop.AbsolutePosition,shop.AbsoluteSize
  if point.X>=origin.X and point.Y>=origin.Y and point.X<origin.X+size.X and point.Y<origin.Y+size.Y then return end
 end
 popup=nil
end)
inputService.InputBegan:Connect(function(input,processed) if not processed and input.KeyCode==Enum.KeyCode.Escape then popup=nil end end)
local function send(action,value) remote:FireServer(action,value) end
local tween=game:GetService("TweenService")
local function animate(o,scale)
 local effect=o:FindFirstChild("Motion") or Instance.new("UIScale")
 effect.Name="Motion";effect.Parent=o
 tween:Create(effect,TweenInfo.new(.14,Enum.EasingStyle.Quad),{Scale=scale}):Play()
end
local function wireButton(b)
 local base=b.Parent:FindFirstChild(b.Name.."Base")
 if base then
  local function sync()
   base.Visible=b.Visible
   base.BackgroundColor3=b.BackgroundColor3:Lerp(Color3.fromHex("243047"),.38)
  end
  sync()
  b:GetPropertyChangedSignal("Visible"):Connect(sync)
  b:GetPropertyChangedSignal("BackgroundColor3"):Connect(sync)
 end
 b.MouseEnter:Connect(function() if b.Interactable then animate(b,1.04) end end)
 b.MouseLeave:Connect(function() animate(b,1) end)
 local rest=b.Position
 b.MouseButton1Down:Connect(function() b.Position=rest+UDim2.fromOffset(0,2) end)
 local function reset() b.Position=rest end
 b.MouseButton1Up:Connect(reset)
 b.MouseLeave:Connect(reset)
end
for _,p in {server,party} do
 for _,o in p:GetDescendants() do if o:IsA("TextButton") then wireButton(o) end end
 p:GetPropertyChangedSignal("Visible"):Connect(function()
  if p.Visible then
   local effect=p:FindFirstChild("EntryMotion") or Instance.new("NumberValue",p)
   effect.Name="EntryMotion";effect.Value=.93
   tween:Create(effect,TweenInfo.new(.25,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Value=1}):Play()
  end
 end)
end
task.spawn(function()
 local ok,err=pcall(function()
  game:GetService("ContentProvider"):PreloadAsync({server.SoloCard.Illustration,server.DuoCard.Illustration})
 end)
 if not ok then warn("Server card illustration preload: "..tostring(err)) end
end)
local travelUntil=0
local function travel(target)
 if os.clock()<travelUntil or player:GetAttribute("Transferring") then return end
 local leader=player:GetAttribute("PartyLeader")
 if target==shared:GetAttribute("ServerType") or (leader and leader~=player.UserId) then return end
 travelUntil=os.clock()+1
 send("Switch",target)
end
server.Solo.Activated:Connect(function() travel("SOLO") end)
server.Duo.Activated:Connect(function() travel("DUO") end)
party.Travel.Activated:Connect(function() travel("DUO") end)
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
local function portrait(id)
 return "rbxthumb://type=AvatarBust&id="..id.."&w=180&h=180"
end
local rows={}
local function loadFriends()
 local ok,friends=pcall(function() return player:GetFriendsOnlineAsync(200) end)
 if not ok then
  localNotice="친구 목록을 불러오지 못했습니다.";noticeUntil=os.clock()+4
  return
 end
 for _,row in rows do row:Destroy() end
 table.clear(rows)
 for i,f in friends do
  local id=f.VisitorId
  local row=party.FriendTemplate.Row:Clone()
  row.LayoutOrder=i;row.Visible=true
  row.Avatar.Image=portrait(id);row.Nickname.Text=f.DisplayName or f.UserName
  local invite=row.Invite
  invite.Activated:Connect(function() send("Invite",id) end)
  wireButton(invite)
  row.Parent=party.Friends;rows[id]=row
 end
 if #friends==0 then localNotice="현재 온라인 친구가 없습니다.";noticeUntil=os.clock()+4 end
end
local fetching=false
local function refresh()
 if fetching then return end
 fetching=true;task.spawn(function() loadFriends();fetching=false end)
end
party:GetPropertyChangedSignal("Visible"):Connect(function() if party.Visible then refresh() end end)
party.Member.Add.Activated:Connect(function() refresh();party.Target:CaptureFocus() end)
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
local voteButtons={}
local panelStyles={
 River={Background=Color3.fromRGB(57,164,164),Accent=Color3.fromRGB(214,255,246),Text=Color3.fromRGB(18,52,62)},
 Chaos={Background=Color3.fromRGB(184,72,165),Accent=Color3.fromRGB(255,224,252),Text=Color3.fromRGB(64,20,62)},
 Disaster={Background=Color3.fromRGB(224,116,51),Accent=Color3.fromRGB(255,242,210),Text=Color3.fromRGB(74,35,16)},
 Escape={Background=Color3.fromRGB(205,68,72),Accent=Color3.fromRGB(255,230,205),Text=Color3.fromRGB(70,22,28)},
 Tropical={Background=Color3.fromRGB(52,170,131),Accent=Color3.fromRGB(224,255,220),Text=Color3.fromRGB(16,58,48)},
 Canyon={Background=Color3.fromRGB(190,112,54),Accent=Color3.fromRGB(255,235,194),Text=Color3.fromRGB(70,35,16)},
 Frozen={Background=Color3.fromRGB(78,153,204),Accent=Color3.fromRGB(226,249,255),Text=Color3.fromRGB(18,48,76)},
 City={Background=Color3.fromRGB(91,119,171),Accent=Color3.fromRGB(226,237,255),Text=Color3.fromRGB(25,37,73)},
 Pirate={Background=Color3.fromRGB(126,82,157),Accent=Color3.fromRGB(247,225,255),Text=Color3.fromRGB(48,24,68)},
 Storm={Background=Color3.fromRGB(67,91,147),Accent=Color3.fromRGB(221,234,255),Text=Color3.fromRGB(20,32,70)},
 Volcano={Background=Color3.fromRGB(194,65,48),Accent=Color3.fromRGB(255,225,190),Text=Color3.fromRGB(70,22,15)},
 Sewer={Background=Color3.fromRGB(88,139,96),Accent=Color3.fromRGB(227,255,213),Text=Color3.fromRGB(24,57,30)},
 Haunted={Background=Color3.fromRGB(112,78,153),Accent=Color3.fromRGB(239,225,255),Text=Color3.fromRGB(39,24,65)},
 Oasis={Background=Color3.fromRGB(217,165,68),Accent=Color3.fromRGB(255,247,209),Text=Color3.fromRGB(72,46,13)},
 Ocean={Background=Color3.fromRGB(40,133,180),Accent=Color3.fromRGB(218,249,255),Text=Color3.fromRGB(13,48,70)},
}
local function applyPanelStyle(button,styleName,selected)
 local style=panelStyles[styleName] or panelStyles.River
 button.BackgroundColor3=selected and Color3.fromRGB(255,212,71) or Color3.fromRGB(255,246,229)
 button.TextColor3=Color3.fromRGB(36,48,71)
 local outline=button:FindFirstChild("Outline")
 if outline and outline:IsA("UIStroke") then outline.Color=Color3.new(1,1,1);outline.Transparency=0;outline.Thickness=selected and 4 or 3 end
 for _,name in {"Title","Description","Count"} do
  local label=button:FindFirstChild(name)
  if label and label:IsA("TextLabel") then label.TextColor3=Color3.fromRGB(36,48,71) end
 end
 local check=button:FindFirstChild("Check")
 if check and check:IsA("GuiObject") then check.Visible=selected end
 local voteLabel=button:FindFirstChild("VoteLabel")
 if voteLabel and voteLabel:IsA("TextLabel") then voteLabel.BackgroundColor3=selected and Color3.fromRGB(255,212,71) or Color3.fromRGB(67,198,232) end
end
for i=1,6 do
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
 options=decode("VoteOptions");local counts=decode("VoteCounts")
 for i,b in voteButtons do
  local option=options[i]
  b.Visible=option~=nil
  if option then
   local selected=player:GetAttribute("VoteChoice")==option.Id
   b.Title.Text=option.Name
   b.Description.Text=option.Description
   b.Count.Text=(selected and "SELECTED · " or "")..tostring(counts[option.Id] or 0).." votes"
   applyPanelStyle(b,option.Style,selected)
   b.Thumbnail.Image=option.Thumbnail or "";b.Thumbnail.Visible=b.Thumbnail.Image~=""
   local voteLabel=b:FindFirstChild("VoteLabel")
   if voteLabel then voteLabel.Text=selected and "SELECTED" or "VOTE" end
  end
 end
end
shared:GetAttributeChangedSignal("VoteOptions"):Connect(votes)
shared:GetAttributeChangedSignal("VoteCounts"):Connect(votes)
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
 gui.Coins.Value.Text=tostring(player:GetAttribute("Coins") or "--")
 gui.Vote.Visible=voting
 local seconds=math.max(0,math.ceil((shared:GetAttribute("PhaseUntil") or 0)-workspace:GetServerTimeNow()))
 gui.Vote.Title.Text=phase=="ModeVote" and "MODE VOTE" or "MAP VOTE"
 local timerBadge=gui.Vote:FindFirstChild("TimerBadge")
 if timerBadge then
  timerBadge.Value.Text=tostring(seconds).."s"
  timerBadge.Value.TextColor3=seconds<=5 and Color3.fromRGB(240,82,82) or Color3.fromRGB(255,212,71)
  timerBadge.BackgroundColor3=seconds<=5 and Color3.fromRGB(36,48,71) or Color3.fromRGB(36,48,71)
 end
 local serverType=shared:GetAttribute("ServerType") or "SOLO"
 local leaderId=player:GetAttribute("PartyLeader")
 local member
 for _,p in Players:GetPlayers() do
  if leaderId and p.UserId~=leaderId and p:GetAttribute("PartyLeader")==leaderId then member=p;break end
 end
 local leader=(leaderId and Players:GetPlayerByUserId(leaderId)) or player
 party.Party.Text=member and "2/2" or "1/2"
 party.Leader.Avatar.Image=portrait(leader.UserId);party.Leader.Nickname.Text=leader.DisplayName
 party.Member.Add.Visible=not member
 party.Member.Role.Visible=member~=nil
 party.Member.Nickname.Text=member and member.DisplayName or ""
 local image=member and portrait(member.UserId) or ""
 if image~=party.Member.Avatar.Image then
  party.Member.Avatar.Image=image
  if member then animate(party.Member.Avatar,1.04);task.delay(.18,function() animate(party.Member.Avatar,1) end) end
 end
 local moving=player:GetAttribute("Transferring") or os.clock()<travelUntil
 local owner=not leaderId or leaderId==player.UserId
 for _,entry in {{server.Solo,"SOLO"},{server.Duo,"DUO"},{party.Travel,"DUO"}} do
  local b,target=entry[1],entry[2]
  local current=serverType==target
  b.Interactable=owner and not current and not moving
  b.Text=moving and "이동 중…" or current and (b==party.Travel and "현재 듀오 서버" or "현재 서버") or not owner and "파티장 대기" or b==party.Travel and "듀오 서버 이동" or "이동하기 ›"
  b.BackgroundColor3=current and Color3.fromHex("58D68D") or Color3.fromHex("FFD447")
 end
 local canInvite=owner and not member and not moving
 party.Invite.Interactable=canInvite
 for id,row in rows do
  local pending=(player:GetAttribute("InvitePending_"..id) or 0)>os.time()
  row.Invite.Interactable=canInvite and not pending
  local status=pending and "전송됨 · 대기" or "초대"
  if row.Invite.Text~=status then
   row.Invite.Text=status;row.Invite.TextSize=pending and 12 or 16
   animate(row.Avatar,1.04);task.delay(.16,function() if row.Parent then animate(row.Avatar,1) end end)
  end
 end
 for _,card in {server.SoloCard,server.DuoCard} do
  local current=(card==server.SoloCard and serverType=="SOLO") or (card==server.DuoCard and serverType=="DUO")
  card.Current.Visible=current
  card.Population.Text=current and ("접속 인원  "..#Players:GetPlayers().." / "..Players.MaxPlayers) or ""
 end
 party.Notice.Text=noticeUntil and os.clock()<noticeUntil and localNotice or player:GetAttribute("SessionNotice") or ""
 server.Notice.Text=party.Notice.Text
 party.Create.Visible=player:GetAttribute("PartyLeader")==nil
 party.Leave.Visible=player:GetAttribute("PartyLeader")~=nil
 server.Matching.Text=moving and "이동 중…" or serverType=="SOLO" and "솔로 레이스" or member and "파티 매칭" or "자동 파트너 매칭"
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
 if phase=="ModeVote" then layout="Mode"..layout else layout="Map"..layout end
 gui.Vote.Size=gui.Vote:GetAttribute(layout.."Size")
 for _,b in voteButtons do b.Size=b:GetAttribute(layout.."Size");b.Position=b:GetAttribute(layout.."Position") end
 gui.Vote.ResponsiveScale.Scale=math.min(gui.Vote:GetAttribute("PreferredScale"),(size.X-24)/gui.Vote.Size.X.Offset,(size.Y-90)/gui.Vote.Size.Y.Offset)
 shop.ResponsiveScale.Scale=math.min(1,(size.X-uiTheme.ViewportMargin)/shop.Size.X.Offset,(size.Y-uiTheme.ViewportMargin)/shop.Size.Y.Offset)
 gui.Coins.ResponsiveScale.Scale=math.min(1,(size.X-24)/400)
 server.ResponsiveScale.Scale=math.min(1,(size.X-24)/server.Size.X.Offset,(size.Y-24)/server.Size.Y.Offset)*(server:FindFirstChild("EntryMotion") and server.EntryMotion.Value or 1)
 party.ResponsiveScale.Scale=math.min(1,(size.X-24)/party.Size.X.Offset,(size.Y-24)/party.Size.Y.Offset)*(party:FindFirstChild("EntryMotion") and party.EntryMotion.Value or 1)
 local lobbyScale=inputService.PreferredInput==Enum.PreferredInput.Touch and mobileLobbyScale or 1
 lobby.ResponsiveScale.Scale=math.min(lobbyScale,(size.Y-108)/lobby.Size.Y.Offset)
 gui.Invitation.ResponsiveScale.Scale=math.min(1,(size.X-24)/340)
 gui.Status.ResponsiveScale.Scale=math.min(gui.Status:GetAttribute("PreferredScale"),(size.X-24)/330)
end)
