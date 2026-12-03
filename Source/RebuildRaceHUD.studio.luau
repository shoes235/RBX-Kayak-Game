-- One-time Edit-mode migration. Existing input buttons and lobby/spectator objects are retained.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local sg=game.StarterGui
local hud,race=sg.PaddleHUD,sg.RaceHUD
assert(not race:GetAttribute("SketchLayout"),"Sketch layout already applied")
local backup=Instance.new("Folder");backup.Name="BeforeSketchHUD";backup.Parent=game.ServerStorage
hud:Clone().Parent=backup;race:Clone().Parent=backup
local yellow=Color3.fromRGB(255,219,70)
local white=Color3.fromRGB(244,250,255)
local navy=Color3.fromRGB(23,45,60)
local function make(class,parent,name,props)
 local o=Instance.new(class);o.Name=name
 for k,v in props or {} do o[k]=v end
 o.Parent=parent;return o
end
local function corner(o,r)
 local c=o:FindFirstChildOfClass("UICorner") or make("UICorner",o,"Corner")
 c.CornerRadius=UDim.new(0,r or 12)
end
local function outline(o)
 local s=o:FindFirstChildOfClass("UIStroke") or make("UIStroke",o,"Outline")
 s.Color=white;s.Thickness=2;s.Transparency=.15;s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
end
local function frame(parent,name,x,y,w,h)
 local o=make("Frame",parent,name,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=navy,BackgroundTransparency=.18,BorderSizePixel=0})
 corner(o);return o
end
local function label(parent,name,text,x,y,w,h,size)
 return make("TextLabel",parent,name,{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,TextColor3=white,Font=Enum.Font.GothamBold,TextSize=size or 14,TextTruncate=Enum.TextTruncate.AtEnd})
end
race.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
local panel=race.Panel
panel.Size=UDim2.fromOffset(240,390);panel.Position=UDim2.new(1,-14,0,14)
panel.BackgroundTransparency=1;panel.Outline.Enabled=false
panel.MapName.Position=UDim2.fromOffset(12,7);panel.MapName.Size=UDim2.fromOffset(216,20)
panel.MapName.TextSize=13;panel.MapName.ZIndex=4
panel.Map.Position=UDim2.fromOffset(0,0);panel.Map.Size=UDim2.fromOffset(240,178)
panel.Map.BackgroundColor3=navy;panel.Map.BackgroundTransparency=.18
panel.Map.ClipsDescendants=true
-- Map title is outside the plotting area; its label overlays the card header.
panel.Map.Position=UDim2.fromOffset(10,30);panel.Map.Size=UDim2.fromOffset(220,140)
local mapCard=frame(panel,"MapCard",0,0,240,182);mapCard.ZIndex=0
panel.Info.Visible=false;panel.Timer.Visible=false
local ranking=frame(panel,"Ranking",0,192,240,198)
label(ranking,"Title","RANKING",12,7,216,20,13).TextXAlignment=Enum.TextXAlignment.Left
local list=make("ScrollingFrame",ranking,"List",{Position=UDim2.fromOffset(8,32),Size=UDim2.fromOffset(224,130),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollBarThickness=3,ScrollBarImageColor3=yellow,ScrollingDirection=Enum.ScrollingDirection.Y})
local own=label(ranking,"Own","",12,166,216,24,12);own.TextColor3=yellow;own.TextXAlignment=Enum.TextXAlignment.Left
local row=frame(race.Templates,"RankRow",0,0,220,26);row.Visible=false;row.BackgroundTransparency=1
corner(row,6)
label(row,"Place","1",5,0,26,26,15).TextColor3=yellow
label(row,"Team","My Team",34,0,126,26,13).TextXAlignment=Enum.TextXAlignment.Left
label(row,"Status","",160,0,54,26,10)
make("UIScale",row,"Pulse",{Scale=1})
local timer=frame(race,"Timer",0,14,156,64);timer.AnchorPoint=Vector2.new(.5,0);timer.Position=UDim2.new(.5,0,0,14);outline(timer)
label(timer,"Title","TIME LEFT",0,5,156,18,11)
label(timer,"Value","05:00",0,22,156,36,27)
make("UIScale",timer,"ResponsiveScale",{Scale=1})
timer:SetAttribute("NormalColor",white);timer:SetAttribute("UrgentColor",Color3.fromRGB(255,111,84))
local slot=frame(hud,"ItemSlot",14,14,90,90);outline(slot)
make("UIScale",slot,"ResponsiveScale",{Scale=1})
label(slot,"NameLabel","EMPTY",4,66,82,20,11)
local icons=make("Folder",slot,"Icons")
for _,id in {"Rocket","WaterShield","WaterBomb","Banana","RepairKit"} do
 local icon=make("Frame",icons,id,{Position=UDim2.fromOffset(23,12),Size=UDim2.fromOffset(44,48),BackgroundTransparency=1,Visible=false})
 local function piece(name,x,y,w,h,rotation,round)
  local p=make("Frame",icon,name,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),Rotation=rotation or 0,BackgroundColor3=yellow,BorderSizePixel=0})
  if round then corner(p,round) end
  return p
 end
 if id=="Rocket" then piece("Body",16,10,12,28,0,6);piece("FinL",8,25,9,14,25,3);piece("FinR",27,25,9,14,-25,3);piece("Flame",19,40,6,8,0,3)
 elseif id=="WaterShield" then piece("Shield",8,5,28,30,0,9);piece("Tip",15,24,14,14,45,2)
 elseif id=="WaterBomb" then piece("Bomb",7,15,30,30,0,15);piece("Fuse",24,4,4,14,30,2)
 elseif id=="Banana" then piece("Fruit",8,6,25,37,-25,12);local cut=piece("Inset",5,2,19,32,-25,10);cut.BackgroundColor3=navy
 else piece("Horizontal",5,18,34,12,0,2);piece("Vertical",16,7,12,34,0,2) end
