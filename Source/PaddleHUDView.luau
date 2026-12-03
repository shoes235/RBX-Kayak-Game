local View={}
View.__index=View
local Input=game:GetService("UserInputService")
local config=require(game.ReplicatedStorage.PaddlePanic.HUDConfig)
local kayakConfig=require(game.ReplicatedStorage.PaddlePanic.KayakConfig)
local shared=game.ReplicatedStorage.PaddlePanic
local items=require(shared.ItemConfig)
local colors=require(shared.UITheme).Colors

function View.new(gui,race)
 local image=Instance.new("ImageLabel")
 image.Name="ItemArt";image.BackgroundTransparency=1
 image.Position=UDim2.fromOffset(15,5);image.Size=UDim2.fromOffset(60,58)
 image.ScaleType=Enum.ScaleType.Fit;image.Visible=false;image.Parent=gui.ItemSlot
 local ink=Instance.new("ImageLabel")
 ink.Name="OctopusInk";ink.BackgroundTransparency=1;ink.Active=false
 ink.Image="rbxasset://textures/particles/smoke_main.dds";ink.ImageColor3=colors.Ink
 ink.AnchorPoint=Vector2.new(.5,.5);ink.Position=UDim2.fromScale(.65,.42);ink.Size=UDim2.fromScale(.5,.48)
 ink.ScaleType=Enum.ScaleType.Fit;ink.Rotation=-18;ink.Visible=false;ink.Parent=gui
 local bubbles=Instance.new("Frame")
 bubbles.Name="SoapBubbles";bubbles.Size=UDim2.fromScale(1,1)
 bubbles.BackgroundTransparency=1;bubbles.Visible=false;bubbles.Active=false;bubbles.Parent=gui
 for i=1,8 do
  local bubble=Instance.new("Frame");bubble.AnchorPoint=Vector2.new(.5,.5)
  local side=if i%2==0 then .76 else .17
  bubble.Position=UDim2.fromScale(side+.065*math.sin(i*3),.15+.17*math.floor((i-1)/2))
  bubble.Size=UDim2.fromScale(.055+(i%3)*.022,.1)
  bubble.BackgroundColor3=Color3.fromRGB(136,220,255);bubble.BackgroundTransparency=.78
  local aspect=Instance.new("UIAspectRatioConstraint");aspect.Parent=bubble
  local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(.5,0);corner.Parent=bubble
  local rim=Instance.new("UIStroke");rim.Color=Color3.new(1,1,1);rim.Transparency=.35;rim.Parent=bubble
  bubble.Parent=bubbles
 end
 return setmetatable({bubbles=bubbles,gui=gui,race=race,speed=0,art=image,ink=ink,icons=gui.ItemSlot.Icons:GetChildren()},View)
end

