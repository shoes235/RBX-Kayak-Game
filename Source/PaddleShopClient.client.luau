local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local Catalog=require(shared:WaitForChild("ShopCatalog"))
local Emotes=require(shared:WaitForChild("VictoryEmoteData"))
local Renderer=require(shared:WaitForChild("VictoryRenderer"))
local PreviewCamera=require(shared:WaitForChild("ShopPreviewCamera"))
local ShopVisual=require(shared:WaitForChild("ShopVisualConfig"))
local PaddlePreview=require(shared:WaitForChild("PaddleAnimationPreview"))
local PaddleAnimations=require(shared:WaitForChild("PaddleAnimationData"))
local VisualConfig=require(shared:WaitForChild("VisualConfig"))
local raceItems=require(shared:WaitForChild("ItemConfig"))
local inventoryCategories=table.clone(Catalog.Categories)
table.insert(inventoryCategories,{Id="RaceItem",Name="레이스 아이템"})
local raceCards={}
for _,item in raceItems.Items do
 raceCards[item.ItemId]={Id=item.ItemId,Name=item.DisplayName,Category="RaceItem",Rarity=item.Rarity,Gear=item}
end
local remote=shared:WaitForChild("ShopRequest")
local player=Players.LocalPlayer
local shop=player.PlayerGui:WaitForChild("SessionHUD"):WaitForChild("ShopPopup")
local categories=shop:WaitForChild("Categories")
local drawTab=categories:FindFirstChild("Draw")
if not drawTab then
 drawTab=categories.Daily:Clone()
 drawTab.Name="Draw";drawTab.Text="DRAW"
 categories.CanvasSize=UDim2.new();categories.AutomaticCanvasSize=Enum.AutomaticSize.None
 local gap=categories.UIListLayout.Padding
 for index,button in {categories.Daily,drawTab,categories.Inventory,categories.Cash} do
  button.LayoutOrder=index
  button.Size=UDim2.new((1-3*gap.Scale)/4,-math.ceil(3*gap.Offset/4),button.Size.Y.Scale,button.Size.Y.Offset)
 end
 categories.Daily.Text="SHOP";drawTab.Parent=categories
end
local drawPanel=shop:WaitForChild("DrawPanel")
drawPanel.Visible=false
local details=shop:WaitForChild("Details")
local assets=shared:WaitForChild("ShopAssets")
local selected,busy,pending=nil,false,nil
local tab,showOwned="Daily",false
local rotation
local inventory={Owned={},Equipped={}}
local rows={}
local inventoryTools=shop:WaitForChild("InventoryTools")
local filterIndex=0
local function matchesInventory(item)
 local category=inventoryCategories[filterIndex]
 local query=string.lower(inventoryTools.Search.Text):match("^%s*(.-)%s*$")
 return (not category or item.Category==category.Id) and (query=="" or string.find(string.lower(item.Name),query,1,true)~=nil)
end
local dailyPanel=shop:WaitForChild("DailyProducts")
local dailyRows={}
for index=1,8 do dailyRows[index]=dailyPanel:WaitForChild("Slot"..index) end
local emotePreviews={}
local fittedPreviews={}
local animationTracks={}
local rotatingPreviews={}
local paddlePreviews={}
local previewRig
do
 local character=player.Character or player.CharacterAdded:Wait()
 local humanoid=character:WaitForChild("Humanoid")
 local ok,rig=pcall(function() return Players:CreateHumanoidModelFromDescriptionAsync(humanoid:GetAppliedDescription(),Enum.HumanoidRigType.R6) end)
 if ok then previewRig=rig else warn("Shop avatar preview unavailable",rig) end
