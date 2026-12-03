-- Run once in Edit mode. All static UI remains editable in StarterGui.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local shared=game.ReplicatedStorage.PaddlePanic
local theme=require(shared.UITheme)
local colors=theme.Colors
local function make(class,name,parent,props)
 local v=Instance.new(class);v.Name=name
 for key,value in props or {} do v[key]=value end
 v.Parent=parent;return v
end
local function round(v,r) make("UICorner","Corner",v,{CornerRadius=UDim.new(0,r or 18)}) end
local function text(name,parent,position,size,value,fontSize)
 return make("TextLabel",name,parent,{Position=position,Size=size,BackgroundTransparency=1,Text=value,
 TextColor3=colors.Cream,Font=theme.Fonts.Body,TextSize=fontSize or 20,TextWrapped=true,
 TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center})
end
local existing=game.StarterGui:FindFirstChild("MapIntroHUD")
assert(not existing,"MapIntroHUD already exists; edit the existing hierarchy")
local gui=make("ScreenGui","MapIntroHUD",game.StarterGui,{Enabled=false,ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=100})
local shade=make("Frame","Backdrop",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=colors.Ink,BorderSizePixel=0})
local card=make("CanvasGroup","Card",shade,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
 Size=UDim2.fromOffset(1100,700),BackgroundColor3=Color3.fromHex("196175"),BorderSizePixel=0})
round(card,24)
make("UIScale","Fit",card,{Scale=1})
make("UIStroke","Outline",card,{Color=colors.Main,Thickness=3,Transparency=.35})
make("UIGradient","Gradient",card,{Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(130,165,190)),Rotation=70})
local badge=text("Badge",card,UDim2.fromOffset(30,18),UDim2.fromOffset(180,28),"NEXT COURSE",16)
badge.TextColor3=colors.Accent
local mode=text("Mode",card,UDim2.fromOffset(610,18),UDim2.fromOffset(460,28),"SOLO · CLASSIC",18);mode.TextXAlignment=Enum.TextXAlignment.Right
text("MapName",card,UDim2.fromOffset(30,52),UDim2.fromOffset(1040,50),"WILD RIVER",34).Font=theme.Fonts.Title
text("Description",card,UDim2.fromOffset(30,108),UDim2.fromOffset(1040,38),"COURSE DESCRIPTION",21)
local hero=make("Frame","Hero",card,{Position=UDim2.fromOffset(30,160),Size=UDim2.fromOffset(610,350),BackgroundColor3=colors.Ink,BorderSizePixel=0,ClipsDescendants=true})
round(hero,18)
make("ImageLabel","Thumbnail",hero,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Crop,Image="",Visible=false})
make("ViewportFrame","MapView",hero,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Ambient=Color3.fromRGB(190,190,190),
 LightColor=Color3.new(1,1,1),LightDirection=Vector3.new(-1,-1,-1)})
local hint=text("Caption",hero,UDim2.new(0,16,1,-46),UDim2.new(1,-32,0,36),"Preparing the course preview",15)
hint.TextStrokeTransparency=.3
local how=text("HowTo",card,UDim2.fromOffset(670,163),UDim2.fromOffset(400,30),"HOW TO PLAY",18);how.TextColor3=colors.Accent
text("Objective",card,UDim2.fromOffset(670,203),UDim2.fromOffset(400,100),"Pass the checkpoints and reach the finish line!",24)
local hazards=make("ScrollingFrame","Hazards",card,{Position=UDim2.fromOffset(670,325),Size=UDim2.fromOffset(400,185),
 BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),
 ScrollingDirection=Enum.ScrollingDirection.Y})
make("UIListLayout","Layout",hazards,{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
local row=make("Frame","HazardTemplate",hazards,{Size=UDim2.new(1,-8,0,70),BackgroundColor3=colors.Cream,BackgroundTransparency=.86,BorderSizePixel=0,Visible=false})
round(row,12)
local icon=text("Icon",row,UDim2.fromOffset(8,6),UDim2.fromOffset(48,54),"≈",28);icon.TextXAlignment=Enum.TextXAlignment.Center
text("Title",row,UDim2.fromOffset(64,5),UDim2.new(1,-74,0,25),"HAZARD",18)
text("Detail",row,UDim2.fromOffset(64,30),UDim2.new(1,-74,0,35),"Watch for this hazard.",14)
text("Tip",card,UDim2.fromOffset(30,530),UDim2.fromOffset(1040,54),"TIP · Alternate your paddles to move forward.",19)
text("Status",card,UDim2.fromOffset(30,602),UDim2.fromOffset(870,28),"Preparing the map",18)
local progress=text("Progress",card,UDim2.fromOffset(920,602),UDim2.fromOffset(150,28),"WAITING",18);progress.TextXAlignment=Enum.TextXAlignment.Right
local track=make("Frame","Track",card,{Position=UDim2.fromOffset(30,646),Size=UDim2.fromOffset(1040,12),BackgroundColor3=colors.Ink,BorderSizePixel=0})
round(track,6)
local fill=make("Frame","Fill",track,{Size=UDim2.fromScale(0,1),BackgroundColor3=colors.Accent,BorderSizePixel=0});round(fill,6)
text("Ready",card,UDim2.fromOffset(30,666),UDim2.fromOffset(1040,22),"Waiting for players to be ready",14)
local portrait={Mode={330,18,320,28},MapName={30,55,620,50},Description={30,110,620,65},
 Hero={30,190,620,300},HowTo={30,510,620,30},Objective={30,548,620,70},
 Hazards={30,636,620,195},Tip={30,845,620,80},Status={30,940,475,70},
 Progress={510,940,140,70},Track={30,1030,620,12},Ready={30,1054,620,45}}
for _,v in card:GetChildren() do
 if v:IsA("GuiObject") then
  v:SetAttribute("LandscapePosition",v.Position);v:SetAttribute("LandscapeSize",v.Size)
  local p=portrait[v.Name]
  v:SetAttribute("PortraitPosition",p and UDim2.fromOffset(p[1],p[2]) or v.Position)
  v:SetAttribute("PortraitSize",p and UDim2.fromOffset(p[3],p[4]) or v.Size)
 end
end
if not shared:FindFirstChild("LoadingReady") then make("RemoteEvent","LoadingReady",shared) end
local intro=require(shared.MapIntroduction)
for _,map in game.ServerStorage.Maps:GetChildren() do
 local data=intro.fromMap(map)
 for _,key in {"MapId","DisplayName","ThumbnailImageId","Description","Objective"} do
  if map:GetAttribute(key)==nil then map:SetAttribute(key,data[key]) end
 end
 for _,key in {"Hazards","GameplayTips"} do
  if map:GetAttribute(key)==nil then map:SetAttribute(key,game.HttpService:JSONEncode(data[key])) end
 end
 if map:GetAttribute("ThemeColor")==nil then map:SetAttribute("ThemeColor",Color3.new(table.unpack(data.ThemeColor))) end
end
return "MapIntroHUD and 12 map introduction records configured"
