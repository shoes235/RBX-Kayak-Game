-- Edit-mode upgrade of the authored session cards.
assert(not game:GetService("RunService"):IsRunning())
local gui=game.StarterGui.SessionHUD
local party,server=gui.PartyPopup,gui.ServerPopup
assert(party.Member.Add and server.DuoCard and not party:FindFirstChild("FriendTemplate"))
local rgb=Color3.fromHex
local white,ink,blue=rgb("FFFFFF"),rgb("243047"),rgb("198FBF")
local function at(o,x,y,w,h)
 o.AnchorPoint=Vector2.zero
 o.Position=UDim2.fromOffset(x,y);o.Size=UDim2.fromOffset(w,h)
 return o
end
local function node(parent,class,name,x,y,w,h)
 local o=Instance.new(class);o.Name=name;o.BorderSizePixel=0
 at(o,x,y,w,h);o.Parent=parent;return o
end
local function round(o,r)
 local c=o:FindFirstChildOfClass("UICorner") or Instance.new("UICorner",o)
 c.CornerRadius=UDim.new(0,r)
end
local function label(parent,name,txt,x,y,w,h,size)
 local o=node(parent,"TextLabel",name,x,y,w,h);o.Text=txt;o.TextColor3=ink
 o.Font=gui.ShopPopup.Title.Font;o.TextSize=size;o.BackgroundTransparency=1
 return o
end
local function discard(o,name)
 local child=o:FindFirstChild(name);if child then child:Destroy() end
end
local function styleButton(b)
 discard(b,"StickerShadow");discard(b,"StickerScale")
 local stroke=b:FindFirstChildOfClass("UIStroke")
 if stroke then stroke.Thickness=2 end
 local w,h=b.Size.X.Offset,b.Size.Y.Offset
 local shade=node(b.Parent,"Frame",b.Name.."Base",0,0,w,h)
 shade.Position=b.Position+UDim2.fromOffset(0,4);shade.AnchorPoint=b.AnchorPoint
 shade.BackgroundColor3=b.BackgroundColor3:Lerp(ink,.38)
 shade.ZIndex=b.ZIndex;round(shade,12);b.ZIndex+=1
 shade.Visible=b.Visible
 local dots=node(b,"Frame","Dots",0,0,w,h);dots.Size=UDim2.fromScale(1,1);dots.BackgroundTransparency=1
 for row=1,2 do
  for i=1,math.floor((w-16)/12) do
   local d=node(dots,"Frame","Dot",6+i*12-row*3,h-14+row*4,row+1,row+1)
   d.BackgroundColor3=ink;d.BackgroundTransparency=.9-row*.025;round(d,3)
  end
 end
 b.AutoButtonColor=false
end
for _,p in {party,server} do
 p.Size=UDim2.fromOffset(680,p==party and 482 or 418)
 p.Halftone.Size=UDim2.fromScale(1,1)
 for _,d in p.Halftone:GetChildren() do
  d.Position=UDim2.new(d.Position.X.Offset/600,0,1,d.Position.Y.Offset-(p==party and 492 or 382))
 end
 for _,n in (p==party and {"LeaderShadow","MemberShadow"} or {"SoloCardShadow","DuoCardShadow"}) do discard(p,n) end
 discard(p.Title,"Outline");p.Title.BackgroundTransparency=1;p.Title.Font=gui.ShopPopup.Title.Font
 p.Title.TextColor3=white;p.Title.TextSize=39;at(p.Title,116,7,448,53)
 p.Close.Text="×";p.Close.TextColor3=white;p.Close.TextSize=36;p.Close.Font=Enum.Font.GothamBlack
 at(p.Close,615,13,46,39)
end
at(party.Party,395,20,56,27);party.Party.TextColor3=white
party.Party.TextSize=16;party.Party.BackgroundColor3=blue;party.Party.BackgroundTransparency=0;round(party.Party,14)
discard(party.Party,"Outline")
for i,c in {party.Leader,party.Member} do
 at(c,18+(i-1)*332,69,312,126)
 at(c.Avatar,10,7,115,112);c.Avatar.ScaleType=Enum.ScaleType.Fit
 at(c.Nickname,134,59,168,44);c.Nickname.TextXAlignment=Enum.TextXAlignment.Left
 at(c.Role,134,26,132,27);c.Role.TextSize=15;c.Role.BackgroundTransparency=0;c.Role.BackgroundColor3=rgb("FFE5A4");round(c.Role,12)
