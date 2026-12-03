-- Studio only: append to an isolated copy of PaddleShopClient targeting DailyShopTestHUD.
-- Seed 10,000 session-only coins from a runtime server Script, never a production profile.
task.defer(function()
 local checks={}
 local function check(name,ok) assert(ok,name);table.insert(checks,name) end
 local ok,err=xpcall(function()
  check("daily stock within capacity",rotation and #rotation.ItemIds>0 and #rotation.ItemIds<=8)
  setTab("Cash");check("cash empty state",shop.Empty.Visible and not shop.Products.Visible and tab=="Cash")
  setTab("Daily");check("daily tab restored",dailyPanel.Visible and not shop.Products.Visible)
  showOwned=true;render();check("owned inventory available",rows.kayak_classic and rows.kayak_classic.Visible)
  showOwned=false;render()
  local id=rotation.ItemIds[1];choose(id)
  check("card opens details",details.Visible and details.ProductName.Text==Catalog.ById[id].Name)
  purchase(false);check("confirmation opens",shop.Confirmation.Visible and pending.Id==id)
  pending=nil;shop.Confirmation.Visible=false
  local before=player:GetAttribute("Coins");send("Buy",id,false)
  check("purchase charges DT price",player:GetAttribute("Coins")==before-Catalog.ById[id].Price)
  local ownedCard;for _,row in dailyRows do if row:GetAttribute("ItemId")==id then ownedCard=row end end
  check("owned card state",ownedCard.State.Text=="보유 중")
  task.wait(.4);send("Buy",id,false)
  check("duplicate purchase preserves coins",player:GetAttribute("Coins")==before-Catalog.ById[id].Price)
  task.wait(.4);send("Equip",id,false)
  check("equipment preserved",inventory.Equipped[Catalog.ById[id].Category]==id)
  closeDetails()
  check("daily needs no scrolling",dailyPanel:IsA("Frame") and not shop.Products.Visible)
  shop.Products.CanvasPosition=Vector2.zero
  local saved=rotation
  rotation={RotationID="expired",StartsAt=0,EndsAt=1,ItemIds=saved.ItemIds};render()
  check("expired list hidden",not shop.Products.Visible and not dailyPanel.Visible)
  rotation=saved;render()
 end,debug.traceback)
 shop:SetAttribute("IntegrationResults",Http:JSONEncode({Passed=#checks,Checks=checks,Error=not ok and tostring(err) or nil}))
end)