end
local messages={
 Saved="Saved",SessionOnly="장착·구매 완료 (Studio 세션 한정)",
 SavePending="저장 재시도 중입니다. 재접속 전 Saved를 확인하세요.",
 Busy="저장 중입니다. 잠시 후 다시 시도하세요.",NotReady="데이터 준비 중입니다.",
 Owned="이미 보유한 상품입니다.",InsufficientCoins="코인이 부족합니다.",
 AssetPending="외형 검토 중인 상품입니다.",Unavailable="판매 중이 아닙니다.",
 PaymentUnavailable="결제가 아직 준비되지 않았습니다.",NotOwned="보유하지 않은 상품입니다.",
 RateLimited="잠시 후 다시 시도하세요.",ShopUnavailable="상점 목록을 불러오는 중입니다.",
 RotationExpired="판매 시간이 종료되었습니다.",NotInDailyShop="오늘 판매하는 상품이 아닙니다.",
 InvalidItem="더 이상 판매하지 않는 상품입니다.",
}
messages.LoadoutFull="다른 아이템을 해제하면 이 아이템을 장착할 수 있습니다."
messages.AlreadyEquipped="이미 장착한 아이템입니다."
messages.NotEquipped="장착 중인 아이템이 아닙니다."
local racePreview=shop.Products.Template.Thumbnail:Clone()
racePreview.Name="RaceItemIcon";racePreview.ScaleType=Enum.ScaleType.Fit
racePreview.AnchorPoint=details.Preview.AnchorPoint
racePreview.Position=details.Preview.Position;racePreview.Size=details.Preview.Size
racePreview.ZIndex=details.Preview.ZIndex+1
racePreview.Visible=false;racePreview.Parent=details
local function clearPreview()
 racePreview.Visible=false
 if paddlePreviews[details.Preview] then paddlePreviews[details.Preview]:destroy();paddlePreviews[details.Preview]=nil end
 if emotePreviews[details.Preview] then emotePreviews[details.Preview].Renderer:destroy();emotePreviews[details.Preview]=nil end
 if animationTracks[details.Preview] then animationTracks[details.Preview]:Stop();animationTracks[details.Preview]=nil end
 details.Preview.World:ClearAllChildren()
 rotatingPreviews[details.Preview]=nil;fittedPreviews[details.Preview]=nil
end
local function isCurrent()
 local now=workspace:GetServerTimeNow()
 return rotation and now>=rotation.StartsAt and now<rotation.EndsAt
end
local function onSale(id)
 return isCurrent() and table.find(rotation.ItemIds,id)~=nil
end
local function preview(view,item,cashPreviewMode)
 if paddlePreviews[view] then paddlePreviews[view]:destroy();paddlePreviews[view]=nil end
 if emotePreviews[view] then emotePreviews[view].Renderer:destroy();emotePreviews[view]=nil end
 if animationTracks[view] then animationTracks[view]:Stop();animationTracks[view]=nil end
 rotatingPreviews[view]=nil
 fittedPreviews[view]=nil
 view.World:ClearAllChildren()
 local camera=view:FindFirstChild("PreviewCamera")
 if not camera then camera=Instance.new("Camera");camera.Name="PreviewCamera";camera.FieldOfView=35;camera.Parent=view end
 view.CurrentCamera=camera
 local profile=ShopVisual.profile(item)
 fittedPreviews[view]=profile
 camera.FieldOfView=profile.FOV
 view.Ambient=profile.Ambient or ShopVisual.Ambient
 view.LightColor=ShopVisual.LightColor;view.LightDirection=ShopVisual.LightDirection
 if item.PaddleAnimationId then
  local rig=previewRig
  local visualAssets=shared:FindFirstChild("VisualAssets")
  local paddle=assets:FindFirstChild("DefaultPaddle")
  if rig and paddle and visualAssets then
   paddlePreviews[view]=PaddlePreview.new(view.World,rig,paddle,visualAssets.Animations,VisualConfig,item.PaddleAnimationId)
   camera.CFrame=CFrame.lookAt(Vector3.new(0,2,-14),Vector3.new(0,0,0))
  end
  return
 end
 if item.VictoryId then
  local pack=shared:FindFirstChild("VictoryAssets")
  local rig=pack and pack:FindFirstChild("RigR6") or previewRig
  if not pack or not rig then return end
  local cleanRig
  if cashPreviewMode then
   cleanRig=rig:Clone()
   for _,child in cleanRig:GetChildren() do
    if child:IsA("Accessory") then child:Destroy() end
   end
   rig=cleanRig
  end
  local duo=item.Mode=="Duo"
  local renderer=Renderer.new(view.World,duo and {rig,rig} or {rig},pack,CFrame.identity,true)
  if cleanRig then cleanRig:Destroy() end
  renderer.fixedOrientation=true
  renderer:update(item.VictoryId,1.2)
  camera.CFrame=CFrame.lookAt(Vector3.new(0,3,duo and -19 or -14),Vector3.new(0,3,0))
  emotePreviews[view]={Renderer=renderer,Id=item.VictoryId,Time=1.2}
  return
 end
 local previewAssets=shared:FindFirstChild("ShopPreviews")
 local model=previewAssets and previewAssets:FindFirstChild(item.Asset) or assets:FindFirstChild(item.Asset)
 local animation=model and model:IsA("Animation") and model or nil
 local source=animation and (previewRig or player.Character) or model
 if not source or not source:IsA("Model") then return end
 local archivable=source.Archivable
 source.Archivable=true
 local clone=source:Clone()
 source.Archivable=archivable
 for _,v in clone:GetDescendants() do
  if v:IsA("LuaSourceContainer") then v:Destroy()
  elseif v:IsA("BasePart") then v.Anchored=not animation or v.Name=="HumanoidRootPart";v.CanCollide=false end
 end
 clone.Parent=view.World
 if animation then clone:PivotTo(CFrame.identity) end
 local cf,size=clone:GetBoundingBox()
 local distance=math.max(size.X,size.Y,size.Z,2)*1.8
 local offset=animation and Vector3.new(0,0,-distance) or Vector3.new(distance*.65,distance*.55,distance)
 camera.CFrame=CFrame.lookAt(cf.Position+offset,cf.Position)
 if not animation and item.Category~="Victory" and item.Category~="Emote" then
  rotatingPreviews[view]={Model=clone,Base=clone:GetPivot(),Center=cf.Position,Angle=0,Profile=profile}
 end
 if animation then
  local humanoid=clone:FindFirstChildOfClass("Humanoid")
  if humanoid then humanoid.AutoRotate=false end
  local animator=humanoid and humanoid:FindFirstChildOfClass("Animator")
  if animator then
   local ok,track=pcall(function() return animator:LoadAnimation(animation) end)
   if ok then
    track.Looped=true;track:Play();animationTracks[view]=track
    if not shop.Visible or not shop.Parent.Enabled then track:AdjustSpeed(0) end
   else warn("Shop animation preview failed",item.Id,track) end
  end
 end
