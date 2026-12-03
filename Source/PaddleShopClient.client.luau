local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local Catalog=require(shared:WaitForChild("ShopCatalog"))
local Emotes=require(shared:WaitForChild("VictoryEmoteData"))
local Renderer=require(shared:WaitForChild("VictoryRenderer"))
local remote=shared:WaitForChild("ShopRequest")
local player=Players.LocalPlayer
local shop=player.PlayerGui:WaitForChild("SessionHUD"):WaitForChild("ShopPopup")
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
 local category=Catalog.Categories[filterIndex]
 local query=string.lower(inventoryTools.Search.Text):match("^%s*(.-)%s*$")
 return (not category or item.Category==category.Id) and (query=="" or string.find(string.lower(item.Name),query,1,true)~=nil)
end
local dailyPanel=shop:WaitForChild("DailyProducts")
local dailyRows={}
for index=1,8 do dailyRows[index]=dailyPanel:WaitForChild("Slot"..index) end
local previewRenderer,previewStart,previewId
local rotatingPreviews={}
local previewRig
do
 local character=player.Character or player.CharacterAdded:Wait()
 local humanoid=character:WaitForChild("Humanoid")
 local ok,rig=pcall(function() return Players:CreateHumanoidModelFromDescriptionAsync(humanoid:GetAppliedDescription(),Enum.HumanoidRigType.R6) end)
 if ok then previewRig=rig else warn("Shop avatar preview unavailable",rig) end
end
local messages={
 Saved="저장 완료",SessionOnly="장착·구매 완료 (Studio 세션 한정)",
 SavePending="저장 재시도 중입니다. 재접속 전 저장 완료를 확인하세요.",
 Busy="저장 중입니다. 잠시 후 다시 시도하세요.",NotReady="데이터 준비 중입니다.",
 Owned="이미 보유한 상품입니다.",InsufficientCoins="코인이 부족합니다.",
 AssetPending="외형 검토 중인 상품입니다.",Unavailable="판매 중이 아닙니다.",
 PaymentUnavailable="결제가 아직 준비되지 않았습니다.",NotOwned="보유하지 않은 상품입니다.",
 RateLimited="잠시 후 다시 시도하세요.",ShopUnavailable="상점 목록을 불러오는 중입니다.",
 RotationExpired="판매 시간이 종료되었습니다.",NotInDailyShop="오늘 판매하는 상품이 아닙니다.",
 InvalidItem="더 이상 판매하지 않는 상품입니다.",
}
local function clearPreview()
 if previewRenderer then previewRenderer:destroy();previewRenderer=nil end
 previewId=nil
end
local function isCurrent()
 local now=workspace:GetServerTimeNow()
 return rotation and now>=rotation.StartsAt and now<rotation.EndsAt
end
local function onSale(id)
 return isCurrent() and table.find(rotation.ItemIds,id)~=nil
end
local function preview(view,item)
 rotatingPreviews[view]=nil
 view.World:ClearAllChildren()
 local camera=view:FindFirstChild("PreviewCamera")
 if not camera then camera=Instance.new("Camera");camera.Name="PreviewCamera";camera.FieldOfView=35;camera.Parent=view end
 view.CurrentCamera=camera
 if item.VictoryId then
  local pack=shared:FindFirstChild("VictoryAssets")
  local rig=pack and pack:FindFirstChild("RigR6") or previewRig
  if not pack or not rig then return end
  local duo=item.Mode=="Duo"
  local renderer=Renderer.new(view.World,duo and {rig,rig} or {rig},pack,CFrame.identity,true)
  renderer.fixedOrientation=true
  renderer:update(item.VictoryId,1.2)
  camera.CFrame=CFrame.lookAt(Vector3.new(0,3,duo and -19 or -14),Vector3.new(0,3,0))
  if view==details.Preview then previewRenderer=renderer;previewStart=os.clock();previewId=item.VictoryId end
  return
 end
 local model=assets:FindFirstChild(item.Asset)
 local animation=model and model:IsA("Animation") and model or nil
 local source=animation and player.Character or model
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
  rotatingPreviews[view]={Model=clone,Base=clone:GetPivot(),Center=cf.Position,Angle=0}
 end
 if animation then
  local humanoid=clone:FindFirstChildOfClass("Humanoid")
  if humanoid then humanoid.AutoRotate=false end
  local animator=humanoid and humanoid:FindFirstChildOfClass("Animator")
  if animator then
   local ok,track=pcall(function() return animator:LoadAnimation(animation) end)
   if ok then track.Looped=true;track:Play() else warn("Shop animation preview failed",item.Id,track) end
  end
 end
end
local function closeDetails()
 pending=nil;shop.Confirmation.Visible=false;details.Visible=false;clearPreview()
end
local render
local function choose(id)
 if not Catalog.ById[id] then return end
 clearPreview();selected=id
 preview(details.Preview,Catalog.ById[id])
 details.Visible=true;render()
