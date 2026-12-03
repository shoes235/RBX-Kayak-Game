-- Append to an isolated controller copy targeting NavigationTestHUD in Studio.
task.defer(function()
 local checks={}
 local function check(name,ok) assert(ok,name);table.insert(checks,name) end
 local ok,message=xpcall(function()
  setTab("Inventory");task.wait(1.1)
  check("inventory tab shows owned items",showOwned and rows.kayak_classic and rows.kayak_classic.Visible)
  check("inventory hides daily timer",not shop.RotationTimer.Visible)
  choose("kayak_classic");check("owned item retains equip action",details.Visible and (details.Action.Text=="장착" or details.Action.Text=="해제"))
  setTab("Cash");check("cash tab shows empty state",not showOwned and shop.Empty.Visible)
  setTab("Daily");task.wait(1.1)
  check("daily products and timer restored",dailyPanel.Visible and shop.RotationTimer.Visible)
  check("center title remains shop",shop.Title.Text=="상점")
  local tabs=shop.Categories
  check("three tab order",tabs.Daily.LayoutOrder==1 and tabs.Inventory.LayoutOrder==2 and tabs.Cash.LayoutOrder==3)
  check("separate inventory button removed",shop:FindFirstChild("InventoryButton")==nil)
  check("timer below cards",shop.RotationTimer.AbsolutePosition.Y>=shop.Products.AbsolutePosition.Y+shop.Products.AbsoluteSize.Y)
  local cards={};for _,row in dailyRows do if row.Visible then table.insert(cards,row) end end
  table.sort(cards,function(a,b)return a.LayoutOrder<b.LayoutOrder end)
  check("available showcase cards",#cards==#rotation.ItemIds and #cards<=8)
  check("daily no scrolling",dailyPanel:IsA("Frame") and not shop.Products.Visible)
 end,debug.traceback)
 shop:SetAttribute("NavigationResults",Http:JSONEncode({Passed=#checks,Checks=checks,Error=not ok and tostring(message) or nil}))
end)
