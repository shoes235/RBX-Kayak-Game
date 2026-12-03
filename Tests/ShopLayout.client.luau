-- Append to an isolated controller targeting LayoutTestHUD. Studio only.
task.defer(function()
 local checks={}
 local function check(name,ok) assert(ok,name);table.insert(checks,name) end
 local ok,err=xpcall(function()
  setTab("Daily");task.wait(1)
  check("daily non-scrolling frame",dailyPanel:IsA("Frame") and not shop.Products.Visible)
  local count=0
  for _,card in dailyRows do
   if card.Visible then
    count+=1
    check("daily slot "..count.." inside panel",card.Position.X.Offset+card.Size.X.Offset<=dailyPanel.Size.X.Offset and card.Position.Y.Offset+card.Size.Y.Offset<=dailyPanel.Size.Y.Offset)
   end
  end
  check("daily count matches available stock",count==#rotation.ItemIds and count<=8)
  for index,card in dailyRows do
   if card.Visible then
    local category=Catalog.ById[card:GetAttribute("ItemId")].Category
    check("slot category "..index,category==(index==1 and "Kayak" or index<=3 and "Paddle" or "Victory"))
   end
  end
  check("featured kayak",Catalog.ById[dailyRows[1]:GetAttribute("ItemId")].Category=="Kayak")
  setTab("Inventory");task.wait()
  check("inventory controls visible",inventoryTools.Visible and not dailyPanel.Visible)
  check("inventory four columns",shop.Products.CardGrid.FillDirectionMaxCells==4)
  check("inventory scrolling enabled",shop.Products.ScrollingEnabled)
  check("template hidden",not shop.Products.Template.Visible)
  check("only owned cards",rows.kayak_classic.Visible and rows.paddle_default.Visible)
  for id,row in rows do check("owned card "..id,not row.Visible or inventory.Owned[id]==true) end
  inventoryTools.Search.Text="없는검색어";task.wait()
  check("empty search no boxes",shop.Empty.Visible and not shop.Products.Visible)
  inventoryTools.Search.Text="카약";task.wait()
  check("search name",rows.kayak_classic.Visible and not rows.paddle_default.Visible)
  inventoryTools.Search.Text="";cycleFilter();task.wait()
  check("category filter",filterIndex==1 and rows.kayak_classic.Visible and not rows.paddle_default.Visible)
  filterIndex=0;inventoryTools.Filter.Text="필터: 전체";render()
  choose("kayak_classic");check("equip preserved",details.Action.Text=="장착" or details.Action.Text=="해제");closeDetails()
  check("selected tab color",shop.Categories.Inventory.BackgroundColor3==shop.Categories.Inventory:GetAttribute("SelectedColor"))
  choose("victory_cheer");task.wait(.5)
  local model=details.Preview.World:FindFirstChildOfClass("Model")
  check("animation auto rotate disabled",model and not model.Humanoid.AutoRotate)
  check("animation camera faces front",model.HumanoidRootPart.CFrame.LookVector:Dot((details.Preview.CurrentCamera.CFrame.Position-model.HumanoidRootPart.Position).Unit)>.9)
  local before=model.HumanoidRootPart.CFrame.Rotation;task.wait(.3)
  check("animation root facing stable",before==model.HumanoidRootPart.CFrame.Rotation)
  closeDetails()
  local victory
  for _,item in Catalog.Items do if item.VictoryId then victory=item;break end end
  choose(victory.Id)
  check("sequence fixed orientation",previewRenderer.fixedOrientation==true)
  check("sequence camera faces front",previewRenderer.actors[1].root.CFrame.LookVector:Dot((details.Preview.CurrentCamera.CFrame.Position-previewRenderer.actors[1].root.Position).Unit)>.9)
  for _,t in {0,1,3,5} do
   previewRenderer:update(victory.VictoryId,t)
   check("sequence root fixed "..t,previewRenderer.actors[1].root.CFrame.LookVector:Dot(Vector3.new(0,0,-1))>.999)
  end
  closeDetails();setTab("Cash")
  check("cash hides inventory tools",not inventoryTools.Visible and not shop.Products.Visible)
  setTab("Inventory")
 end,debug.traceback)
 shop:SetAttribute("LayoutResults",Http:JSONEncode({Passed=#checks,Checks=checks,Error=not ok and tostring(err) or nil}))
end)