end
local function fillCard(row,id)
 if row:GetAttribute("ItemId")==id then return end
 row:SetAttribute("ItemId",id)
 row.Preview.World:ClearAllChildren();row.Thumbnail.Visible=false
 local item=Catalog.ById[id]
 row.NameLabel.Text=item and item.Name or "판매 종료된 상품"
 row.Rarity.Text=item and item.Rarity or ""
 row.Rarity.TextColor3=item and Catalog.Rarities[item.Rarity] or row.Rarity.TextColor3
 row.Price.Text=item and (item.Default and "기본 지급" or tostring(item.Price).." 코인") or "구매 불가"
 row.PreviewText.Text=item and item.Asset=="" and not item.VictoryId and item.Name or ""
 row.PreviewText.Visible=row.PreviewText.Text~=""
 if item then
  if item.Thumbnail~="" then row.Thumbnail.Image=item.Thumbnail;row.Thumbnail.Visible=true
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
  if category=="Victory" or category=="Emote" or category=="Aura" or category=="Trail" then category="Mixed" end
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
  row.State.Text=item and inventory.Equipped[item.Category]==id and "보유 중 · 장착 중"
   or inventory.Owned[id] and "보유 중" or item and item.Active and "상세 보기 / 구매" or "구매 불가"
 end
 shop.VictoryRandom.Visible=showOwned
 shop.VictoryRandom.Text=inventory.VictoryRandom and "승리 랜덤: 켜짐" or "승리 랜덤: 꺼짐"
 shop.Empty.Visible=visibleCount==0
 shop.Empty.Text=showOwned and "표시할 보유 아이템이 없습니다."
  or tab=="Cash" and "캐쉬 상점 준비 중\n등록된 캐시 상품이 없습니다."
  or isCurrent() and "현재 판매 가능한 상품이 없습니다." or "오늘의 상품을 불러오는 중입니다."
 dailyPanel.Visible=tab=="Daily" and not showOwned and visibleCount>0
 shop.Products.Visible=not dailyPanel.Visible and visibleCount>0
 inventoryTools.Visible=showOwned
 shop.RotationTimer.Visible=tab=="Daily"
 for _,name in {"Daily","Inventory","Cash"} do
  local button=shop.Categories[name]
  button.BackgroundColor3=button:GetAttribute(name==tab and "SelectedColor" or "IdleColor")
 end
 if not selected then return end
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
local function readRotation()
 local encoded=shared:GetAttribute("DailyShopRotation")
 local nextRotation=encoded and Http:JSONDecode(encoded) or nil
 if not rotation or not nextRotation or rotation.RotationID~=nextRotation.RotationID then
  closeDetails();shop.Products.CanvasPosition=Vector2.zero
 end
 rotation=nextRotation;render()
end
local function setTab(value)
 tab=value;showOwned=value=="Inventory";closeDetails()
 shop.Products.CanvasPosition=Vector2.zero;render()
end
shop.Categories.Daily.Activated:Connect(function() setTab("Daily") end)
shop.Categories.Cash.Activated:Connect(function() setTab("Cash") end)
shop.Categories.Inventory.Activated:Connect(function() setTab("Inventory") end)
inventoryTools.Search:GetPropertyChangedSignal("Text"):Connect(function() shop.Products.CanvasPosition=Vector2.zero;render() end)
local function cycleFilter()
 filterIndex=(filterIndex+1)%(#Catalog.Categories+1)
 inventoryTools.Filter.Text="필터: "..(Catalog.Categories[filterIndex] and Catalog.Categories[filterIndex].Name or "전체")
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
shop:GetPropertyChangedSignal("Visible"):Connect(function() if not shop.Visible then closeDetails() end end)
player:GetAttributeChangedSignal("ShopInventory"):Connect(render)
player:GetAttributeChangedSignal("ShopSavePending"):Connect(function()
 if player:GetAttribute("ShopSavePending")==false and not busy then
  shop.Notice.Text=player:GetAttribute("DataStatus")=="SessionOnly" and "Studio 세션에 반영됨 · 재접속 저장 안 됨" or "저장 완료"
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
  if not current then closeDetails() end
  render()
 end
 shop.RotationTimer.Visible=not showOwned and tab=="Daily"
 local left=rotation and math.max(0,math.ceil(rotation.EndsAt-workspace:GetServerTimeNow())) or 0
 shop.RotationTimer.Text=current and string.format("다음 상품 갱신까지 %02d:%02d:%02d",math.floor(left/3600),math.floor(left/60)%60,left%60)
  or "상품 갱신 중..."
end)
Run.PreSimulation:Connect(function(dt)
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
    entry.Angle=(entry.Angle+math.rad(shop:GetAttribute("PreviewRotationSpeed") or 30)*dt)%(math.pi*2)
    entry.Model:PivotTo(CFrame.new(entry.Center)*CFrame.Angles(0,entry.Angle,0)*CFrame.new(-entry.Center)*entry.Base)
   end
  end
 end
 if previewRenderer and previewId and shop.Visible and details.Visible then
  local item=Emotes.ById[previewId];previewRenderer:update(previewId,(os.clock()-previewStart)%item.Duration)
 end
end)
script.Destroying:Connect(function() clearPreview();if previewRig then previewRig:Destroy() end end)
readRotation()