function View:updateItem(model,driving,now)
 local gui=self.gui
 local mode=shared:GetAttribute("GameMode")
 if mode~=self.mode then
  self.mode=mode;self.poolKey=nil;self.modeItems={}
  for _,item in items.Items do
   if item.IsActive and item.AllowedModes[mode] then
    self.modeItems[item.ItemId]=item
   end
  end
 end
 local enabled=self.modeItems and next(self.modeItems)~=nil
 gui.ItemSlot.Visible=enabled==true;gui.Item.Visible=enabled==true
 if not enabled then self.ink.Visible=false;self.bubbles.Visible=false;return end
 local poolKey=model:GetAttribute("ItemPool") or ""
 if self.poolKey~=poolKey then
  self.poolKey=poolKey;self.pool={}
  for id in string.gmatch(poolKey,"[^,]+") do
   if self.modeItems[id] then table.insert(self.pool,id) end
  end
 end
 local id=model:GetAttribute("Item")
 local readyAt=model:GetAttribute("ItemReadyAt") or 0
 local rolling=id~=nil and now<readyAt
 local effectLeft=(model:GetAttribute("ItemEffectUntil") or 0)-now
 local displayId=id or (effectLeft>0 and model:GetAttribute("ItemEffectId")) or nil
 local item=displayId and items.ById[displayId]
 if not displayId then
  if (model:GetAttribute("ShieldCharges") or 0)>0 then item=items.ById.WaterShield
  elseif (model:GetAttribute("TubeCharges") or 0)>0 then item=items.ById.LifeRing end
 end
 if rolling and #self.pool>0 then item=self.modeItems[self.pool[1+math.floor(now/config.ItemRollStep)%#self.pool]] end
 if self.artItem~=item then
  self.artItem=item
  self.art.Visible=item~=nil and items.applyIcon(self.art,item)
  for _,icon in self.icons do icon.Visible=not self.art.Visible and item~=nil and icon.Name==(item.Icon or item.Id) end
 end
 local label=gui.ItemSlot.NameLabel
 local hit=model:GetAttribute("ItemHitAt") or 0
 local blocked=math.max(model:GetAttribute("ShieldBlockedAt") or 0,model:GetAttribute("TubeBlockedAt") or 0)
 if now-math.max(hit,blocked)<config.ItemFeedbackSeconds then
  label.Text=blocked>=hit and "BLOCKED!" or "HIT!"
  label.TextColor3=blocked>=hit and colors.Success or colors.Danger
 else
  label.TextColor3=colors.Cream
  label.Text=item and (item.DisplayName or item.Name) or "EMPTY"
 end
 local usable=driving and id~=nil and not rolling
 local gamepad=string.match(Input:GetLastInputType().Name,"^Gamepad")~=nil
 local prompt=gamepad and "[Y] USE" or (Input.TouchEnabled and "USE" or "[F] USE")
 local status=rolling and "ROLLING" or (usable and prompt or (id and "UNAVAILABLE" or "EMPTY"))
 if not id and item then status="ACTIVE" end
 if effectLeft>0 then status=status.." · "..math.ceil(effectLeft).."s" end
 gui.Item.Text=status
 gui.Item.Active=usable;gui.Item.AutoButtonColor=usable
 gui.Item.BackgroundTransparency=usable and .12 or .55
 local inkLeft=(model:GetAttribute("InkUntil") or 0)-now
 self.bubbles.Visible=(model:GetAttribute("BubbleVisionUntil") or 0)>now
 self.ink.Visible=inkLeft>0
 if self.ink.Visible then self.ink.ImageTransparency=1-.94*math.clamp(inkLeft,0,1) end
end

