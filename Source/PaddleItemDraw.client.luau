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
local function label(parent,name,text,pos,size,ink,maximum)
 local o=create("TextLabel",parent,name,{Text=text,Position=pos,Size=size,BackgroundTransparency=1,
  TextColor3=ink or c.Ink,TextScaled=true,TextWrapped=true,Font=Enum.Font.GothamBold})
 fontLimit(o,maximum or 20)
 return o
end
local function button(parent,name,text,pos,size,tint)
 local o=create("TextButton",parent,name,{Text=text,Position=pos,Size=size,BackgroundColor3=tint or c.Accent,
  TextColor3=c.Ink,Font=Enum.Font.GothamBlack,TextScaled=true,TextWrapped=true,BorderSizePixel=0})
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
local header=label(panel,"Title","아이템 뽑기",s(.018,.005),s(.39,.085),white)
header.Font=Enum.Font.GothamBlack;header.TextXAlignment=Enum.TextXAlignment.Left
local currency=label(panel,"Currency","플레이 코인",s(.43,.005),s(.28,.085),white)
currency.TextXAlignment=Enum.TextXAlignment.Right
local wallet=gui:WaitForChild("Coins")
local purse=frame(panel,"Balance",s(.735,.004),s(.25,.088))
purse.BackgroundTransparency=wallet.BackgroundTransparency;purse.BackgroundColor3=wallet.BackgroundColor3
for _,decoration in wallet:GetChildren() do
 if decoration:IsA("UICorner") or decoration:IsA("UIStroke") then decoration:Clone().Parent=purse end
end
local cardTemplate=panel:WaitForChild("DrawCardTemplate")
local walletIcon=(wallet:FindFirstChild("CoinIcon") or cardTemplate.Buy.CoinIcon):Clone()
walletIcon.AnchorPoint=Vector2.new(0,.5);walletIcon.Position=s(.045,.5);walletIcon.Size=s(.25,.85)
walletIcon.ScaleType=Enum.ScaleType.Fit;walletIcon.ZIndex=purse.ZIndex+1;walletIcon.Parent=purse
local amount=label(purse,"Value","",s(.30,.04),s(.64,.92),wallet.Value.TextColor3)
amount.Font=wallet.Value.Font
local home=create("ScrollingFrame",panel,"Boxes",{Position=s(.006,.105),Size=s(.988,.81),BackgroundTransparency=1,
 BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollBarThickness=4})
local notice=label(panel,"Notice","",s(.018,.92),s(.965,.075),white)
local detail=frame(panel,"Details",s(.015,.14),s(.97,.75))
local paper=c.Cream:Lerp(white,.45)
detail.BackgroundTransparency=0;detail.BackgroundColor3=paper;round(detail,white)
local detailTitle=label(detail,"Heading","",s(.02,.015),s(.60,.12))
detailTitle.Font=Enum.Font.GothamBlack;detailTitle.TextXAlignment=Enum.TextXAlignment.Left
local back=button(detail,"Back","돌아가기",s(.75,.025),s(.23,.12),paper)
local summary=label(detail,"Summary","",s(.025,.15),s(.95,.20))
summary.TextXAlignment=Enum.TextXAlignment.Left
local results=create("ScrollingFrame",detail,"Items",{Position=s(.025,.37),Size=s(.95,.42),
 BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new()})
