local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local Catalog=require(shared:WaitForChild("ShopCatalog"))
local remote=shared:WaitForChild("ShopRequest")
local player=Players.LocalPlayer
local shop=player.PlayerGui:WaitForChild("SessionHUD"):WaitForChild("ShopPopup")
local assets=shared:WaitForChild("ShopAssets")
local Emotes=require(shared:WaitForChild("VictoryEmoteData"))
local Renderer=require(shared:WaitForChild("VictoryRenderer"))
local Run=game:GetService("RunService")
local rarityFilter,modeFilter="All","All"
local previewRenderer,previewStart,previewId
local selected,category,busy,pending=nil,"Kayak",false,nil
local function clearPreview()
 if previewRenderer then previewRenderer:destroy();previewRenderer=nil end
 previewId=nil
end
local inventory={Owned={},Equipped={}}
local function visible(item)
 return item.Category==category and (item.Active or item.VictoryId or inventory and inventory.Owned[item.Id])
  and (rarityFilter=="All" or item.Rarity==rarityFilter)
  and (modeFilter=="All" or item.Mode==modeFilter)
end
local rows={}
local messages={Saved="저장 완료",SessionOnly="장착·구매 완료 (Studio 세션 한정)",SavePending="저장 재시도 중입니다. 재접속 전 저장 완료를 확인하세요.",Busy="저장 중입니다. 잠시 후 다시 시도하세요.",NotReady="데이터 준비 중입니다.",Owned="이미 보유한 상품입니다.",InsufficientCoins="코인이 부족합니다.",AssetPending="외형 검토 중인 상품입니다.",Unavailable="판매 중이 아닙니다.",PaymentUnavailable="결제가 아직 준비되지 않았습니다.",NotOwned="보유하지 않은 상품입니다.",RateLimited="잠시 후 다시 시도하세요."}
local function preview(view,item)
 view.World:ClearAllChildren()
 local camera=view:FindFirstChild("PreviewCamera")
 if not camera then camera=Instance.new("Camera");camera.Name="PreviewCamera";camera.FieldOfView=35;camera.Parent=view end
 view.CurrentCamera=camera
 if item.VictoryId then
  local pack=shared:FindFirstChild("VictoryAssets")
  if not pack or not pack:FindFirstChild("RigR6") then return end
  local duo=item.Mode=="Duo"
  local renderer=Renderer.new(view.World,duo and {pack.RigR6,pack.RigR6} or {pack.RigR6},pack,CFrame.identity,true)
  renderer:update(item.VictoryId,1.2)
  camera.CFrame=CFrame.lookAt(Vector3.new(duo and 10 or 7,6,-14),Vector3.new(0,3,0))
  if view==shop.Preview then previewRenderer=renderer;previewStart=os.clock();previewId=item.VictoryId end
  return
 end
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
  row.Visible=visible(item)
  row.State.Text=inventory.Equipped[item.Category]==id and "장착 중" or inventory.Owned[id] and "보유" or ""
 end
 if not selected then return end
 local item=Catalog.ById[selected]
 shop.ProductName.Text=item.Name
 shop.Rarity.Text=item.Rarity;shop.Rarity.TextColor3=Catalog.Rarities[item.Rarity]
 shop.Description.Text=item.Description..(item.Mode and (" · "..(item.Mode=="Duo" and "2인 협동" or "개인/공용")) or "")..(item.AssetStatus=="PendingReview" and " · 제작 검토 중" or "")
 shop.Price.Text=item.Default and "기본 지급" or tostring(item.Price).." 코인"
 local owned=inventory.Owned[selected]
 shop.Action.Text=owned and (inventory.Equipped[item.Category]==selected and "해제" or "장착") or "구매"
 shop.BuyEquip.Visible=not owned
 local available=not item.VictoryId or item.Active
 shop.Action.Active=not busy and available;shop.BuyEquip.Active=not busy and available
 if not available then shop.Action.Text="제작 검토 중";shop.BuyEquip.Visible=false end
 shop.VictoryRandom.Visible=category=="Victory"
 shop.VictoryRandom.Text=inventory.VictoryRandom and "랜덤: 켜짐" or "랜덤: 꺼짐"
end
local function choose(id)
 clearPreview();selected=id;preview(shop.Preview,Catalog.ById[id]);render()
end
for order,entry in Catalog.Categories do
 local b=shop.Categories.Template:Clone();b.Name=entry.Id;b.Text=entry.Name;b.LayoutOrder=order;b.Visible=true;b.Parent=shop.Categories
 b.Activated:Connect(function()
  category=entry.Id
  local first
  for _,item in Catalog.Items do if visible(item) then first=item.Id;break end end
  clearPreview();selected=nil;shop.Preview.World:ClearAllChildren()
  shop.ProductName.Text="등록된 상품이 없습니다.";shop.Description.Text="";shop.Rarity.Text="";shop.Price.Text=""
  shop.Action.Visible=first~=nil;shop.BuyEquip.Visible=false
  if first then choose(first) else render() end
 end)
end
for _,item in Catalog.Items do
 local row=shop.Products.Template:Clone();row.Name=item.Id;row.LayoutOrder=item.SortOrder
 row.NameLabel.Text=item.Name;row.NameLabel.TextColor3=item.VictoryId and shop.ProductName.TextColor3 or Catalog.Rarities[item.Rarity]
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
 if Catalog.ById[selected].VictoryId and not Catalog.ById[selected].Active then return end
 pending={Id=selected,Equip=equip}
 local item=Catalog.ById[selected]
 shop.Confirmation.Message.Text=item.Name.." · "..item.Price.." 코인\n구매"..(equip and " 후 장착" or "").."하시겠습니까?"
 shop.Confirmation.Visible=true
end
shop.Action.Activated:Connect(function()
 if not selected or busy then return end
 local item=Catalog.ById[selected]
 if item.VictoryId and not item.Active then return end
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
local rarityOrder={"All","Common","Uncommon","Rare","Epic","Legendary"}
local modeOrder={"All","Any","Duo"}
local function nextFilter(values,current) return values[(table.find(values,current) or 1)%#values+1] end
shop.RarityFilter.Activated:Connect(function() rarityFilter=nextFilter(rarityOrder,rarityFilter);shop.RarityFilter.Text="등급: "..(rarityFilter=="All" and "전체" or rarityFilter);render() end)
shop.ModeFilter.Activated:Connect(function() modeFilter=nextFilter(modeOrder,modeFilter);shop.ModeFilter.Text="대상: "..(modeFilter=="All" and "전체" or modeFilter=="Duo" and "듀오" or "개인/공용");render() end)
shop.VictoryRandom.Activated:Connect(function() send("Random","Victory",not inventory.VictoryRandom) end)
Run.PreSimulation:Connect(function()
 if previewRenderer and previewId and shop.Visible then
  local item=Emotes.ById[previewId];previewRenderer:update(previewId,(os.clock()-previewStart)%item.Duration)
 end
end)
script.Destroying:Connect(clearPreview)
render();choose("kayak_classic")
