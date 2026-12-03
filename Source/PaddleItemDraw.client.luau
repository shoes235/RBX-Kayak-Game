-- The store owns tab navigation. This controller owns quotes, confirmation and receipts.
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
local rarities=items.Draw.Rarities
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
local portrait=false
local function fontLimit(object,maximum)
 local limit=create("UITextSizeConstraint",object,"FontLimit",{MinTextSize=8,MaxTextSize=portrait and maximum*2 or maximum})
 limit:SetAttribute("WideMaximum",maximum)
end
local function label(parent,name,text,pos,size,ink)
 local o=create("TextLabel",parent,name,{Text=text,Position=pos,Size=size,BackgroundTransparency=1,
  TextColor3=ink or c.Ink,TextScaled=true,TextWrapped=true,Font=theme.Fonts.Body})
 fontLimit(o,20)
 return o
end
local function button(parent,name,text,pos,size,tint)
 local o=create("TextButton",parent,name,{Text=text,Position=pos,Size=size,BackgroundColor3=tint or c.Accent,
  TextColor3=c.Ink,Font=theme.Fonts.Title,TextScaled=true,TextWrapped=true,BorderSizePixel=0})
 fontLimit(o,18);round(o,Color3.new(1,1,1))
 return o
end
local function picture(parent,name,pos,size)
 return create("ImageLabel",parent,name,{BackgroundTransparency=1,Position=pos,Size=size,ScaleType=Enum.ScaleType.Fit})
end
local panel=shop:WaitForChild("DrawPanel")
local models=shared:WaitForChild("DrawBoxModels")
local white=Color3.new(1,1,1)
local s=UDim2.fromScale
local function frame(parent,name,pos,size)
 return create("Frame",parent,name,{Position=pos,Size=size,BackgroundTransparency=1})
end
local header=label(panel,"Title","ITEM DRAW",s(.02,0),s(.34,.12),white)
header.Font=theme.Fonts.Title;header.TextXAlignment=Enum.TextXAlignment.Left
local purse=label(panel,"Balance","",s(.50,0),s(.48,.12),c.Accent)
purse.TextXAlignment=Enum.TextXAlignment.Right
local home=create("ScrollingFrame",panel,"Boxes",{Position=s(.01,.13),Size=s(.98,.76),BackgroundTransparency=1,
 BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollBarThickness=4})
local notice=label(panel,"Notice","",s(.02,.90),s(.96,.09),white)
local detail=frame(panel,"Details",s(.015,.14),s(.97,.75))
local paper=c.Cream:Lerp(white,.45)
detail.BackgroundTransparency=0;detail.BackgroundColor3=paper;round(detail,white)
local detailTitle=label(detail,"Heading","",s(.02,.015),s(.60,.12))
detailTitle.Font=theme.Fonts.Title;detailTitle.TextXAlignment=Enum.TextXAlignment.Left
local back=button(detail,"Back","돌아가기",s(.75,.025),s(.23,.12),paper)
local summary=label(detail,"Summary","",s(.025,.15),s(.95,.20))
summary.TextXAlignment=Enum.TextXAlignment.Left
local results=create("ScrollingFrame",detail,"Items",{Position=s(.025,.37),Size=s(.95,.42),
 BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new()})