create("UIListLayout",results,"Layout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
local quantity=button(detail,"Quantity","",s(.02,.82),s(.22,.16),paper)
local accept=button(detail,"ConfirmPurchase","",s(.26,.82),s(.72,.16),c.Accent)
local reelPage=frame(panel,"Reel",s(.012,.115),s(.976,.855))
reelPage.BackgroundTransparency=0;reelPage.BackgroundColor3=paper;round(reelPage,white)
local reelWash=create("UIGradient",reelPage,"Wash",{Rotation=90})
local reelTitle=label(reelPage,"BoxName","",s(.04,.035),s(.92,.13),nil,26)
reelTitle.Font=Enum.Font.GothamBlack
local reelHost=frame(reelPage,"Track",s(.025,.19),s(.95,.58))
local progressLabel=label(reelPage,"ProgressLabel","",s(.045,.80),s(.48,.09))
progressLabel.TextXAlignment=Enum.TextXAlignment.Left
local progressTrack=frame(reelPage,"ProgressBar",s(.045,.91),s(.56,.026))
progressTrack.BackgroundTransparency=0;progressTrack.BackgroundColor3=c.Ink:Lerp(white,.8)
create("UICorner",progressTrack,"Corner",{CornerRadius=UDim.new(1,0)})
local progressFill=frame(progressTrack,"Fill",s(0,0),s(0,1))
progressFill.BackgroundTransparency=0
create("UICorner",progressFill,"Corner",{CornerRadius=UDim.new(1,0)})
local skip=button(reelPage,"Skip","건너뛰기",s(.665,.81),s(.29,.135),white)
local reel=require(shared:WaitForChild("DrawReel")).new(reelHost)
local function updateProgress()
 local progress=math.clamp(reelHost:GetAttribute("Progress") or 0,0,1)
 progressFill.Size=s(progress,1)
 progressLabel.Text=string.format("진행률  %d%%",math.floor(progress*100+.5))
end
reelHost:GetAttributeChangedSignal("Progress"):Connect(updateProgress)

local award=frame(panel,"Result",s(.012,.115),s(.976,.855))
award.BackgroundColor3=white;award.BackgroundTransparency=0;round(award,white)
local resultWash=create("UIGradient",award,"Wash",{Rotation=90})
local acquired=label(award,"Heading","ITEM ACQUIRED",s(.13,.02),s(.74,.10),nil,26)
acquired.Font=Enum.Font.GothamBlack
local counter=label(award,"Counter","",s(.81,.035),s(.16,.06))
counter.TextXAlignment=Enum.TextXAlignment.Right
local art=picture(award,"Art",s(.29,.135),s(.42,.37))
local particles=frame(award,"Particles",s(.20,.13),s(.60,.38))
local badge=label(award,"New","NEW",s(.60,.145),s(.10,.075),c.Ink)
badge.BackgroundTransparency=0;badge.BackgroundColor3=c.Accent;badge.Font=Enum.Font.GothamBlack;round(badge,white)
local awardName=label(award,"Name","",s(.07,.49),s(.86,.105),nil,27)
awardName.Font=Enum.Font.GothamBlack
local awardRarity=label(award,"Rarity","",s(.37,.61),s(.26,.075))
awardRarity.Font=Enum.Font.GothamBlack;awardRarity.BackgroundTransparency=0;round(awardRarity,white)
local effect=label(award,"Effect","",s(.075,.70),s(.85,.11))
local finish=button(award,"Done","확인",s(.08,.835),s(.40,.13),c.Accent)
local inventoryButton=button(award,"Inventory","인벤토리 보기",s(.52,.835),s(.40,.13),white)
local inventoryRequested=panel:WaitForChild("OpenRaceInventory")
local cards={}
local data,selected,pending,receipt={},nil,nil,nil
local receiptOdds={}
local state,busy="Home",false
local alive=true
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
  local rate=odds.rarities[rarity] or 0
  if rate>0 then table.insert(entries,rarityNames[rarity].." "..percent(rate)) end
 end
 return table.concat(entries,separator)
end
local function setPage(page)
 state=page;home.Visible=page=="Home";detail.Visible=page=="Detail"
 reelPage.Visible=page=="Opening";award.Visible=page=="Result"
 notice.Visible=home.Visible or detail.Visible
end
local function addPreview(view,box)
 local model=models:FindFirstChild(box.ModelName)
 if not model then warn("Missing draw box model",box.ModelName);return end
 local world=create("WorldModel",view,"World",{})
 local copy=model:Clone();copy.Parent=world
 local bounds,extent=copy:GetBoundingBox()
 local camera=create("Camera",view,"Camera",{FieldOfView=32})
 local direction=Vector3.new(.8,.55,-1.3).Unit
 local orientation=CFrame.lookAt(bounds.Position+direction,bounds.Position)
 local half=extent*.5
 local function fit()
  local pixels=view.AbsoluteSize
  if pixels.X<=0 or pixels.Y<=0 then return end
  local tanY=math.tan(math.rad(camera.FieldOfView/2))
  local tanX=tanY*pixels.X/pixels.Y
  local distance=0
  for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
   local corner=bounds:VectorToWorldSpace(Vector3.new(x*half.X,y*half.Y,z*half.Z))
   distance=math.max(distance,corner:Dot(direction)+1.06*math.max(
    math.abs(corner:Dot(orientation.RightVector))/tanX,math.abs(corner:Dot(orientation.UpVector))/tanY))
  end end end
  camera.CFrame=CFrame.lookAt(bounds.Position+direction*math.max(distance,.1),bounds.Position)
 end
 view.CurrentCamera=camera;view:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit);fit()
