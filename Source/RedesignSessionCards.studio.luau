-- Run in Edit mode after the shop and session popups have been authored.
assert(not game:GetService("RunService"):IsRunning())
local gui = game.StarterGui.SessionHUD
local server, party = gui.ServerPopup, gui.PartyPopup
assert(not server:FindFirstChild("SoloCard"), "Session cards already installed")
local color = Color3.fromHex
local ink, cyan, cream = color("243047"), color("43C6E8"), color("FFF6E5")
local yellow, red = color("FFD447"), color("F05252")
local function box(o,x,y,w,h)
 o.AnchorPoint = Vector2.zero
 o.Position = UDim2.fromOffset(x,y)
 o.Size = UDim2.fromOffset(w,h)
 return o
end
local function make(parent,class,name,x,y,w,h)
 local o=Instance.new(class)
 o.Name=name
 o.BorderSizePixel=0
 box(o,x,y,w,h)
 o.Parent=parent
 return o
end
local function paint(o,fill,radius)
 o.BackgroundColor3=fill
 o.BackgroundTransparency=0
 local corner=o:FindFirstChildOfClass("UICorner") or Instance.new("UICorner",o)
 corner.CornerRadius=UDim.new(0,radius)
 local stroke=o:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke",o)
 stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 stroke.Color=Color3.new(1,1,1)
 stroke.Thickness=3
 stroke.Transparency=0
 stroke.Enabled=true
end
local function lettering(o,value,size)
 o.Text=value
 o.Font=Enum.Font.GothamBold
 o.TextColor3=ink
 o.TextSize=size
 o.TextScaled=false
 o.TextWrapped=true
 o.TextStrokeTransparency=1
end
local function label(p,name,value,x,y,w,h,size)
 local o=make(p,"TextLabel",name,x,y,w,h)
 o.BackgroundTransparency=1
 lettering(o,value,size)
 return o
end
local function surface(p,name,x,y,w,h)
 local shadow=make(p,"Frame",name.."Shadow",x,y+5,w,h)
 paint(shadow,color("2DAFD6"),18)
 local card=make(p,"Frame",name,x,y,w,h)
 paint(card,cream,18)
 return card
end
local function button(o,value,x,y,w,h,fill)
 box(o,x,y,w,h)
 paint(o,fill,12)
 lettering(o,value,21)
 o.ZIndex=3
end
local function panel(p,title,h)
 p.Size=UDim2.fromOffset(600,h)
 paint(p,cyan,22)
 local dots=make(p,"Frame","Halftone",0,0,600,h)
 dots.BackgroundTransparency=1
 for row=1,5 do
  for col=1,23 do
   local d=make(dots,"Frame","Dot",col*25-14+(row%2)*6,h-115+row*20,row*2,row*2)
   d.BackgroundColor3=color("198FBF")
   d.BackgroundTransparency=.45
   Instance.new("UICorner",d).CornerRadius=UDim.new(1,0)
  end
 end
 local t=p:FindFirstChild("Title") or label(p,"Title",title,75,8,450,54,34)
 box(t,75,8,450,54)
 lettering(t,title,34)
 t.BackgroundTransparency=1
 t.ZIndex=3
 button(p.Close,"×",544,14,40,40,red)
end
panel(server,"서버 선택",382)
panel(party,"파티",492)
gui.Dim.BackgroundTransparency=.63
for i,name in {"Solo","Duo"} do
 local x=15+(i-1)*288
 local c=surface(server,name.."Card",x,74,280,248)
 label(c,"Heading",i==1 and "솔로" or "듀오",6,8,268,38,30)
 label(c,"Description",i==1 and "혼자서 즐기는 카약 레이스!" or "친구와 함께 달리는 2인 협동 레이스!",8,48,264,32,16)
 local art=make(c,"ImageLabel","Illustration",8,85,264,105)
 art.BackgroundTransparency=1
 art.ScaleType=Enum.ScaleType.Fit
 art.Image=i==1 and "rbxassetid://107587812104794" or "rbxassetid://113880738670021"
 button(server[name],"이동하기 ›",x+28,270,224,44,yellow)
end
box(server.Server,16,330,140,40)
box(server.Matching,156,330,176,40)
box(server.Notice,332,330,250,40)
for _,o in {server.Server,server.Matching,server.Notice} do o.BackgroundTransparency=1;o.TextColor3=ink end
for i,name in {"Leader","Member"} do
 local c=surface(party,name,16+(i-1)*288,66,278,132)
 local avatar=make(c,"ImageLabel","Avatar",6,3,126,125)
 avatar.BackgroundTransparency=1
 avatar.ScaleType=Enum.ScaleType.Fit
 label(c,"Role",i==1 and "👑 파티장" or "파티원",131,26,140,30,18)
 label(c,"Nickname","",128,60,144,55,22)
end
local plus=make(party.Member,"TextButton","Add",7,7,264,118)
plus.BackgroundTransparency=1
lettering(plus,"＋\n친구 초대",30)
box(party.Party,18,16,60,34)
party.Party.BackgroundTransparency=1
label(party,"FriendsHeading","친구 목록",18,207,116,30,21)
local list=make(party,"ScrollingFrame","Friends",18,242,564,95)
paint(list,cream,12)
list.AutomaticCanvasSize=Enum.AutomaticSize.Y
list.CanvasSize=UDim2.new()
list.ScrollBarThickness=6
Instance.new("UIListLayout",list).SortOrder=Enum.SortOrder.LayoutOrder
box(party.Target,18,347,238,37)
party.Target.PlaceholderText="사용자 이름 또는 ID"
button(party.Invite,"초대",268,347,88,37,color("58D68D"))
button(party.Next,"플레이어 선택",369,347,213,37,color("FF8243"))
box(party.Notice,18,389,564,32)
party.Notice.BackgroundTransparency=1
party.Notice.TextColor3=ink
local duo=party.Leave:Clone()
duo.Name="Travel"
duo.Parent=party
button(duo,"듀오 서버 이동",18,431,326,46,yellow)
button(party.Leave,"파티 나가기",358,431,224,46,red)
button(party.Create,"파티 만들기",358,431,224,46,color("58D68D"))
return "Session cards installed"
