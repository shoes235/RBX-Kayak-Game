-- The draw overlay is independent of the daily store, cash store and equipment views.
local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local Tween=game:GetService("TweenService")
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local items=require(shared:WaitForChild("ItemConfig"))
local theme=require(shared:WaitForChild("UITheme"))
local rarityColors=require(shared:WaitForChild("ShopCatalog")).Rarities
local remote=shared:WaitForChild("ShopRequest")
local player=Players.LocalPlayer
local gui=player.PlayerGui:WaitForChild("SessionHUD")
local shop=gui:WaitForChild("ShopPopup")
local c=theme.Colors
local rarities={"Common","Uncommon","Rare","Epic","Legendary"}
local rarityNames={Common="일반",Uncommon="고급",Rare="희귀",Epic="에픽",Legendary="전설"}
local function create(class,parent,name,props)
 local o=Instance.new(class);o.Name=name
 for k,v in props do o[k]=v end
 o.Parent=parent
 return o
end
local function round(o,tint)
 create("UICorner",o,"Corner",{CornerRadius=UDim.new(0,9)})
 create("UIStroke",o,"Outline",{Color=tint or c.Ink,Thickness=2,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function label(parent,name,text,pos,size,ink)
 local o=create("TextLabel",parent,name,{Text=text,Position=pos,Size=size,BackgroundTransparency=1,
  TextColor3=ink or c.Ink,TextScaled=true,TextWrapped=true,Font=theme.Fonts.Body})
 create("UITextSizeConstraint",o,"FontLimit",{MinTextSize=8,MaxTextSize=20})
 return o
end
local function button(parent,name,text,pos,size,tint)
 local o=create("TextButton",parent,name,{Text=text,Position=pos,Size=size,BackgroundColor3=tint or c.Accent,
  TextColor3=c.Ink,Font=theme.Fonts.Title,TextScaled=true,TextWrapped=true,BorderSizePixel=0})
 create("UITextSizeConstraint",o,"FontLimit",{MinTextSize=8,MaxTextSize=18});round(o)
 return o
end
local function picture(parent,name,pos,size)
 return create("ImageLabel",parent,name,{BackgroundTransparency=1,Position=pos,Size=size,ScaleType=Enum.ScaleType.Fit})
end
local entry=button(shop,"RaceItemDrawButton","아이템 뽑기",UDim2.new(1,-178,0,10),UDim2.fromOffset(118,35),c.Accent)
local panel=create("Frame",gui,"RaceItemDraw",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
 Size=UDim2.fromOffset(760,500),BackgroundColor3=c.Cream,ZIndex=15,Active=true,Visible=false})
round(panel)
local title=label(panel,"Title","레이스 보물상자",UDim2.fromScale(.03,.025),UDim2.fromScale(.36,.09))
title.Font=theme.Fonts.Title;title.TextXAlignment=Enum.TextXAlignment.Left
local purse=label(panel,"Balance","",UDim2.fromScale(.42,.025),UDim2.fromScale(.41,.09))
local close=button(panel,"Close","×",UDim2.fromScale(.87,.025),UDim2.fromScale(.095,.09),c.Secondary)
local home=create("Frame",panel,"Home",{Position=UDim2.fromScale(.025,.135),Size=UDim2.fromScale(.95,.84),BackgroundTransparency=1})
local hero=create("Frame",home,"Water",{Position=UDim2.fromScale(0,0),Size=UDim2.fromScale(1,.7),BackgroundColor3=c.Main,ClipsDescendants=true})
round(hero)
create("UIGradient",hero,"WaterShade",{Color=ColorSequence.new(c.Cream,c.Main),Rotation=85})
local chest=picture(hero,"Chest",UDim2.fromScale(.25,.04),UDim2.fromScale(.5,.82))
local function chestArt(opened)
 local art=(opened and items.Draw.OpenChestImage) or items.Draw.ChestImage
 if art and art~="" then
  chest.ImageRectOffset=Vector2.zero;chest.ImageRectSize=Vector2.zero;chest.Image=art
 else
  items.applyIcon(chest,"ITEM_016")
 end
end
chestArt(false)
local splash=create("Sound",panel,"ChestSplash",{SoundId=require(shared.CoopConfig).SyncSound,Volume=.25})
local progress=label(hero,"Collection","",UDim2.fromScale(.12,.84),UDim2.fromScale(.76,.15))
local notice=label(home,"Notice","",UDim2.fromScale(.02,.7),UDim2.fromScale(.96,.12))
local one=button(home,"DrawOne","",UDim2.fromScale(0,.835),UDim2.fromScale(.315,.15))
local ten=button(home,"DrawTen","",UDim2.fromScale(.335,.835),UDim2.fromScale(.345,.15))
local oddsButton=button(home,"Odds","확률 · 수집",UDim2.fromScale(.7,.835),UDim2.fromScale(.3,.15),c.Main)
local skip=button(hero,"Skip","건너뛰기",UDim2.fromScale(.71,.72),UDim2.fromScale(.26,.15),c.Cream)
skip.Visible=false
local secondary=create("Frame",panel,"Details",{Position=home.Position,Size=home.Size,BackgroundTransparency=1,Visible=false})
local heading=label(secondary,"Heading","",UDim2.fromScale(0,0),UDim2.fromScale(.7,.1))
heading.TextXAlignment=Enum.TextXAlignment.Left
local back=button(secondary,"Back","돌아가기",UDim2.fromScale(.73,0),UDim2.fromScale(.27,.1),c.Main)
local results=create("ScrollingFrame",secondary,"Items",{Position=UDim2.fromScale(0,.13),Size=UDim2.fromScale(1,.87),
 BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y})
local grid=create("UIGridLayout",results,"Grid",{SortOrder=Enum.SortOrder.LayoutOrder,CellPadding=UDim2.fromOffset(5,5)})
local previewSlots={}
for i,point in {Vector2.new(.025,.22),Vector2.new(.09,.54),Vector2.new(.78,.19),Vector2.new(.84,.52)} do
 previewSlots[i]=picture(hero,"Preview"..i,UDim2.fromScale(point.X,point.Y),UDim2.fromScale(.13,.24))
end

local state,busy,request,prizes,page,animation="Closed",false,nil,nil,nil,0
local unread=false
local data,owned={},{}
local bob
local function stopMotion()
 if bob then bob:Cancel();bob=nil end
 chest.Rotation=0;chest.Position=UDim2.fromScale(.25,.04)
end
local function motion()
 stopMotion()
 if panel.Visible and home.Visible then
  bob=Tween:Create(chest,TweenInfo.new(1.7,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
   {Position=UDim2.fromScale(.25,.075),Rotation=3})
  bob:Play()
 end
end
local function layout()
 local size=gui.AbsoluteSize
 panel.Size=UDim2.fromOffset(math.max(1,math.min(760,size.X-20)),math.max(1,math.min(520,size.Y-20)))
 local area=results.AbsoluteSize
 local cols=page=="Results" and (size.X>size.Y and 5 or 2) or (size.X>size.Y and 4 or 2)
 if page=="Results" and prizes and #prizes==1 then cols=1 end
 local rows=page=="Results" and prizes and math.ceil(#prizes/cols) or 3
 local height=math.floor((area.Y-5*(rows-1)-4)/rows)
 grid.CellSize=UDim2.fromOffset(math.max(1,math.floor((area.X-5*(cols-1)-6)/cols)),math.max(62,height))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
results:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
local function readOwned()
 local encoded=player:GetAttribute("ShopInventory")
 owned=encoded and Http:JSONDecode(encoded).RaceOwned or {}
end
local function refresh()
 purse.Text=string.format("플레이 코인  %d",data.Balance or player:GetAttribute("RaceEarnedCoins") or 0)
 local count=0
 for _,item in items.Items do if owned[item.Id] then count+=1 end end
 progress.Text=string.format("수집 %d / %d",count,#items.Items)
 local remaining=data.Odds and data.Odds.remaining or 0
 for _,pair in {{one,1},{ten,10}} do
  local b,n=pair[1],pair[2]
  local price=items.Draw.Prices[n]
  local available=not busy and state~="Opening" and ((request and request.Count==n)
   or (not request and data.Odds and remaining>=n and (data.Balance or 0)>=price))
  b.Active=available==true;b.AutoButtonColor=b.Active
  b.BackgroundColor3=b.Active and c.Accent or c.Cream
  b.Text=request and request.Count==n and "직전 결과 확인" or string.format("%d회 · %d 코인",n,price)
 end
 local i=1
 for _,slot in previewSlots do slot.Visible=false end
 for _,item in items.Items do
  if data.Odds and data.Odds.items[item.Id] and i<=#previewSlots then
   local slot=previewSlots[i]
   slot.Visible=items.applyIcon(slot,item)
   i+=1
  end
 end
end
local function clearCards()
 for _,child in results:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
 results.CanvasPosition=Vector2.zero
end
local function card(item,detail,order)
 local tint=rarityColors[item.Rarity] or c.Main
 local frame=create("Frame",results,item.Id,{BackgroundColor3=c.Cream,LayoutOrder=order,BorderSizePixel=0});round(frame,tint)
 local icon=picture(frame,"Art",UDim2.fromScale(.015,.07),UDim2.fromScale(.35,.78))
 items.applyIcon(icon,item)
 label(frame,"Name",item.DisplayName,UDim2.fromScale(.37,.035),UDim2.fromScale(.61,.24))
 label(frame,"Type",rarityNames[item.Rarity].." · "..detail,UDim2.fromScale(.37,.295),UDim2.fromScale(.61,.22))
 label(frame,"Effect",item.Description,UDim2.fromScale(.37,.525),UDim2.fromScale(.61,.45))
 return frame
end
local function showDetails(kind)
 page=kind;home.Visible=false;secondary.Visible=true;stopMotion();clearCards();layout()
 if kind=="Results" then
  heading.Text=string.format("획득한 아이템 · %d개",#prizes)
  for i,id in prizes do
   local item=items.ById[id]
   if item then card(item,"신규",i) end
  end
 else
  heading.Text="다음 1회 확률 · 보유 현황"
  for i,rarity in rarities do
   local row=create("Frame",results,rarity,{LayoutOrder=i,BackgroundColor3=rarityColors[rarity],BorderSizePixel=0});round(row)
   label(row,"Chance",string.format("%s\n%.3f%%",rarityNames[rarity],100*(data.Odds.rarities[rarity] or 0)),UDim2.fromScale(.03,.1),UDim2.fromScale(.94,.8))
  end
  for i,item in items.Items do
   local rate=100*(data.Odds.items[item.Id] or 0)
   card(item,string.format("%s %.3f%%",owned[item.Id] and "보유" or "미보유",rate),#rarities+i)
  end
 end
end
local function reveal()
 if state~="Opening" or not prizes then return end
 animation+=1;state="Revealed";skip.Visible=false;unread=false
 showDetails("Results")
end
skip.Activated:Connect(reveal)
local function showHome()
 page=nil;secondary.Visible=false;home.Visible=true;chestArt(false);motion();refresh()
end
back.Activated:Connect(showHome)
oddsButton.Activated:Connect(function() if not busy and state~="Opening" and data.Odds then showDetails("Odds") end end)
local errors={InsufficientPlayCoins="플레이 코인이 부족합니다.",NotReady="데이터 준비 중입니다.",
 Busy="처리 중입니다. 같은 버튼으로 결과를 확인하세요.",RateLimited="잠시 후 다시 시도하세요.",
 StaleDraw="수집 현황이 변경되었습니다. 다시 열어 확률을 갱신하세요.",PoolTooSmall="남은 아이템이 부족합니다.",
 SavePending="저장 확인 중입니다. 같은 버튼으로 결과를 확인하세요.",InvalidDraw="유효하지 않은 뽑기 요청입니다."}
local function adopt(result)
 if result.Odds then data.Odds=result.Odds end
 if result.Revision~=nil then data.Revision=result.Revision end
 if result.Balance~=nil then data.Balance=result.Balance end
 readOwned()
end
local function open()
 if busy then return end
 state="Home";panel.Visible=true;showHome();notice.Text="확률을 불러오는 중…"
 busy=true;data={};refresh()
 local ok,result=pcall(remote.InvokeServer,remote,"RaceDrawOdds","")
 busy=false
 if ok and type(result)=="table" and result.Ok then
  adopt(result);notice.Text=result.Odds.remaining==0 and "모든 뽑기 아이템을 수집했습니다." or ""
 else notice.Text="현재 확률을 확인할 수 없습니다. 상점을 다시 열어주세요." end
 refresh()
 if unread and panel.Visible then unread=false;showDetails("Results") end
end
local function draw(n)
 if busy or state=="Opening" or (not data.Odds and not request) then return end
 if request and request.Count~=n then notice.Text="직전 요청과 같은 횟수로 결과를 확인하세요.";return end
 if not request and (data.Odds.remaining<n or (data.Balance or 0)<items.Draw.Prices[n]) then return end
 request=request or {Id=Http:GenerateGUID(false),Count=n,Revision=data.Revision}
 busy=true;notice.Text="보물상자를 확인하는 중…";refresh()
 local ok,result=pcall(remote.InvokeServer,remote,"RaceDraw",request.Id,{Count=n,Revision=request.Revision})
 busy=false
 if not ok or type(result)~="table" then
  notice.Text="응답이 지연되었습니다. 같은 버튼으로 결과를 다시 확인하세요.";refresh();return
 end
 adopt(result)
 if not result.Ok then
  if result.Code~="Busy" and result.Code~="NotReady" and result.Code~="RateLimited" and result.Code~="SavePending" then request=nil end
  notice.Text=errors[result.Code] or "뽑기를 완료할 수 없습니다.";refresh();return
 end
 request=nil
 prizes=result.Items
 unread=prizes~=nil and #prizes>0
 if not panel.Visible or not unread then refresh();return end
 state="Opening";animation+=1
 local current=animation
 refresh();skip.Visible=true;notice.Text="새 아이템을 획득했습니다!"
 stopMotion()
 splash:Play()
 chestArt(true)
 local shine=Tween:Create(chest,TweenInfo.new(.38,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Rotation=-8,Position=UDim2.fromScale(.25,.005)})
 shine:Play()
 local tint=rarityColors[items.ById[prizes[1]].Rarity]
 for i=1,8 do
  local a=i*math.pi/4
  local spark=picture(hero,"Spark",UDim2.fromScale(.5,.46),UDim2.fromOffset(26,26))
  spark.Image="rbxasset://textures/particles/sparkles_main.dds";spark.ImageColor3=tint
  local fly=Tween:Create(spark,TweenInfo.new(.65),{Position=UDim2.fromScale(.5+.33*math.cos(a),.46+.34*math.sin(a)),ImageTransparency=1})
  fly:Play();game:GetService("Debris"):AddItem(spark,.7)
 end
 task.delay(.9,function() if animation==current then reveal() end end)
end
one.Activated:Connect(function() draw(1) end)
ten.Activated:Connect(function() draw(10) end)
entry.Activated:Connect(open)
local function hide()
 animation+=1;state="Closed";panel.Visible=false;skip.Visible=false;stopMotion()
end
close.Activated:Connect(hide)
shop:GetPropertyChangedSignal("Visible"):Connect(function() if not shop.Visible then hide() end end)
player:GetAttributeChangedSignal("ShopInventory"):Connect(function() readOwned();if panel.Visible then refresh() end end)
player:GetAttributeChangedSignal("RaceEarnedCoins"):Connect(function() data.Balance=player:GetAttribute("RaceEarnedCoins");if panel.Visible then refresh() end end)
layout()
