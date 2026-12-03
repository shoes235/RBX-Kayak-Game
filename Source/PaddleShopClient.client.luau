local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local Catalog=require(shared:WaitForChild("ShopCatalog"))
local RaceItems=require(shared:WaitForChild("ItemConfig"))
local remote=shared:WaitForChild("ShopRequest")
local player=Players.LocalPlayer
local shop=player.PlayerGui:WaitForChild("SessionHUD"):WaitForChild("ShopPopup")
local assets=shared:WaitForChild("ShopAssets")
local selected,category,busy,pending=nil,"Kayak",false,nil
local inventory={Owned={},Equipped={}}
local rows={}
local raceRows={}
local racePreview=shop.Products.Template.Thumbnail:Clone()
racePreview.Name="RaceItemIcon";racePreview.AnchorPoint=Vector2.new(.5,.5)
racePreview.Position=UDim2.fromScale(.5,.5);racePreview.Size=UDim2.fromScale(1,1)
racePreview.ScaleType=Enum.ScaleType.Fit;racePreview.Visible=false;racePreview.Parent=shop.Preview
local categories=table.clone(Catalog.Categories)
table.insert(categories,{Id="RaceLoadout",Name="레이스 아이템"})
local messages={Saved="저장 완료",SessionOnly="장착·구매 완료 (Studio 세션 한정)",SavePending="저장 재시도 중입니다. 재접속 전 저장 완료를 확인하세요.",Busy="저장 중입니다. 잠시 후 다시 시도하세요.",NotReady="데이터 준비 중입니다.",Owned="이미 보유한 상품입니다.",InsufficientCoins="코인이 부족합니다.",AssetPending="외형 검토 중인 상품입니다.",Unavailable="판매 중이 아닙니다.",PaymentUnavailable="결제가 아직 준비되지 않았습니다.",NotOwned="보유하지 않은 상품입니다.",RateLimited="잠시 후 다시 시도하세요."}
messages.LoadoutFull="다른 아이템을 해제하면 이 아이템을 장착할 수 있습니다."
messages.AlreadyEquipped="이미 장착한 아이템입니다."
messages.NotEquipped="장착 중인 아이템이 아닙니다."
local function preview(view,item)
 view.World:ClearAllChildren()
 local camera=view:FindFirstChild("PreviewCamera")
 if not camera then camera=Instance.new("Camera");camera.Name="PreviewCamera";camera.FieldOfView=35;camera.Parent=view end
 view.CurrentCamera=camera
 local model=assets:FindFirstChild(item.Asset)
 if not model or not model:IsA("Model") then return end
 local clone=model:Clone()
 for _,v in clone:GetDescendants() do
  if v:IsA("LuaSourceContainer") then v:Destroy()
  elseif v:IsA("BasePart") then v.Anchored=true;v.CanCollide=false end
 end
 clone.Parent=view.World
 local cf,size=clone:GetBoundingBox()
 local distance=math.max(size.X,size.Y,size.Z,2)*1.8
 camera.CFrame=CFrame.lookAt(cf.Position+Vector3.new(distance*.65,distance*.55,distance),cf.Position)
