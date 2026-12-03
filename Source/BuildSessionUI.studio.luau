-- Edit-mode authoring only. All controls persist in StarterGui.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
assert(not game.StarterGui:FindFirstChild("SessionHUD"),"SessionHUD already authored")
local function make(class,parent,name,props)
 local v=Instance.new(class);v.Name=name
 for k,value in props or {} do v[k]=value end
 v.Parent=parent;return v
end
local navy=Color3.fromRGB(23,45,60)
local white=Color3.fromRGB(244,250,255)
local yellow=Color3.fromRGB(255,219,70)
local gui=make("ScreenGui",game.StarterGui,"SessionHUD",{ResetOnSpawn=false,DisplayOrder=8,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
local function panel(name,size,pos,anchor)
 local p=make("Frame",gui,name,{Size=size,Position=pos,AnchorPoint=anchor or Vector2.zero,BackgroundColor3=navy,BackgroundTransparency=.12,BorderSizePixel=0})
 make("UICorner",p,"Corner",{CornerRadius=UDim.new(0,12)})
 make("UIStroke",p,"Outline",{Color=white,Transparency=.4})
 make("UIScale",p,"ResponsiveScale",{Scale=1})
 return p
end
local function label(parent,name,text,x,y,w,h)
 return make("TextLabel",parent,name,{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,Font=Enum.Font.GothamBold,TextSize=14,TextColor3=white,TextWrapped=true})
end
local function button(parent,name,text,x,y,w,h)
 local b=make("TextButton",parent,name,{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=yellow,TextColor3=navy,Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
 make("UICorner",b,"Corner",{CornerRadius=UDim.new(0,8)})
 make("UIStroke",b,"Outline",{Color=white,Transparency=.25,Thickness=2})
 return b
end
local lobby=panel("Lobby",UDim2.fromOffset(360,250),UDim2.new(0,14,1,-14),Vector2.new(0,1))
label(lobby,"Server","SOLO SERVER",12,8,336,24)
button(lobby,"Solo","SOLO",12,38,160,32);button(lobby,"Duo","DUO",184,38,164,32)
label(lobby,"Party","No party",12,76,336,28)
button(lobby,"Create","CREATE PARTY",12,108,160,30);button(lobby,"Leave","LEAVE PARTY",184,108,164,30)
local target=make("TextBox",lobby,"Target",{Position=UDim2.fromOffset(12,146),Size=UDim2.fromOffset(208,32),PlaceholderText="Friend username / user ID",Text="",ClearTextOnFocus=false,TextSize=13,Font=Enum.Font.Gotham,TextColor3=white,BackgroundColor3=navy})
button(lobby,"Invite","INVITE",228,146,120,32)
button(lobby,"Next","SELECT PLAYER",12,186,160,30)
label(lobby,"Matching","Solo ready",180,184,168,36)
label(lobby,"Notice","",12,220,336,24).TextSize=11
local invite=panel("Invitation",UDim2.fromOffset(340,112),UDim2.new(.5,0,0,72),Vector2.new(.5,0));invite.Visible=false
label(invite,"Message","Party invitation",12,8,316,48)
button(invite,"Accept","ACCEPT",12,66,152,34);button(invite,"Decline","DECLINE",176,66,152,34)
local vote=panel("Vote",UDim2.fromOffset(620,300),UDim2.new(.5,0,.42,0),Vector2.new(.5,.5));vote.Visible=false
label(vote,"Title","CHOOSE GAME MODE",12,8,596,32)
for i=1,4 do
 local x=((i-1)%2)*300+12;local y=math.floor((i-1)/2)*116+48
 local b=button(vote,"Option"..i,"",x,y,296,108)
 make("ImageLabel",b,"Thumbnail",{Position=UDim2.fromOffset(8,8),Size=UDim2.fromOffset(84,84),BackgroundTransparency=1,Image="",Visible=false,ScaleType=Enum.ScaleType.Crop})
 local name=label(b,"Title","",8,8,280,24);name.TextColor3=navy
 local description=label(b,"Description","",8,34,280,42);description.TextColor3=navy;description.TextSize=12
 local count=label(b,"Count","0 votes",8,80,280,20);count.TextColor3=navy
end
local status=panel("Status",UDim2.fromOffset(330,52),UDim2.new(.5,0,0,86),Vector2.new(.5,0));status.Visible=false
status:SetAttribute("PreferredScale",.8)
label(status,"Mode","Classic",8,4,314,22)
label(status,"Team","",8,27,314,18).TextSize=12
-- Reuse an existing approved sound; no generated artwork/audio is introduced.
local sound=game.ServerStorage.PaddlePanicKayak.Hull:FindFirstChild("SyncSound")
if sound then local clone=sound:Clone();clone.Name="Feedback";clone.Parent=gui end
return "SessionHUD authored"