end
local function closeDetails()
 pending=nil;shop.Confirmation.Visible=false;details.Visible=false;clearPreview()
end
local Cash=require(shared.CashShopConfig)
local cashPanel=shop:WaitForChild("CashProducts")
local marketplace=game:GetService("MarketplaceService")
local tweens=game:GetService("TweenService")
local info,passes={},{}
local prompt
local function price(item)
 if not item.Enabled then return "Coming Soon" end
 local data=info[item.Id]
 return data and data.IsForSale and type(data.PriceInRobux)=="number" and ("\u{E002} "..data.PriceInRobux) or "Unavailable"
end
local function cashPreview(view,item)
 local source=item.PreviewId and Catalog.ById[item.PreviewId]
 if not source and item.Asset then
  for _,entry in Catalog.Items do if entry.Asset==item.Asset then source=entry;break end end
 end
 if source then preview(view,source,true);return #view.World:GetChildren()>0 end
 return false
end
local normalActionColor=details.Action.BackgroundColor3
local function sizeCashText()
 local compact=workspace.CurrentCamera.ViewportSize.X<650
 for _,item in Cash.Products do
  local card=cashPanel[item.Id]
  card.NameLabel.TextSize=compact and 26 or 16
  card.Price.TextSize=compact and 24 or 16
  card.NameLabel.Size=UDim2.new(1,-10,0,compact and 29 or 23)
  card.NameLabel.Position=UDim2.fromOffset(5,compact and 108 or 113)
 end
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(sizeCashText)
sizeCashText()
local render
local function choose(id)
 local cash=Cash.ById[id]
 if cash then
  clearPreview();selected=id
  details.CashIcon.Text=cash.Coins and "" or cash.Icon
  for i=1,4 do details.CashIcon["CoinPile"..i].Visible=Cash.Products[i]==cash end
  details.CashIcon.Visible=not cashPreview(details.Preview,cash)
  details.Visible=true
  local scale=details:FindFirstChildOfClass("UIScale") or Instance.new("UIScale",details)
  scale.Scale=.95;tweens:Create(scale,TweenInfo.new(.2,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
  render();return
 end
 details.CashIcon.Visible=false
 local race=raceCards[id]
 if race then
  clearPreview();selected=id
  racePreview.Visible=raceItems.applyIcon(racePreview,race.Gear)
  details.Visible=true;render();return
 end
 if not Catalog.ById[id] then return end
 clearPreview();selected=id
 preview(details.Preview,Catalog.ById[id])
 details.Visible=true;render()
end
for _,item in Cash.Products do
 local card=cashPanel[item.Id]
 card.Activated:Connect(function() if not busy then choose(item.Id) end end)
 local function scale(value)
  tweens:Create(card.StickerScale,TweenInfo.new(.12),{Scale=value}):Play()
 end
 card.MouseEnter:Connect(function() scale(1.03) end)
 card.MouseLeave:Connect(function() scale(1) end)
 card.MouseButton1Down:Connect(function() scale(.98) end)
 card.MouseButton1Up:Connect(function() scale(1) end)
end
local cashBuilt=false
local function fillCard(row,id)
 if row:GetAttribute("ItemId")==id then return end
 row:SetAttribute("ItemId",id)
 row.Preview.World:ClearAllChildren();row.Thumbnail.Visible=false
 local item=Catalog.ById[id] or raceCards[id]
 row.NameLabel.Text=item and item.Name or "판매 종료된 상품"
 row.Rarity.Text=item and item.Rarity or ""
 local style=ShopVisual.Rarities[item and item.Rarity] or ShopVisual.Rarities.Common
 row.BackgroundColor3=Color3.fromHex(style.Card)
 row.Rarity.BackgroundColor3=Color3.fromHex(style.Badge)
 local tierCount=table.find(raceItems.Draw.Rarities,item and item.Rarity) or 0
 local marks=row.Rarity:FindFirstChild("TierMarks")
 if marks then
  for tier=1,5 do marks["Mark"..tier].Visible=tier<=tierCount end
 end
 row.Sparkle.Visible=style.Shine==true
 row.NameLabel.TextColor3=ShopVisual.Ink;row.Price.TextColor3=ShopVisual.Ink
 local badge=row.Rarity.BackgroundColor3
 row.Rarity.TextColor3=(badge.R*.299+badge.G*.587+badge.B*.114)>.58 and Color3.fromRGB(36,48,71) or Color3.new(1,1,1)
 if item and item.Gear then
  row.Price.Text=item.Gear.Category
  row.Thumbnail.Visible=raceItems.applyIcon(row.Thumbnail,item.Gear)
  row.PreviewText.Visible=false
  return
 end
 row.Price.Text=item and (item.Default and "기본 지급" or tostring(item.Price).." 코인") or "Unavailable"
 row.PreviewText.Text=item and item.PaddleAnimationId and not PaddleAnimations.isReady(PaddleAnimations.ById[item.Id]) and "모션 검증 대기"
  or item and item.Asset=="" and not item.VictoryId and not item.PaddleAnimationId and item.Name or ""
 row.PreviewText.Visible=row.PreviewText.Text~=""
 if item then
  if item.Thumbnail~="" then
   row.Thumbnail.Image=item.Thumbnail
   row.Thumbnail.ImageRectSize=item.ThumbnailRectSize or Vector2.zero
   row.Thumbnail.ImageRectOffset=item.ThumbnailRectOffset or Vector2.zero
   row.Thumbnail.Visible=true
  else preview(row.Preview,item) end
 end
end
for _,row in dailyRows do
 row.Activated:Connect(function()
  local id=row:GetAttribute("ItemId")
  if id and not busy then choose(id) end
 end)
end
local function rowFor(id)
 if rows[id] then return rows[id] end
 local row=shop.Products.Template:Clone();row.Name=id
 fillCard(row,id)
 row.Parent=shop.Products;rows[id]=row
 row.Activated:Connect(function() if not busy then choose(id) end end)
 return row
end
local function showcaseOrder(ids)
 local ordered={}
 local slots={Kayak={1},Paddle={2,3},Mixed={4,5,6,7,8}}
 local counts={}
 for _,id in ids do
  local item=Catalog.ById[id]
  local category=item and item.Category
  if category=="Victory" or category=="Emote" or category=="Aura" or category=="Trail" or category=="PaddleAnimation" then category="Mixed" end
  local index=(counts[category] or 0)+1
  if slots[category] and slots[category][index] then
   counts[category]=index;ordered[slots[category][index]]=id
  end
 end
 return ordered
end
render=function()
 local encoded=player:GetAttribute("ShopInventory")
 if encoded then inventory=Http:JSONDecode(encoded) end
 for _,row in rows do row.Visible=false end
 for _,row in dailyRows do row.Visible=false end
 local ids={}
 if showOwned then
  for _,item in Catalog.Items do if inventory.Owned[item.Id] and matchesInventory(item) then table.insert(ids,item.Id) end end
  for _,gear in raceItems.Items do
   if inventory.RaceOwned and inventory.RaceOwned[gear.Id] and matchesInventory(raceCards[gear.ItemId]) then
    table.insert(ids,gear.ItemId)
   end
  end
 elseif tab=="Daily" and isCurrent() then
  ids=showcaseOrder(rotation.ItemIds)
 end
 local visibleCount=0
 for order,id in ids do
  visibleCount+=1
  local row=tab=="Daily" and not showOwned and dailyRows[order] or rowFor(id)
  fillCard(row,id)
  local item=Catalog.ById[id]
  row.LayoutOrder=order;row.Visible=true
  local race=raceCards[id]
  if race then
   local slot=table.find(inventory.RaceLoadout or {},race.Gear.Id)
   row.State.Text=slot and string.format("장착 %d",slot) or "보유"
  else
   row.State.Text=item and inventory.Equipped[item.Category]==id and "장착 중"
    or inventory.Owned[id] and "Owned" or item and item.Active and "" or "Unavailable"
  end
 end
 shop.VictoryRandom.Visible=showOwned
 shop.VictoryRandom.Text=inventory.VictoryRandom and "승리 랜덤: 켜짐" or "승리 랜덤: 꺼짐"
 cashPanel.Visible=tab=="Cash"
 if cashPanel.Visible and not cashBuilt then
  cashBuilt=true
  for _,item in Cash.Products do
   local card=cashPanel[item.Id]
   card.PreviewText.Visible=not cashPreview(card.Preview,item)
  end
 end
 drawPanel.Visible=tab=="Draw"
 shop.Notice.Visible=not drawPanel.Visible
 shop.Empty.Visible=visibleCount==0 and not cashPanel.Visible and not drawPanel.Visible
 shop.Empty.Text=showOwned and "표시할 보유 아이템이 없습니다."
  or tab=="Cash" and "No cash shop items are available yet."
  or isCurrent() and "현재 판매 가능한 상품이 없습니다." or "오늘의 상품을 불러오는 중입니다."
 dailyPanel.Visible=tab=="Daily" and not showOwned and visibleCount>0
 shop.Products.Visible=not dailyPanel.Visible and visibleCount>0
 inventoryTools.Visible=showOwned
 shop.RotationTimer.Visible=tab=="Daily"
 for _,name in {"Daily","Draw","Inventory","Cash"} do
  local button=shop.Categories[name]
  button.BackgroundColor3=button:GetAttribute(name==tab and "SelectedColor" or "IdleColor")
  button.TextColor3=button:GetAttribute(name==tab and "SelectedTextColor" or "IdleTextColor") or button.TextColor3
 end
 if not selected then return end
 local cash=Cash.ById[selected]
 details.Action.BackgroundColor3=cash and Color3.fromHex("58D68D") or normalActionColor
 if cash then
  details.ProductName.Text=cash.Name;details.Description.Text=cash.Description
  details.Rarity.Text=cash.Badge;details.Rarity.TextColor3=Color3.fromHex(cash.Coins and "FFD447" or "A064E8")
  details.Price.Text=price(cash)
  details.Action.Text=passes[cash.Id] and "Owned" or details.Price.Text
  details.Action.Active=not busy and not prompt and not passes[cash.Id] and info[cash.Id]~=nil and info[cash.Id].IsForSale==true
  details.Action.Visible=true;details.BuyEquip.Visible=false;return
 end
 local race=raceCards[selected]
 if race then
  local gear=race.Gear
  local loadout=inventory.RaceLoadout or {}
  details.ProductName.Text=gear.DisplayName
  details.Rarity.Text=gear.Rarity;details.Rarity.TextColor3=Catalog.Rarities[gear.Rarity]
  details.Description.Text=gear.Description
  details.Price.Text=string.format("장착 %d / %d",#loadout,raceItems.LoadoutLimit)
  details.Action.Text=table.find(loadout,gear.Id) and "해제" or "장착"
  details.Action.Active=not busy and inventory.RaceOwned~=nil and inventory.RaceOwned[gear.Id]==true
  details.Action.Visible=true;details.BuyEquip.Visible=false
  return
 end
 local item=Catalog.ById[selected]
 if not item then closeDetails();return end
 details.ProductName.Text=item.Name
 details.Rarity.Text=item.Rarity;details.Rarity.TextColor3=Catalog.Rarities[item.Rarity]
 details.Description.Text=item.Description..(item.Mode=="Duo" and " · 2인 협동" or "")
 details.Price.Text=item.Default and "기본 지급" or tostring(item.Price).." 코인"
 local owned=inventory.Owned[selected]
 local available=owned or onSale(selected) and item.Active
 details.Action.Visible=true
 details.Action.Text=owned and (inventory.Equipped[item.Category]==selected and "해제" or "장착") or available and "구매" or "판매 종료"
 details.Action.Active=not busy and available
 details.BuyEquip.Visible=not owned and available
 details.BuyEquip.Active=not busy and available
end
local function finished(purchased)
 prompt=nil;shop.Notice.Text=purchased and "Confirming your purchase..." or "Purchase canceled.";render()
end
marketplace.PromptProductPurchaseFinished:Connect(function(uid,id,ok)
 if uid==player.UserId and prompt and prompt.ProductId==id then finished(ok) end
end)
marketplace.PromptGamePassPurchaseFinished:Connect(function(owner,id,ok)
 if owner==player and prompt and prompt.PassId==id then
  local item=prompt;finished(ok)
  local checked,owned=pcall(marketplace.UserOwnsGamePassAsync,marketplace,player.UserId,id)
  if checked then passes[item.Id]=owned;render() end
 end
end)
player:GetAttributeChangedSignal("CashShopNotice"):Connect(function() shop.Notice.Text=player:GetAttribute("CashShopNotice") or "" end)
task.defer(function()
 for _,item in Cash.Products do
  if item.Enabled then
   local ok,data=pcall(marketplace.GetProductInfoAsync,marketplace,item.PassId or item.ProductId,item.PassId and Enum.InfoType.GamePass or Enum.InfoType.Product)
   if ok then info[item.Id]=data else warn("Cash price lookup failed",item.Id,data) end
   if item.PassId then
    local checked,owned=pcall(marketplace.UserOwnsGamePassAsync,marketplace,player.UserId,item.PassId)
    if checked then passes[item.Id]=owned end
   end
   cashPanel[item.Id].Price.Text=passes[item.Id] and "Owned" or price(item);render()
  end
 end
end)
local function readRotation()
 local encoded=shared:GetAttribute("DailyShopRotation")
 local nextRotation=encoded and Http:JSONDecode(encoded) or nil
 if not rotation or not nextRotation or rotation.RotationID~=nextRotation.RotationID then
  if tab=="Daily" then closeDetails();shop.Products.CanvasPosition=Vector2.zero end
 end
 rotation=nextRotation;render()
end
local function setTab(value)
 tab=value;showOwned=value=="Inventory";closeDetails()
 shop.Products.CanvasPosition=Vector2.zero;render()
end
local openRaceInventory=drawPanel:FindFirstChild("OpenRaceInventory") or Instance.new("BindableEvent")
openRaceInventory.Name="OpenRaceInventory"
local function showRaceInventory()
 filterIndex=#inventoryCategories
 inventoryTools.Filter.Text="필터: "..inventoryCategories[filterIndex].Name
 inventoryTools.Search.Text=""
 setTab("Inventory")
end
openRaceInventory.Event:Connect(showRaceInventory)
inventoryTools:WaitForChild("RaceDeckButton").Activated:Connect(showRaceInventory)
openRaceInventory.Parent=drawPanel
shop.Categories.Daily.Activated:Connect(function() setTab("Daily") end)
drawTab.Activated:Connect(function() setTab("Draw") end)
shop.Categories.Cash.Activated:Connect(function() setTab("Cash") end)
shop.Categories.Inventory.Activated:Connect(function() setTab("Inventory") end)
inventoryTools.Search:GetPropertyChangedSignal("Text"):Connect(function() shop.Products.CanvasPosition=Vector2.zero;render() end)
local function cycleFilter()
 filterIndex=(filterIndex+1)%(#inventoryCategories+1)
 inventoryTools.Filter.Text="필터: "..(inventoryCategories[filterIndex] and inventoryCategories[filterIndex].Name or "전체")
 shop.Products.CanvasPosition=Vector2.zero;render()
end
inventoryTools.Filter.Activated:Connect(cycleFilter)
local function send(action,id,equip)
 if busy then return end
 busy=true;render();shop.Notice.Text="처리 중..."
 local ok,result=pcall(function() return remote:InvokeServer(action,id,equip) end)
 busy=false
 shop.Notice.Text=ok and (messages[result.Code] or result.Code) or "응답을 받지 못했습니다. 보유 상태를 확인하고 다시 시도하세요."
 render()
end
local function purchase(equip)
 if busy or not selected or not onSale(selected) then return end
 local item=Catalog.ById[selected]
 if not item or not item.Active then return end
 pending={Id=selected,Equip=equip,RotationID=rotation.RotationID}
 shop.Confirmation.Message.Text=item.Name.." · "..item.Price.." 코인\n구매"..(equip and " 후 장착" or "").."하시겠습니까?"
 shop.Confirmation.Visible=true
end
details.Action.Activated:Connect(function()
 if busy or not selected then return end
 local cash=Cash.ById[selected]
 if cash then
  if not details.Action.Active or prompt or not cash.Enabled then return end
  busy=true;render()
  local ok,result=pcall(remote.InvokeServer,remote,"CashBuy",cash.Id)
  if ok and result.Ok then
   prompt=cash
   if cash.PassId and result.PassId==cash.PassId then ok=pcall(marketplace.PromptGamePassPurchase,marketplace,player,cash.PassId)
   elseif cash.ProductId and result.ProductId==cash.ProductId then ok=pcall(marketplace.PromptProductPurchase,marketplace,player,cash.ProductId)
   else ok=false end
   if not ok then prompt=nil end
  end
  if not ok or not result.Ok then shop.Notice.Text="Could not start the purchase. Please try again." end
  busy=false;render();return
 end
 local race=raceCards[selected]
 if race then
  local equipped=table.find(inventory.RaceLoadout or {},race.Gear.Id)
  send(equipped and "UnequipRaceItem" or "EquipRaceItem",race.Gear.Id,false)
  return
 end
 if inventory.Owned[selected] then
  local item=Catalog.ById[selected]
  send(inventory.Equipped[item.Category]==selected and "Unequip" or "Equip",selected,false)
 else purchase(false) end
end)
details.BuyEquip.Activated:Connect(function() purchase(true) end)
details.Close.Activated:Connect(closeDetails)
shop.Confirmation.Cancel.Activated:Connect(function() pending=nil;shop.Confirmation.Visible=false end)
shop.Confirmation.Accept.Activated:Connect(function()
 local p=pending;pending=nil;shop.Confirmation.Visible=false
 if p and onSale(p.Id) and rotation.RotationID==p.RotationID then send("Buy",p.Id,p.Equip)
 elseif p then shop.Notice.Text=messages.RotationExpired end
end)
shop.VictoryRandom.Activated:Connect(function() send("Random","Victory",not inventory.VictoryRandom) end)
local function pausePreviews()
 local visible=shop.Visible and shop.Parent.Enabled
 if not visible then
  closeDetails()
  for _,renderer in paddlePreviews do renderer:update(0,false) end
 end
 for view,track in animationTracks do
  if view:IsDescendantOf(shop) then track:AdjustSpeed(visible and 1 or 0) else animationTracks[view]=nil end
 end
end
shop:GetPropertyChangedSignal("Visible"):Connect(pausePreviews)
shop.Parent:GetPropertyChangedSignal("Enabled"):Connect(pausePreviews)
player:GetAttributeChangedSignal("ShopInventory"):Connect(render)
player:GetAttributeChangedSignal("ShopSavePending"):Connect(function()
 if Run:IsStudio() and player:GetAttribute("ShopSavePending")==false and not busy then
  shop.Notice.Text=player:GetAttribute("DataStatus")=="SessionOnly" and "Applied to this Studio session only" or "Saved"
 end
end)
shared:GetAttributeChangedSignal("DailyShopRotation"):Connect(readRotation)
local lastSecond,wasCurrent
Run.Heartbeat:Connect(function()
 local seconds=math.floor(workspace:GetServerTimeNow())
 if seconds==lastSecond then return end
 lastSecond=seconds
 local current=isCurrent()
 if current~=wasCurrent then
  wasCurrent=current
  if not current and tab=="Daily" then closeDetails() end
  render()
 end
 shop.RotationTimer.Visible=not showOwned and tab=="Daily"
 local left=rotation and math.max(0,math.ceil(rotation.EndsAt-workspace:GetServerTimeNow())) or 0
 shop.RotationTimer.Text=current and string.format("다음 상품 갱신까지 %02d:%02d:%02d",math.floor(left/3600),math.floor(left/60)%60,left%60)
  or "상품 갱신 중..."
end)
local function previewVisible(view)
 if not view:IsDescendantOf(shop) or not shop.Visible or not shop.Parent.Enabled then return false end
 local ancestor=view
 while ancestor~=shop do
  if ancestor:IsA("GuiObject") and not ancestor.Visible then return false end
  ancestor=ancestor.Parent
 end
 return true
end
Run.PreSimulation:Connect(function(dt)
 if not shop.Visible or not shop.Parent.Enabled then return end
 for view,track in animationTracks do
  local speed=previewVisible(view) and 1 or 0
  if track.Speed~=speed then track:AdjustSpeed(speed) end
 end
 for view,renderer in paddlePreviews do
  if not renderer.model.Parent or not view:IsDescendantOf(shop) then
   renderer:destroy();paddlePreviews[view]=nil
  else
   local visible=shop.Visible
   local ancestor=view
   while visible and ancestor~=shop do
    if ancestor:IsA("GuiObject") and not ancestor.Visible then visible=false end
    ancestor=ancestor.Parent
   end
   renderer:update(dt,visible)
  end
 end
 for view,entry in rotatingPreviews do
  if not entry.Model.Parent or not view:IsDescendantOf(shop) then
   rotatingPreviews[view]=nil
  else
   local visible=shop.Visible
   local ancestor=view
   while visible and ancestor~=shop do
    if ancestor:IsA("GuiObject") and not ancestor.Visible then visible=false end
    ancestor=ancestor.Parent
   end
   if visible then
    entry.Angle=(entry.Angle+math.rad(entry.Profile.Rotation or 12)*dt)%(math.pi*2)
    local angle=entry.Profile.Swing and math.sin(entry.Angle)*math.rad(entry.Profile.Swing) or entry.Angle
    entry.Model:PivotTo(CFrame.new(entry.Center)*CFrame.Angles(0,angle,0)*CFrame.new(-entry.Center)*entry.Base)
   end
  end
 end
 for view,entry in emotePreviews do
  if not view:IsDescendantOf(shop) then entry.Renderer:destroy();emotePreviews[view]=nil
  elseif previewVisible(view) then
   entry.Time=(entry.Time+dt)%Emotes.ById[entry.Id].Duration
   entry.Renderer:update(entry.Id,entry.Time)
  end
 end
end)
Run.PreRender:Connect(function()
 if not shop.Visible or not shop.Parent.Enabled then return end
 if tab=="Cash" then
  local alpha=.7+.15*math.sin(os.clock()*2)
  for _,item in Cash.Products do if item.Coins then cashPanel[item.Id].Sparkle.TextTransparency=alpha end end
 end
 for view,profile in fittedPreviews do
  if not view:IsDescendantOf(shop) then fittedPreviews[view]=nil
  elseif previewVisible(view) then
   PreviewCamera.fit(view,profile)
   local sparkle=view.Parent:FindFirstChild("Sparkle")
   if sparkle and sparkle.Visible then sparkle.TextTransparency=.72+.16*math.sin(os.clock()*1.6) end
  end
 end
end)
script.Destroying:Connect(function()
 clearPreview()
 for _,track in animationTracks do track:Stop() end
 for view,renderer in paddlePreviews do renderer:destroy();paddlePreviews[view]=nil end
 for _,entry in emotePreviews do entry.Renderer:destroy() end
 if previewRig then previewRig:Destroy() end
end)
readRotation()
