-- Studio only: append to an isolated copy of PaddleShopClient targeting DailyShopTestHUD.
-- Seed 10,000 session-only coins from a runtime server Script, never a production profile.
task.defer(function()
 local checks={}
 local function check(name,ok) assert(ok,name);table.insert(checks,name) end
 local ok,err=xpcall(function()
  check("eight daily cards",rotation and #rotation.ItemIds==8)
  setTab("Cash");check("cash empty state",shop.Empty.Visible and not shop.Products.Visible and shop.Title.Text=="캐쉬 상점")
  setTab("Daily");check("daily tab restored",shop.Products.Visible)
  showOwned=true;render();check("owned inventory available",rows.kayak_classic and rows.kayak_classic.Visible)
  showOwned=false;render()
  local id=rotation.ItemIds[1];choose(id)
  check("card opens details",details.Visible and details.ProductName.Text==Catalog.ById[id].Name)
  purchase(false);check("confirmation opens",shop.Confirmation.Visible and pending.Id==id)
  pending=nil;shop.Confirmation.Visible=false
  local before=player:GetAttribute("Coins");send("Buy",id,false)
  check("purchase charges DT price",player:GetAttribute("Coins")==before-Catalog.ById[id].Price)
  check("owned card state",rows[id].State.Text=="보유 중")
  task.wait(.4);send("Buy",id,false)
  check("duplicate purchase preserves coins",player:GetAttribute("Coins")==before-Catalog.ById[id].Price)
  task.wait(.4);send("Equip",id,false)
  check("equipment preserved",inventory.Equipped[Catalog.ById[id].Category]==id)
  closeDetails()
  shop.Products.CanvasPosition=Vector2.new(0,240);task.wait(.1)
  check("vertical scrolling available",shop.Products.AbsoluteCanvasSize.Y>shop.Products.AbsoluteWindowSize.Y and shop.Products.CanvasPosition.Y>0)
  shop.Products.CanvasPosition=Vector2.zero
  local saved=rotation
  rotation={RotationID="expired",StartsAt=0,EndsAt=1,ItemIds=saved.ItemIds};render()
  check("expired list hidden",not shop.Products.Visible)
  rotation=saved;render()
 end,debug.traceback)
 shop:SetAttribute("IntegrationResults",Http:JSONEncode({Passed=#checks,Checks=checks,Error=not ok and tostring(err) or nil}))
end)