end
local item=hud.Item
item.AnchorPoint=Vector2.zero;item.Position=UDim2.fromOffset(14,112);item.Size=UDim2.fromOffset(90,52)
item.Text="USE [F]";item.TextSize=12;item.TextScaled=false;item.BackgroundColor3=navy;corner(item,8)
make("UIScale",item,"ResponsiveScale",{Scale=1})
for i,name in {"Left","Right"} do
 local b=hud[name];b.AnchorPoint=Vector2.new(.5,1);b.Position=UDim2.new(.5,i==1 and -42 or 42,1,-18)
 b.Size=UDim2.fromOffset(72,54);b.Text=name=="Left" and "A" or "D";b.TextSize=30;b.TextScaled=false
 b.BackgroundColor3=navy;corner(b,12);outline(b)
 b:SetAttribute("IdleColor",navy);b:SetAttribute("ActiveColor",yellow)
 make("UIScale",b,"ResponsiveScale",{Scale=1})
end
hud.Paddles.Position=UDim2.new(.5,0,1,-78);hud.Paddles.AnchorPoint=Vector2.new(.5,1);hud.Paddles.Size=UDim2.fromOffset(220,20);hud.Paddles.TextSize=11;hud.Paddles.TextScaled=false
hud.Stats.Position=UDim2.new(.5,0,1,-104);hud.Stats.AnchorPoint=Vector2.new(.5,1);hud.Stats.Size=UDim2.new(.45,0,0,28)
hud.Race.Visible=false
hud.Warning.Position=UDim2.new(.5,0,0,87);hud.Warning.Size=UDim2.new(.4,0,0,26)
local speed=frame(race,"Speed",0,0,44,146);speed.BackgroundTransparency=1
label(speed,"Title","SPEED",-4,0,52,18,10)
local track=frame(speed,"Track",12,22,20,102);outline(track);corner(track,8)
local fill=frame(track,"Fill",3,0,14,0);fill.AnchorPoint=Vector2.new(0,1);fill.Position=UDim2.new(0,3,1,-3);fill.BackgroundColor3=yellow;fill.BackgroundTransparency=0;corner(fill,5)
label(speed,"Value","0",0,127,44,18,12).TextColor3=yellow
make("UIScale",speed,"ResponsiveScale",{Scale=1})
-- Replace unsupported font glyphs with persistent editable UI primitives.
local marker=race.Templates.TeamMarker
marker:SetAttribute("OwnColor",yellow);marker:SetAttribute("LeaderColor",white)
marker.Arrow.Text="";marker.Crown.Text="";marker.Crown.Visible=false
for _,s in {{"Shaft",8,7,3,11,0},{"LeftWing",5,5,3,9,45},{"RightWing",11,5,3,9,-45}} do
 make("Frame",marker.Arrow,s[1],{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(s[2],s[3]),Size=UDim2.fromOffset(s[4],s[5]),Rotation=s[6],BorderSizePixel=0,BackgroundColor3=white,ZIndex=6})