end
local function refresh()
 if not alive then return end
 amount.Text=number(balance())
 for id,card in cards do
  local odds=data.BoxOdds and data.BoxOdds[id]
  for _,rarity in rarities do
   local row=card.Rates[rarity]
   local rate=odds and (odds.rarities[rarity] or 0)
   row.Visible=if rate~=nil then rate>0 else (card.Box.RarityWeights[rarity] or 0)>0
   row.Chance.Text=rate and percent(rate) or "…"
  end
  local retry=pending and pending.BoxId==id
  card.Buy.Text=retry and "직전 결과 확인" or number(card.Box.Price).." 코인"
  card.Buy.Amount.Text=retry and "결과 확인" or number(card.Box.Price)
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
 if not alive then return false end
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
 local card=cardTemplate:Clone()
 card.Name=box.BoxId;card.LayoutOrder=index;card.Visible=true
 local tint=box.ThemeColor
 card.Wash.Color=ColorSequence.new({
  ColorSequenceKeypoint.new(0,tint:Lerp(white,.91)),
  ColorSequenceKeypoint.new(.55,tint:Lerp(white,.67)),
  ColorSequenceKeypoint.new(1,tint:Lerp(white,.42)),
 })
 card.Outline.Color=tint:Lerp(white,.66)
 local title=card:FindFirstChild("Name")
 title.Text=box.DisplayName
 local field=card.PreviewField
 field.Halftone.ImageColor3=tint:Lerp(c.Ink,.32)
 card.Parent=home
 addPreview(field.Model,box)
 if box.Thumbnail~="" then
  local art=picture(field,"BoxArt",field.Model.Position,field.Model.Size)
  art.ZIndex=field.Model.ZIndex+1
  art.ImageRectOffset=Vector2.new(32,130)
  art.ImageRectSize=Vector2.new(960,764)
  local function showLoadedArt()
   field.Model.Visible=not art.IsLoaded
  end
  art:GetPropertyChangedSignal("IsLoaded"):Connect(showLoadedArt)
  art.Image=box.Thumbnail
  showLoadedArt()
 end
 local entries={}
 for i,rarity in rarities do
  local row=card.Rates.Template:Clone()
  row.Name=rarity;row.LayoutOrder=i;row.Label.Text=rarityNames[rarity]
  row.Dot.BackgroundColor3=rarityColors[rarity];row.Parent=card.Rates
  entries[rarity]=row
 end
 local buy=card.Buy
 buy.BackgroundColor3=tint:Lerp(white,.13)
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
local particleTweens={}
local function clearParticles()
 for image,tween in particleTweens do
  particleTweens[image]=nil;tween:Cancel();tween:Destroy();image:Destroy()
 end
