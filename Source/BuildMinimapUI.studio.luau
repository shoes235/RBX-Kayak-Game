-- Run once in Studio Edit mode. All visual templates remain editable in StarterGui.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
assert(not game.StarterGui:FindFirstChild("RaceHUD"),"RaceHUD already exists; edit its objects directly")
local function make(class,parent,name,props)
 local object=Instance.new(class)
 object.Name=name
 for key,value in props or {} do object[key]=value end
 object.Parent=parent
 return object
end
local gui=make("ScreenGui",game.StarterGui,"RaceHUD",{ResetOnSpawn=false,DisplayOrder=5,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
local panel=make("Frame",gui,"Panel",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-10,0,8),Size=UDim2.fromOffset(320,250),BackgroundColor3=Color3.fromRGB(15,39,61),BackgroundTransparency=.12,BorderSizePixel=0,Visible=true})
make("UICorner",panel,"Corner",{CornerRadius=UDim.new(0,14)})
make("UIStroke",panel,"Outline",{Color=Color3.fromRGB(77,210,220),Thickness=2,Transparency=.2})
make("UIScale",panel,"ResponsiveScale",{Scale=1})
local function label(parent,name,text,x,y,w,h,size,color)
 return make("TextLabel",parent,name,{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,BorderSizePixel=0,Font=Enum.Font.GothamBold,TextSize=size or 13,TextColor3=color or Color3.fromRGB(240,250,255),TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
end
label(panel,"MapName","RACE MAP",12,7,200,22,14,Color3.fromRGB(95,236,229))
local timer=label(panel,"Timer","05:00",238,7,70,22,16)
timer.TextXAlignment=Enum.TextXAlignment.Right
local map=make("Frame",panel,"Map",{Position=UDim2.fromOffset(12,36),Size=UDim2.fromOffset(128,196),BackgroundColor3=Color3.fromRGB(9,27,43),BorderSizePixel=0,ClipsDescendants=true})
make("UICorner",map,"Corner",{CornerRadius=UDim.new(0,8)})
for _,name in {"Route","Gates","Markers"} do make("Folder",map,name) end
local info=make("Frame",panel,"Info",{Position=UDim2.fromOffset(152,36),Size=UDim2.fromOffset(156,196),BackgroundTransparency=1})
label(info,"Rank","#– / –",0,0,156,28,23,Color3.fromRGB(102,255,160))
make("UIScale",info.Rank,"Pulse",{Scale=1})
label(info,"Leader","LEAD –",0,30,156,20,12,Color3.fromRGB(255,212,76))
label(info,"Gap","GAP  – pp",0,51,156,18,12)
label(info,"Checkpoint","CP 0 / 0",0,70,156,18,12)
label(info,"Progress","ROUTE 0%",0,89,156,18,12)
local track=make("Frame",info,"ProgressTrack",{Position=UDim2.fromOffset(0,110),Size=UDim2.new(1,0,0,4),BackgroundColor3=Color3.fromRGB(50,75,91),BorderSizePixel=0})
make("Frame",track,"Fill",{Size=UDim2.fromScale(0,1),BackgroundColor3=Color3.fromRGB(102,255,160),BorderSizePixel=0})
for i=1,4 do label(info,"Row"..i,"",0,116+(i-1)*19,156,19,11) end
local templates=make("Folder",gui,"Templates")
make("Frame",templates,"RouteSegment",{AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(1,5),BackgroundColor3=Color3.fromRGB(66,193,225),BorderSizePixel=0,Visible=false,ZIndex=2})
local gate=label(templates,"Gate","•",0,0,14,14,12,Color3.fromRGB(149,203,223))
gate.AnchorPoint=Vector2.new(.5,.5);gate.TextXAlignment=Enum.TextXAlignment.Center;gate.Visible=false;gate.ZIndex=3
local start=label(templates,"Start","⚑",0,0,20,20,18,Color3.fromRGB(102,255,160))
start.AnchorPoint=Vector2.new(.5,.5);start.TextXAlignment=Enum.TextXAlignment.Center;start.Visible=false;start.ZIndex=4
start.Text=""
make("Frame",start,"Pole",{Position=UDim2.fromOffset(4,2),Size=UDim2.fromOffset(2,17),BackgroundColor3=start.TextColor3,BorderSizePixel=0,ZIndex=4})
make("Frame",start,"Flag",{Position=UDim2.fromOffset(6,2),Size=UDim2.fromOffset(12,9),BackgroundColor3=start.TextColor3,BorderSizePixel=0,ZIndex=4})
local finish=label(templates,"Finish","⚑",0,0,20,20,18)
finish.AnchorPoint=Vector2.new(.5,.5);finish.TextXAlignment=Enum.TextXAlignment.Center;finish.Visible=false;finish.ZIndex=4
-- Editable checkerboard flag, no external artwork/asset dependency.
finish.Text=""
make("Frame",finish,"Pole",{Position=UDim2.fromOffset(4,2),Size=UDim2.fromOffset(2,17),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,ZIndex=4})
for row=0,2 do for col=0,3 do make("Frame",finish,"Check"..row..col,{Position=UDim2.fromOffset(6+col*3,2+row*3),Size=UDim2.fromOffset(3,3),BackgroundColor3=(row+col)%2==0 and Color3.new(1,1,1) or Color3.new(0,0,0),BorderSizePixel=0,ZIndex=4}) end end
local marker=make("Frame",templates,"TeamMarker",{AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(18,18),BackgroundTransparency=1,Visible=false,ZIndex=6})
local arrow=label(marker,"Arrow","▲",0,0,18,18,18)
arrow.TextXAlignment=Enum.TextXAlignment.Center;arrow.ZIndex=6;arrow.TextStrokeTransparency=.25;arrow.TextStrokeColor3=Color3.fromRGB(9,27,43)
arrow.Text=""
for _,s in {{"Shaft",8,5,3,12,0},{"LeftWing",5,4,3,10,45},{"RightWing",11,4,3,10,-45}} do
 make("Frame",arrow,s[1],{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(s[2],s[3]+4),Size=UDim2.fromOffset(s[4],s[5]),Rotation=s[6],BorderSizePixel=0,BackgroundColor3=Color3.new(1,1,1),ZIndex=6})
end
local crown=label(marker,"Crown","♛",-1,-15,20,18,18,Color3.fromRGB(255,212,76))
crown.TextXAlignment=Enum.TextXAlignment.Center;crown.Visible=false;crown.ZIndex=7
crown.Text=""
for _,s in {{"Base",3,12,14,4},{"Left",3,5,4,8},{"Middle",8,2,4,11},{"Right",13,5,4,8}} do
 make("Frame",crown,s[1],{Position=UDim2.fromOffset(s[2],s[3]),Size=UDim2.fromOffset(s[4],s[5]),BackgroundColor3=crown.TextColor3,BorderSizePixel=0,ZIndex=7})
end
marker:SetAttribute("OwnColor",Color3.fromRGB(102,255,160))
marker:SetAttribute("LeaderColor",Color3.fromRGB(255,212,76))
marker:SetAttribute("OtherColor",Color3.fromRGB(255,255,255))
marker:SetAttribute("DNFColor",Color3.fromRGB(145,157,170))
gate:SetAttribute("NextColor",Color3.fromRGB(255,225,64))
local shared=game.ReplicatedStorage.PaddlePanic
if not shared:FindFirstChild("RaceHUDSnapshot") then make("RemoteEvent",shared,"RaceHUDSnapshot") end
return "RaceHUD authored in StarterGui"