end
party.Leader.Role.Text="      파티장"
local crown=node(party.Leader.Role,"Frame","Crown",16,5,24,17);crown.BackgroundTransparency=1
for i,h in {9,13,9} do
 local p=node(crown,"Frame","Point"..i,2+(i-1)*7,13-h,6,h);p.BackgroundColor3=rgb("E99B00");round(p,2)
end
local band=node(crown,"Frame","Band",2,10,20,5);band.BackgroundColor3=rgb("FFC400");round(band,2)
at(party.Member.Add,6,5,300,114);party.Member.Add.Text="";party.Member.Add.BackgroundTransparency=1
local plus=label(party.Member.Add,"Plus","+",0,0,300,68,60);plus.TextColor3=blue
label(party.Member.Add,"Caption","친구 초대",0,68,300,34,22)
at(party.FriendsHeading,18,203,122,28)
at(party.Friends,18,236,644,98)
at(party.Target,50,345,295,34);party.Target.BackgroundColor3=rgb("FFF6E5");party.Target.TextColor3=ink
party.Target.PlaceholderColor3=rgb("59647A");round(party.Target,8)
local lens=node(party,"Frame","SearchLens",22,352,13,13);lens.BackgroundTransparency=1;round(lens,7)
local line=Instance.new("UIStroke",lens);line.Color=ink;line.Thickness=2
local handle=node(party,"Frame","SearchHandle",33,365,8,3);handle.Rotation=45;handle.BackgroundColor3=ink;round(handle,2)
at(party.Invite,353,345,86,34);at(party.Next,449,345,213,34)
party.Next.TextSize=16;party.Invite.TextSize=16
at(party.Notice,18,386,644,26);party.Notice.TextSize=14
at(party.Travel,18,419,367,44);at(party.Leave,401,419,261,44);at(party.Create,401,419,261,44)
for i,c in {server.SoloCard,server.DuoCard} do
 local x=18+(i-1)*332
 at(c,x,71,312,303);at(c.Heading,14,12,284,35)
 c.Heading.TextColor3=i==1 and rgb("AE5310") or rgb("0872AB")
 at(c.Description,8,51,296,30);at(c.Illustration,4,84,304,127)
 local info=label(c,"Population","",10,214,292,24,16);info.TextColor3=ink
 local badge=label(c,"Current","✓",270,12,30,30,21);badge.BackgroundTransparency=0;badge.BackgroundColor3=rgb("58D68D");round(badge,15);badge.Visible=false
 at(server[i==1 and "Solo" or "Duo"],x+20,320,272,42)
end
server.Server.Visible=false;server.Matching.Visible=false
at(server.Notice,18,380,644,32);server.Notice.TextSize=15
for _,b in {party.Close,party.Invite,party.Next,party.Travel,party.Leave,party.Create,server.Close,server.Solo,server.Duo} do styleButton(b) end
local folder=Instance.new("Folder",party);folder.Name="FriendTemplate"
local row=node(folder,"Frame","Row",0,0,630,46);row.Size=UDim2.new(1,-10,0,46);row.BackgroundColor3=rgb("FFF0D8");round(row,9)
local icon=node(row,"ImageLabel","Avatar",6,3,40,40);icon.BackgroundColor3=white;round(icon,9)
local name=label(row,"Nickname","",56,2,410,22,17);name.TextXAlignment=Enum.TextXAlignment.Left
local dot=node(row,"Frame","OnlineDot",57,31,7,7);dot.BackgroundColor3=rgb("35A76C");round(dot,4)
local state=label(row,"State","온라인",69,24,110,19,14);state.TextXAlignment=Enum.TextXAlignment.Left
local invite=party.Invite:Clone();invite.Parent=row;invite.Position=UDim2.new(1,-101,0,4)
local base=party.InviteBase:Clone();base.Parent=row;base.Position=invite.Position+UDim2.fromOffset(0,4)
row.Visible=false
party.Friends.UIListLayout.Padding=UDim.new(0,3)
return "Session polish installed"