create("UIListLayout",results,"Layout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
local quantity=button(detail,"Quantity","",s(.02,.82),s(.22,.16),paper)
local accept=button(detail,"ConfirmPurchase","",s(.26,.82),s(.72,.16),c.Accent)
local award=frame(panel,"Result",s(.02,.14),s(.96,.84))
award.BackgroundColor3=paper;award.BackgroundTransparency=0;round(award,white)
local art=picture(award,"Art",s(.04,.07),s(.40,.68))
local badge=label(award,"New","NEW",s(.48,.09),s(.18,.12),c.Ink)
badge.BackgroundTransparency=0;badge.BackgroundColor3=c.Accent;badge.Font=theme.Fonts.Title;round(badge,white)
local awardName=label(award,"Name","",s(.47,.27),s(.50,.18))
awardName.Font=theme.Fonts.Title
local awardRarity=label(award,"Rarity","",s(.47,.455),s(.50,.10))
local effect=label(award,"Effect","",s(.45,.575),s(.52,.19))
local finish=button(award,"Done","확인",s(.24,.80),s(.52,.16),c.Main)
local splash=create("Sound",award,"ChestSplash",{SoundId=require(shared.CoopConfig).SyncSound,Volume=.25})
local cards={}
local data,selected,pending,receipt={},nil,nil,nil
local state,busy="Home",false
local count,resultIndex=1,1
local function visible()
 return gui.Enabled and shop.Visible and panel.Visible
end
local function balance()
 return data.Balance or player:GetAttribute("RaceEarnedCoins") or 0
end
local function number(n)
 local result=tostring(n)
 repeat
  local changed;result,changed=result:gsub("^(%d+)(%d%d%d)","%1,%2")
 until changed==0
 return result
end
local function percent(value)
 return (string.format("%.2f",100*value):gsub("0+$",""):gsub("%.$","")).."%"
end
local function rates(odds,separator)
 local entries={}
 for _,rarity in rarities do
  table.insert(entries,rarityNames[rarity].." "..percent(odds.rarities[rarity] or 0))
 end
 return table.concat(entries,separator)
end
local function setPage(page)
 state=page;home.Visible=page=="Home";detail.Visible=page=="Detail"
 award.Visible=page=="Opening" or page=="Result"
 notice.Visible=not award.Visible
end
local function addPreview(parent,box,pos,size)
 local view=create("ViewportFrame",parent,"Model",{Position=pos or s(.02,.015),Size=size or s(.96,.32),
  BackgroundTransparency=1,Ambient=Color3.fromRGB(205,215,225),LightColor=white,LightDirection=Vector3.new(-1,-2,1)})
 local model=models:FindFirstChild(box.ModelName)
 if not model then
  warn("Missing draw box model",box.ModelName)
  if box.Thumbnail~="" then
   local thumbnail=picture(parent,"Thumbnail",view.Position,view.Size)
   thumbnail.Image=box.Thumbnail;view:Destroy();return thumbnail
  end
  return view
 end
 local world=create("WorldModel",view,"World",{})
 local copy=model:Clone();copy.Parent=world
 local bounds,size=copy:GetBoundingBox()
 local camera=create("Camera",view,"Camera",{FieldOfView=34})
 local direction=Vector3.new(.8,.55,-1.3).Unit
 local function fit()
  local pixels=view.AbsoluteSize
  if pixels.Y<=0 or pixels.X<=0 then return end
  local radius=size.Magnitude*.45
  local distance=radius/math.sin(math.rad(camera.FieldOfView/2))*math.max(1,pixels.Y/pixels.X)
  camera.CFrame=CFrame.lookAt(bounds.Position+direction*distance,bounds.Position)
 end
 view.CurrentCamera=camera;view:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit);fit()
 return view
end
local function refresh()
 purse.Text="플레이 코인  "..number(balance())
 for id,card in cards do
  local odds=data.BoxOdds and data.BoxOdds[id]
  for _,rarity in rarities do
   card.Rates[rarity].Text=rarityNames[rarity].."  "..(odds and percent(odds.rarities[rarity] or 0) or "…")
  end
  card.Buy.Text=pending and pending.BoxId==id and "직전 결과 확인" or number(card.Box.Price).." 코인"
 end
 if state=="Detail" and selected then
  local odds=data.BoxOdds and data.BoxOdds[selected.BoxId]
  local price=items.Draw.price(selected,count)
  local eligible=odds and odds.remaining>=count and balance()>=price
  quantity.Interactable=not busy and not pending and odds~=nil and (odds.remaining>=10 or count==10)
  quantity.Text=count==1 and "1회 ⇄ 10회" or "10회 ⇄ 1회"
  accept.Interactable=not busy and (pending~=nil or eligible==true)
  accept.BackgroundColor3=accept.Interactable and c.Accent or paper
  accept.Text=pending and "직전 결과 확인" or busy and "확인 중…" or not odds and "확률 확인 중"
   or odds.remaining<count and "획득 가능 아이템 부족" or balance()<price and "플레이 코인 부족"
   or number(price).." 코인으로 "..count.."회 구매 확인"
  back.Interactable=not busy
 end
end
local function clearRows()
 for _,child in results:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
 results.CanvasPosition=Vector2.zero
end
local function showDetail(box)
 selected=box;setPage("Detail");clearRows()
 local odds=data.BoxOdds and data.BoxOdds[box.BoxId]
 detailTitle.Text=box.DisplayName.."  ·  "..number(box.Price).." 코인"
 summary.Text=(count==10 and "10회 묶음 · 아래는 첫 회 확률입니다. 등급이 소진되면 남은 등급에 비례 배분합니다." or box.Description)..(odds and ("\n"..rates(odds,"   ")) or "")
 for index,item in items.Items do
  local rate=odds and odds.items[item.Id]
  if rate and rate>0 then
   local row=frame(results,item.Id,UDim2.new(),UDim2.new(1,-7,0,portrait and 108 or 51))
   row.LayoutOrder=index;row.BackgroundTransparency=0;row.BackgroundColor3=white
   local icon=picture(row,"Art",s(.01,.04),s(.15,.92));items.applyIcon(icon,item)
   local name=label(row,"Name",item.DisplayName.."  ·  "..rarityNames[item.Rarity].."  "..percent(rate),s(.17,.02),s(.81,.46))
   local description=label(row,"Effect",item.Description,s(.17,.49),s(.81,.48))
   name.TextXAlignment=Enum.TextXAlignment.Left;description.TextXAlignment=Enum.TextXAlignment.Left
  end
 end
 refresh()