function View:update(model,hull,seated,phase,dt,held)
 local gui,race=self.gui,self.race
 local playing=phase=="Playing"
 local driving=playing and seated
 local visible=playing and hull~=nil
 gui.Left.Visible=driving;gui.Right.Visible=driving;gui.Paddles.Visible=driving
 gui.Race.Visible=false;gui.Stats.Visible=visible and not seated
 race.Speed.Visible=driving
 local viewport=race.AbsoluteSize
 if self.touch~=Input.TouchEnabled then
  self.touch=Input.TouchEnabled
  local mode=self.touch and "Touch" or "PC"
  for _,button in {gui.Left,gui.Right,gui.Item} do
   button.Position=button:GetAttribute(mode.."Position")
   button.AnchorPoint=button:GetAttribute(mode.."Anchor")
   button.Size=button:GetAttribute(mode.."Size")
   button:FindFirstChildOfClass("UICorner").CornerRadius=button:GetAttribute(mode.."Corner")
  end
 end
 local scale=math.clamp(math.min(viewport.X/config.EdgeScaleWidth,viewport.Y/config.EdgeScaleHeight),config.MinimumControlScale,1)
 for _,o in {gui.ItemSlot,gui.Item,gui.Left,gui.Right,race.Timer,race.Speed} do o.ResponsiveScale.Scale=scale end
 if self.touch then
  for _,o in {gui.ItemSlot,race.Timer,race.Speed} do o.ResponsiveScale.Scale=scale*config.MobileInfoScale end
  gui.Left.ResponsiveScale.Scale=scale*config.MobilePaddleScale
  gui.Right.ResponsiveScale.Scale=scale*config.MobilePaddleScale
 end
 if not self.touch then gui.Item.Position=UDim2.fromOffset(gui.ItemSlot.Position.X.Offset,gui.ItemSlot.Position.Y.Offset+gui.ItemSlot.Size.Y.Offset*scale+8) end
 if not visible then
  self.speed=0;gui.Warning.Visible=false;self.ink.Visible=false;self.bubbles.Visible=false
  gui.ItemSlot.Visible=false;gui.Item.Visible=false;return
 end
 local now=workspace:GetServerTimeNow()
 self:updateItem(model,driving,now)
 for _,side in {"Left","Right"} do
  local button=gui[side]
  local active=driving and (held[side] or now-(model:GetAttribute(side.."StrokeAt") or 0)<config.FeedbackSeconds)
  button.BackgroundColor3=button:GetAttribute(active and "ActiveColor" or "IdleColor")
  button.TextColor3=active and button:GetAttribute("IdleColor") or Color3.new(1,1,1)
  button.BackgroundTransparency=active and 0 or .18
  button.Text=Input.TouchEnabled and (side=="Left" and "L" or "R") or (side=="Left" and "A" or "D")
 end
 local sync=model:GetAttribute("Sync") or ""
 gui.Paddles.Text=sync~="" and sync or (Input.TouchEnabled and "HOLD BOTH: BALANCE" or "A + D: BALANCE")
 if not seated then
  local state=game.Players.LocalPlayer:GetAttribute("PaddleState")
  gui.Stats.Text=state=="Recovering" and "Returning to kayak..." or state=="Ragdoll" and "SPLASH!" or "Swim to kayak / E to board"
 end
 local speed=(hull.AssemblyLinearVelocity*Vector3.new(1,0,1)).Magnitude
 self.speed+=(speed-self.speed)*(1-math.exp(-config.SpeedSharpness*dt))
 local fill=race.Speed.Track.Fill
 fill.Size=UDim2.new(0,fill.Size.X.Offset,math.clamp(self.speed/kayakConfig.MaxSpeed,0,1),-6*math.clamp(self.speed/kayakConfig.MaxSpeed,0,1))
 race.Speed.Value.Text=tostring(math.floor(self.speed+.5))
 local camera=workspace.CurrentCamera
 if camera then
  local position=camera:WorldToViewportPoint(hull.Position+camera.CFrame.RightVector*config.SpeedWorldOffset.X+Vector3.yAxis*config.SpeedWorldOffset.Y)
  local hullPosition,onScreen=camera:WorldToViewportPoint(hull.Position)
  local inset=game:GetService("GuiService"):GetGuiInset()
  local speedScale=race.Speed.ResponsiveScale.Scale
  local width,height=race.Speed.Size.X.Offset*speedScale,race.Speed.Size.Y.Offset*speedScale
  local rightLimit=viewport.X-width-8
  local y=math.clamp(position.Y-inset.Y-height/2,90,math.max(90,viewport.Y-height-100))
  if race.Panel.Visible and y<race.Panel.AbsolutePosition.Y+race.Panel.AbsoluteSize.Y and y+height>race.Panel.AbsolutePosition.Y then
   local below=race.Panel.AbsolutePosition.Y+race.Panel.AbsoluteSize.Y+12
   if viewport.Y>viewport.X and below+height<viewport.Y-100 then y=below
   else rightLimit=math.min(rightLimit,race.Panel.AbsolutePosition.X-width-12) end
  end
  race.Speed.Position=UDim2.fromOffset(math.clamp(math.min(position.X,hullPosition.X+viewport.X*config.SpeedMaxScreenOffset),8,math.max(8,rightLimit)),y)
  race.Speed.Visible=driving and onScreen
 end
 local hazard=game.ReplicatedStorage.PaddlePanic:GetAttribute("Disaster")
 local delay=(game.ReplicatedStorage.PaddlePanic:GetAttribute("DisasterAt") or 0)-now
 gui.Warning.Visible=driving and hazard~=nil and game.ReplicatedStorage.PaddlePanic:GetAttribute("GameMode")=="NaturalDisaster"
 gui.Warning.Text=hazard and (delay>0 and string.format("%s IN %ds",hazard,math.ceil(delay)) or hazard) or ""
end

return View