end
local function celebrate(rarity)
 clearParticles()
 local tint=rarityColors[rarity] or c.Main
 local count=3+(table.find(rarities,rarity) or 1)
 for index=1,count do
  local angle=(index-.4)*2*math.pi/count
  local dx,dy=math.cos(angle),math.sin(angle)
  local spark=picture(particles,"Spark",s(.5+.10*dx,.5+.15*dy),s(.09,.17))
  spark.AnchorPoint=Vector2.new(.5,.5);spark.ImageColor3=tint
  spark.Image="rbxasset://textures/particles/sparkles_main.dds"
  local tween=Tween:Create(spark,TweenInfo.new(.48,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
   {Position=s(.5+.43*dx,.5+.44*dy),ImageTransparency=1,Rotation=35*dx})
  particleTweens[spark]=tween
  tween.Completed:Once(function()
   if particleTweens[spark]~=tween then return end
   particleTweens[spark]=nil;spark:Destroy();tween:Destroy()
  end)
  tween:Play()
 end
end
local function reveal(animate)
 if not alive or not visible() or not receipt then return end
 local id=receipt.Items[resultIndex]
 local item=items.ById[id]
 if not item then
  warn("Unknown item in confirmed draw receipt",id)
  setPage("Result");award:SetAttribute("RewardItemId",id)
  art.Visible=false;badge.Visible=false;awardName.Text=tostring(id)
  awardRarity.Visible=false;effect.Text="획득 기록은 인벤토리에서 확인할 수 있습니다."
 else
  setPage("Result");award:SetAttribute("RewardItemId",id)
  local tint=rarityColors[item.Rarity] or c.Main
  resultWash.Color=ColorSequence.new(white,tint:Lerp(white,.78))
  award.Outline.Color=tint
  art.Visible=true;items.applyIcon(art,item)
  -- The pre-purchase quote excludes owned items. A retry keeps that same quote.
  local first=table.find(receipt.Items,id)
  badge.Visible=receiptOdds[id]~=nil and first==resultIndex
  awardName.Text=item.DisplayName;effect.Text=item.Description
  awardRarity.Visible=true;awardRarity.Text=rarityNames[item.Rarity] or item.Rarity
  awardRarity.BackgroundColor3=tint:Lerp(white,.50);awardRarity.Outline.Color=tint
  if animate then celebrate(item.Rarity) end
 end
 counter.Text=#receipt.Items>1 and string.format("%d / %d",resultIndex,#receipt.Items) or ""
 finish.Text=resultIndex<#receipt.Items and "다음 아이템" or "확인"
end
local function presentReceipt()
 local confirmed=receipt
 local box=items.Draw.ById[confirmed.BoxId]
 if not box or not items.ById[confirmed.Items[1]] then reveal(false);return end
 setPage("Opening")
 reelTitle.Text=box.DisplayName
 reelWash.Color=ColorSequence.new(white,box.ThemeColor:Lerp(white,.64))
 reelPage.Outline.Color=box.ThemeColor;progressFill.BackgroundColor3=box.ThemeColor
 updateProgress()
 reel:play(confirmed.Items[1],receiptOdds,function()
  if receipt==confirmed and state=="Opening" then reveal(true) end
 end)
end
skip.Activated:Connect(function()
 if state=="Opening" and visible() then reel:skip() end
end)
local function dismiss()
 clearParticles();reel:cancel();receipt=nil;receiptOdds={};resultIndex=1
 award:SetAttribute("RewardItemId",nil)
 setPage("Home");notice.Text="인벤토리에서 레이스 아이템을 장착할 수 있습니다.";refresh()
end
finish.Activated:Connect(function()
 if state~="Result" or not receipt then return end
 if resultIndex<#receipt.Items then resultIndex+=1;reveal(true);return end
 dismiss()
end)
inventoryButton.Activated:Connect(function()
 if state~="Result" or not receipt then return end
 dismiss();inventoryRequested:Fire()
end)
accept.Activated:Connect(function()
 if busy or state~="Detail" or not selected or not accept.Interactable then return end
 if not pending then
  local odds=data.BoxOdds and data.BoxOdds[selected.BoxId]
  if not odds or odds.remaining<count or balance()<items.Draw.price(selected,count) then refresh();return end
  pending={Id=Http:GenerateGUID(false),BoxId=selected.BoxId,Count=count,Revision=data.Revision,Odds=table.clone(odds.items)}
 end
 busy=true;notice.Text="구매를 확인하고 있습니다…";refresh()
 local ok,result=pcall(remote.InvokeServer,remote,"RaceDraw",pending.Id,{BoxId=pending.BoxId,Count=pending.Count,Revision=pending.Revision})
 if not alive then return end
 busy=false
 if not ok or type(result)~="table" then notice.Text="응답이 지연되었습니다. 직전 결과를 확인하세요.";refresh();return end
 if result.BoxOdds then data=result end
 if not result.Ok then
  if not table.find({"Busy","NotReady","RateLimited","SavePending"},result.Code) then pending=nil end
  if result.Code=="StaleDraw" and not result.BoxOdds then data={};loadQuotes() end
  if not alive then return end
  if state=="Detail" then showDetail(selected) end
  notice.Text=errors[result.Code] or "구매를 완료하지 못했습니다.";refresh();return
 end
 if result.BoxId~=pending.BoxId or type(result.Items)~="table" or #result.Items~=pending.Count then
  warn("Incomplete confirmed draw receipt",pending.BoxId)
  notice.Text="직전 요청의 결과를 다시 확인하세요.";refresh();return
 end
 receiptOdds=pending.Odds;pending=nil;receipt=result;resultIndex=1;refresh()
 if visible() then presentReceipt() end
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
local shown=false
local function navigation()
 if not alive then return end
 fitLayout(gui.AbsoluteSize)
 local show=visible()
 if show==shown then return end
 shown=show
 if not show then
  reel:cancel();clearParticles()
  return
 end
 if receipt then reveal(false)
 elseif pending then count=pending.Count;showDetail(items.Draw.ById[pending.BoxId]);notice.Text="직전 요청의 결과를 확인하세요."
 elseif not busy then setPage("Home");loadQuotes() end
end
local connections={}
local function teardown()
 if not alive then return end
 alive=false
 for _,connection in connections do connection:Disconnect() end
 clearParticles();reel:destroy()
 for _,object in {header,currency,purse,home,notice,detail,reelPage,award} do object:Destroy() end
end
table.insert(connections,script.Destroying:Once(teardown))
table.insert(connections,panel.Destroying:Once(teardown))
table.insert(connections,gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() fitLayout(gui.AbsoluteSize) end))
table.insert(connections,panel:GetPropertyChangedSignal("Visible"):Connect(navigation))
table.insert(connections,shop:GetPropertyChangedSignal("Visible"):Connect(navigation))
table.insert(connections,gui:GetPropertyChangedSignal("Enabled"):Connect(navigation))
table.insert(connections,player:GetAttributeChangedSignal("RaceEarnedCoins"):Connect(function()
 data.Balance=player:GetAttribute("RaceEarnedCoins");refresh()
end))
setPage("Home");refresh();navigation()