end
local errors={InsufficientPlayCoins="플레이 코인이 부족합니다.",NotReady="데이터 준비 중입니다.",Busy="처리 중입니다.",
 RateLimited="잠시 후 다시 시도하세요.",StaleDraw="수집 현황이 변경됐습니다. 새 확률을 확인하세요.",
 PoolTooSmall="획득 가능한 아이템이 없습니다.",SavePending="저장 확인 중입니다. 직전 결과를 다시 확인하세요.",
 InvalidDraw="유효하지 않은 뽑기 요청입니다."}
local function loadQuotes()
 busy=true;notice.Text="등장 확률 확인 중…";refresh()
 local ok,result=pcall(remote.InvokeServer,remote,"RaceDrawOdds","")
 busy=false
 if ok and type(result)=="table" and result.Ok then
  data=result;notice.Text="보유 아이템은 제외됩니다. 상자를 선택해 획득 목록을 확인하세요."
 else
  data={};notice.Text=(errors[ok and type(result)=="table" and result.Code] or "확률을 불러오지 못했습니다.").." 상자를 눌러 다시 확인하세요."
 end
 refresh()
 return data.BoxOdds~=nil
end
local function choose(box)
 if busy then return end
 if pending and pending.BoxId~=box.BoxId then notice.Text="직전 요청의 결과를 먼저 확인하세요.";return end
 if not data.BoxOdds and not pending and not loadQuotes() then return end
 count=pending and pending.Count or 1
 if visible() then notice.Text="중복 없이 지급됩니다. 아래 버튼을 누르면 구매가 확정됩니다.";showDetail(box) end
end
for index,box in items.Draw.Boxes do
 local row=math.floor((index-1)/3)
 local col=(index-1)%3
 local card=button(home,box.BoxId,"",UDim2.new(col/3,5,row,4),UDim2.new(1/3,-11,1,-10),white)
 card.BackgroundColor3=box.ThemeColor:Lerp(white,.77)
 card.Outline.Color=box.ThemeColor:Lerp(white,.5)
 create("UIGradient",card,"Wash",{Color=ColorSequence.new(white,box.ThemeColor:Lerp(white,.60)),Rotation=90})
 addPreview(card,box)
 local name=label(card,"Name",box.DisplayName,s(.02,.325),s(.96,.12))
 name.Font=theme.Fonts.Title
 local entries={}
 for i,rarity in rarities do
  local rate=label(card,rarity,"",s(.08,.45+(i-1)*.067),s(.84,.067))
  rate.TextXAlignment=Enum.TextXAlignment.Left
  local dot=create("Frame",card,rarity.."Dot",{BackgroundColor3=rarityColors[rarity],BorderSizePixel=0,
   Size=UDim2.fromOffset(4,4),Position=s(.035,.48+(i-1)*.067)})
  create("UICorner",dot,"Round",{CornerRadius=UDim.new(1,0)})
  entries[rarity]=rate
 end
 local buy=button(card,"Buy","",s(.04,.80),s(.92,.17),box.ThemeColor:Lerp(white,.15))
 card.Activated:Connect(function() choose(box) end);buy.Activated:Connect(function() choose(box) end)
 cards[box.BoxId]={Box=box,Rates=entries,Buy=buy}