end
local function render()
 local encoded=player:GetAttribute("ShopInventory")
 if encoded then inventory=Http:JSONDecode(encoded) end
 for id,row in rows do
  local item=Catalog.ById[id]
  row.Visible=item.Category==category and (item.Active or inventory.Owned[id]==true)
  row.State.Text=inventory.Equipped[item.Category]==id and "장착 중" or inventory.Owned[id] and "보유" or ""
 end
 local loadout=inventory.RaceLoadout or {}
 for id,row in raceRows do
  row.Visible=category=="RaceLoadout" and inventory.RaceOwned~=nil and inventory.RaceOwned[id]==true
  local slot=table.find(loadout,id)
  row.State.Text=slot and string.format("장착 %d",slot) or "보유"
 end
 if not selected then return end
 if category=="RaceLoadout" then
  local item=RaceItems.ById[selected]
  shop.ProductName.Text=item.DisplayName
  shop.Rarity.Text=item.Category
  shop.Rarity.TextColor3=Catalog.Rarities[item.Rarity]
  shop.Description.Text=item.Description
  shop.Price.Text=string.format("장착 %d / %d",#loadout,RaceItems.LoadoutLimit)
  shop.Action.Text=table.find(loadout,selected) and "해제" or "장착"
  shop.Action.Active=not busy and inventory.RaceOwned~=nil and inventory.RaceOwned[selected]==true
  shop.BuyEquip.Visible=false
  return
 end
 local item=Catalog.ById[selected]
 shop.ProductName.Text=item.Name
 shop.Rarity.Text=item.Rarity;shop.Rarity.TextColor3=Catalog.Rarities[item.Rarity]
 shop.Description.Text=item.Description
 shop.Price.Text=item.Default and "기본 지급" or tostring(item.Price).." 코인"
 local owned=inventory.Owned[selected]
 shop.Action.Text=owned and (inventory.Equipped[item.Category]==selected and "해제" or "장착") or "구매"
 shop.BuyEquip.Visible=not owned
 shop.Action.Active=not busy;shop.BuyEquip.Active=not busy
end
local function choose(id)
 selected=id
 racePreview.Visible=false
 if category=="RaceLoadout" then
  shop.Preview.World:ClearAllChildren()
  racePreview.Visible=RaceItems.applyIcon(racePreview,RaceItems.ById[id])
 else preview(shop.Preview,Catalog.ById[id]) end
 render()
end
for order,entry in categories do
 local b=shop.Categories.Template:Clone();b.Name=entry.Id;b.Text=entry.Name;b.LayoutOrder=order;b.Visible=true;b.Parent=shop.Categories
 b.Activated:Connect(function()
  category=entry.Id
  local first
  if category=="RaceLoadout" then
   for _,item in RaceItems.Items do if inventory.RaceOwned and inventory.RaceOwned[item.Id] then first=item.Id;break end end
  else
   for _,item in Catalog.Items do if item.Category==category and (item.Active or inventory.Owned[item.Id]) then first=item.Id;break end end
  end
  selected=nil;racePreview.Visible=false;shop.Preview.World:ClearAllChildren()
  shop.ProductName.Text="등록된 상품이 없습니다.";shop.Description.Text="";shop.Rarity.Text="";shop.Price.Text=""
  shop.Action.Visible=first~=nil;shop.BuyEquip.Visible=false
  if first then choose(first) else render() end
 end)
end
for order,item in RaceItems.Items do
 local row=shop.Products.Template:Clone()
 row.Name=item.ItemId;row.LayoutOrder=order;row.NameLabel.Text=item.DisplayName
 row.NameLabel.TextColor3=Catalog.Rarities[item.Rarity];row.Price.Text=item.Category
 row.Thumbnail.Visible=RaceItems.applyIcon(row.Thumbnail,item)
 row.Parent=shop.Products;raceRows[item.Id]=row
 row.Activated:Connect(function() if not busy then choose(item.Id) end end)
end
for _,item in Catalog.Items do
 local row=shop.Products.Template:Clone();row.Name=item.Id;row.LayoutOrder=item.SortOrder
 row.NameLabel.Text=item.Name;row.NameLabel.TextColor3=Catalog.Rarities[item.Rarity]
 row.Price.Text=item.Default and "기본 지급" or tostring(item.Price).." 코인"
 if item.Thumbnail~="" then row.Thumbnail.Image=item.Thumbnail;row.Thumbnail.Visible=true else preview(row.Preview,item) end
 row.Parent=shop.Products;rows[item.Id]=row
 row.Activated:Connect(function() if not busy then choose(item.Id) end end)
end
local function send(action,id,equip)
 if busy then return end
 busy=true;render();shop.Notice.Text="처리 중..."
 local ok,result=pcall(function() return remote:InvokeServer(action,id,equip) end)
 busy=false
 shop.Notice.Text=ok and (messages[result.Code] or result.Code) or "응답을 받지 못했습니다. 보유 상태를 확인하고 다시 시도하세요."
 render()
end
local function purchase(equip)
 if busy or not selected then return end
 pending={Id=selected,Equip=equip}
 local item=Catalog.ById[selected]
 shop.Confirmation.Message.Text=item.Name.." · "..item.Price.." 코인\n구매"..(equip and " 후 장착" or "").."하시겠습니까?"
 shop.Confirmation.Visible=true
end
shop.Action.Activated:Connect(function()
 if not selected or busy then return end
 if category=="RaceLoadout" then
  local equipped=table.find(inventory.RaceLoadout or {},selected)
  send(equipped and "UnequipRaceItem" or "EquipRaceItem",selected,false)
  return
 end
 local item=Catalog.ById[selected]
 if inventory.Owned[selected] then send(inventory.Equipped[item.Category]==selected and "Unequip" or "Equip",selected,false)
 else purchase(false) end
end)
shop.BuyEquip.Activated:Connect(function() purchase(true) end)
shop.Confirmation.Cancel.Activated:Connect(function() pending=nil;shop.Confirmation.Visible=false end)
shop.Confirmation.Accept.Activated:Connect(function()
 local p=pending;pending=nil;shop.Confirmation.Visible=false
 if p then send("Buy",p.Id,p.Equip) end
end)
shop:GetPropertyChangedSignal("Visible"):Connect(function() if not shop.Visible then pending=nil;shop.Confirmation.Visible=false end end)
player:GetAttributeChangedSignal("ShopInventory"):Connect(render)
player:GetAttributeChangedSignal("ShopSavePending"):Connect(function()
 if player:GetAttribute("ShopSavePending")==false and not busy then
  shop.Notice.Text=player:GetAttribute("DataStatus")=="SessionOnly" and "Studio 세션에 반영됨 · 재접속 저장 안 됨" or "저장 완료"
 end
end)
render();choose("kayak_classic")
