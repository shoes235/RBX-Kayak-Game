local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local Catalog=require(shared:WaitForChild("ShopCatalog"))
local remote=shared:WaitForChild("ShopRequest")
local player=Players.LocalPlayer
local shop=player.PlayerGui:WaitForChild("SessionHUD"):WaitForChild("ShopPopup")
local assets=shared:WaitForChild("ShopAssets")
local selected,category,busy,pending=nil,"Kayak",false,nil
local inventory={Owned={},Equipped={}}
local rows={}
local messages={Saved="Saved",SessionOnly="Equipped and purchased (Studio session only)",SavePending="Retrying save. Confirm it finishes before reconnecting.",Busy="Saving. Try again shortly.",NotReady="Preparing data.",Owned="You already own this item.",InsufficientCoins="Not enough coins.",AssetPending="This item is still being reviewed.",Unavailable="This item is not for sale.",PaymentUnavailable="Payments are not ready yet.",NotOwned="You do not own this item.",RateLimited="Try again shortly."}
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
  row.State.Text=inventory.Equipped[item.Category]==id and "EQUIPPED" or inventory.Owned[id] and "OWNED" or ""
 end
 if not selected then return end
 local item=Catalog.ById[selected]
 shop.ProductName.Text=item.Name
 shop.Rarity.Text=item.Rarity;shop.Rarity.TextColor3=Catalog.Rarities[item.Rarity]
 shop.Description.Text=item.Description
 shop.Price.Text=item.Default and "FREE" or tostring(item.Price).." COINS"
 local owned=inventory.Owned[selected]
 shop.Action.Text=owned and (inventory.Equipped[item.Category]==selected and "UNEQUIP" or "EQUIP") or "BUY"
 shop.BuyEquip.Visible=not owned
 shop.Action.Active=not busy;shop.BuyEquip.Active=not busy
end
local function choose(id)
 selected=id;preview(shop.Preview,Catalog.ById[id]);render()
end
for order,entry in Catalog.Categories do
 local b=shop.Categories.Template:Clone();b.Name=entry.Id;b.Text=entry.Name;b.LayoutOrder=order;b.Visible=true;b.Parent=shop.Categories
 b.Activated:Connect(function()
  category=entry.Id
  local first
  for _,item in Catalog.Items do if item.Category==category and (item.Active or inventory.Owned[item.Id]) then first=item.Id;break end end
  selected=nil;shop.Preview.World:ClearAllChildren()
  shop.ProductName.Text="NO ITEMS AVAILABLE";shop.Description.Text="";shop.Rarity.Text="";shop.Price.Text=""
  shop.Action.Visible=first~=nil;shop.BuyEquip.Visible=false
  if first then choose(first) else render() end
 end)
end
for _,item in Catalog.Items do
 local row=shop.Products.Template:Clone();row.Name=item.Id;row.LayoutOrder=item.SortOrder
 row.NameLabel.Text=item.Name;row.NameLabel.TextColor3=Catalog.Rarities[item.Rarity]
 row.Price.Text=item.Default and "FREE" or tostring(item.Price).." COINS"
 if item.Thumbnail~="" then
   row.Thumbnail.Image=item.Thumbnail
   row.Thumbnail.ImageRectSize=item.ThumbnailRectSize or Vector2.zero
   row.Thumbnail.ImageRectOffset=item.ThumbnailRectOffset or Vector2.zero
   row.Thumbnail.Visible=true
 else preview(row.Preview,item) end
 row.Parent=shop.Products;rows[item.Id]=row
 row.Activated:Connect(function() if not busy then choose(item.Id) end end)
end
local function send(action,id,equip)
 if busy then return end
 busy=true;render();shop.Notice.Text="PROCESSING..."
 local ok,result=pcall(function() return remote:InvokeServer(action,id,equip) end)
 busy=false
 shop.Notice.Text=ok and (messages[result.Code] or result.Code) or "No response. Check ownership and try again."
 render()
end
local function purchase(equip)
 if busy or not selected then return end
 pending={Id=selected,Equip=equip}
 local item=Catalog.ById[selected]
 shop.Confirmation.Message.Text=item.Name.." · "..item.Price.." COINS\n"..(equip and "BUY AND EQUIP" or "BUY").."?"
 shop.Confirmation.Visible=true
end
shop.Action.Activated:Connect(function()
 if not selected or busy then return end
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
  shop.Notice.Text=player:GetAttribute("DataStatus")=="SessionOnly" and "Applied to Studio session · not saved after reconnect" or "Saved"
 end
end)
render();choose("kayak_classic")