end
-- ScrollingFrame scale coordinates use the full canvas. Each set of three occupies one visible page.
local pages=math.max(1,math.ceil(#items.Draw.Boxes/3))
home.CanvasSize=UDim2.fromScale(0,home.Size.Y.Scale*pages)
for index,box in items.Draw.Boxes do
 local card=home[box.BoxId]
 card.Position=UDim2.new(((index-1)%3)/3,5,math.floor((index-1)/3)/pages,4)
 card.Size=UDim2.new(1/3,-11,1/pages,-10)
end
back.Activated:Connect(function()
 if not busy then setPage("Home");notice.Text="상자를 선택해 획득 목록을 확인하세요.";refresh() end
end)
quantity.Activated:Connect(function()
 if busy or pending or state~="Detail" or not quantity.Interactable then return end
 count=count==1 and 10 or 1
 showDetail(selected)
end)
local openingModel
local function reveal()
 if not receipt then return end
 local item=items.ById[receipt.Items[resultIndex]]
 if not item then warn("Missing race reward",receipt.Items[resultIndex]);return end
 if openingModel then openingModel:Destroy();openingModel=nil end
 setPage("Result");art.Visible=true;items.applyIcon(art,item)
 badge.Visible=true;awardName.Text=item.DisplayName;effect.Text=item.Description
 awardRarity.Text=rarityNames[item.Rarity];award.Outline.Color=rarityColors[item.Rarity]
 finish.Text=resultIndex<#receipt.Items and ("다음 아이템  ·  "..resultIndex.." / "..#receipt.Items) or "확인"
end
finish.Activated:Connect(function()
 if state=="Opening" then reveal();return end
 if receipt and resultIndex<#receipt.Items then resultIndex+=1;reveal();return end
 receipt=nil;setPage("Home");notice.Text="인벤토리에서 레이스 아이템을 장착할 수 있습니다.";refresh()
end)
accept.Activated:Connect(function()
 if busy or state~="Detail" or not selected or not accept.Interactable then return end
 pending=pending or {Id=Http:GenerateGUID(false),BoxId=selected.BoxId,Count=count,Revision=data.Revision}
 busy=true;notice.Text="구매를 확인하고 있습니다…";refresh()
 local ok,result=pcall(remote.InvokeServer,remote,"RaceDraw",pending.Id,{BoxId=pending.BoxId,Count=pending.Count,Revision=pending.Revision})
 busy=false
 if not ok or type(result)~="table" then notice.Text="응답이 지연되었습니다. 직전 결과를 확인하세요.";refresh();return end
 if result.BoxOdds then data=result end
 if not result.Ok then
  if not table.find({"Busy","NotReady","RateLimited","SavePending"},result.Code) then pending=nil end
  if result.Code=="StaleDraw" and not result.BoxOdds then data={};loadQuotes() end
  if state=="Detail" then showDetail(selected) end
  notice.Text=errors[result.Code] or "구매를 완료하지 못했습니다.";refresh();return
 end
 pending=nil;receipt=result;resultIndex=1;refresh()
 if not visible() then return end
 setPage("Opening");badge.Visible=false;award.Outline.Color=white
 art.Visible=false
 openingModel=addPreview(award,selected,art.Position,art.Size)
 awardName.Text="상자를 열었습니다!";awardRarity.Text="";effect.Text="";finish.Text="건너뛰기";splash:Play()
 openingModel.Rotation=-9
 Tween:Create(openingModel,TweenInfo.new(.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Rotation=0}):Play()
 task.delay(.65,function() if visible() and state=="Opening" and receipt==result then reveal() end end)
end)
local wideShopSize,widePanelSize,widePanelPosition=shop.Size,panel.Size,panel.Position
local function fitLayout(viewport)
 local compact=visible() and viewport.X<600 and viewport.Y>viewport.X
 if compact then
  -- The shared popup scales uniformly to its width. Use the extra portrait height for readable cards.
  local scale=math.min(1,math.max(1,viewport.X-theme.ViewportMargin)/wideShopSize.X.Offset)
  local height=math.max(wideShopSize.Y.Offset,math.floor((viewport.Y-72)/scale))
  shop.Size=UDim2.fromOffset(wideShopSize.X.Offset,height)
  panel.Position=UDim2.fromOffset(18,120)
  panel.Size=UDim2.new(1,-36,1,-144)
 elseif portrait then
  shop.Size=wideShopSize;panel.Size=widePanelSize;panel.Position=widePanelPosition
 end
 if portrait==compact then return end
 portrait=compact
 for _,limit in panel:GetDescendants() do
  if limit:IsA("UITextSizeConstraint") and limit:GetAttribute("WideMaximum") then
   limit.MaxTextSize=limit:GetAttribute("WideMaximum")*(compact and 2 or 1)
  end
 end
 if state=="Detail" and selected then showDetail(selected) end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() fitLayout(gui.AbsoluteSize) end)
local function navigation()
 fitLayout(gui.AbsoluteSize)
 if not visible() then return end
 if receipt then reveal()
 elseif pending then count=pending.Count;showDetail(items.Draw.ById[pending.BoxId]);notice.Text="직전 요청의 결과를 확인하세요."
 elseif not busy then setPage("Home");loadQuotes() end
end
panel:GetPropertyChangedSignal("Visible"):Connect(navigation)
shop:GetPropertyChangedSignal("Visible"):Connect(navigation)
gui:GetPropertyChangedSignal("Enabled"):Connect(navigation)
player:GetAttributeChangedSignal("RaceEarnedCoins"):Connect(function() data.Balance=player:GetAttribute("RaceEarnedCoins");refresh() end)
setPage("Home");refresh();navigation()