end
local rank=label(marker,"Place","1",18,-1,35,18,12);rank.TextXAlignment=Enum.TextXAlignment.Left;rank.ZIndex=7
rank.TextStrokeTransparency=.3;rank.TextStrokeColor3=navy
local start=race.Templates.Start;start.Text=""
make("Frame",start,"Pole",{Position=UDim2.fromOffset(4,2),Size=UDim2.fromOffset(2,17),BackgroundColor3=white,BorderSizePixel=0,ZIndex=4})
make("Frame",start,"Flag",{Position=UDim2.fromOffset(6,2),Size=UDim2.fromOffset(10,8),BackgroundColor3=yellow,BorderSizePixel=0,ZIndex=4})
race.Templates.RouteSegment.BackgroundColor3=Color3.fromRGB(130,178,199)
race.Templates.RouteSegment.Size=UDim2.fromOffset(1,6)
for _,object in {panel,mapCard,panel.Map,ranking,list,own} do
 object:SetAttribute("FullSize",object.Size);object:SetAttribute("FullPosition",object.Position)
end
panel:SetAttribute("CompactSize",UDim2.fromOffset(240,280))
panel:SetAttribute("PortraitPosition",UDim2.new(1,-14,0,92))
mapCard:SetAttribute("CompactSize",UDim2.fromOffset(240,132))
panel.Map:SetAttribute("CompactSize",UDim2.fromOffset(220,92))
ranking:SetAttribute("CompactPosition",UDim2.fromOffset(0,140));ranking:SetAttribute("CompactSize",UDim2.fromOffset(240,140))
list:SetAttribute("CompactSize",UDim2.fromOffset(224,78));own:SetAttribute("CompactPosition",UDim2.fromOffset(12,112))
for _,button in {hud.Left,hud.Right,hud.Item} do
 button:SetAttribute("PCPosition",button.Position);button:SetAttribute("PCAnchor",button.AnchorPoint)
 button:SetAttribute("PCSize",button.Size);button:SetAttribute("PCCorner",button:FindFirstChildOfClass("UICorner").CornerRadius)
 local side=button.Name
 button:SetAttribute("TouchPosition",side=="Right" and UDim2.new(1,-20,1,-20) or UDim2.new(0,20,1,side=="Item" and -115 or -20))
 button:SetAttribute("TouchAnchor",Vector2.new(side=="Right" and 1 or 0,1))
 button:SetAttribute("TouchSize",side=="Item" and UDim2.fromOffset(88,52) or UDim2.fromOffset(76,76))
 button:SetAttribute("TouchCorner",side=="Item" and UDim.new(0,8) or UDim.new(.5,0))
 local limit=button:FindFirstChildOfClass("UISizeConstraint")
 if limit then limit.MaxSize=Vector2.new(math.max(limit.MaxSize.X,100),76) end
end
race:SetAttribute("SketchLayout",true)
timer.Visible=false;speed.Visible=false;slot.Visible=false
return "Sketch HUD migration complete; original GUIs preserved in ServerStorage.BeforeSketchHUD"
