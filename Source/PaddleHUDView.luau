local View={}
View.__index=View
local Input=game:GetService("UserInputService")
local config=require(game.ReplicatedStorage.PaddlePanic.HUDConfig)
local kayakConfig=require(game.ReplicatedStorage.PaddlePanic.KayakConfig)
local names={}
for _,item in require(game.ReplicatedStorage.PaddlePanic.ItemConfig).Items do names[item.Id]=item.Name end

function View.new(gui,race)
 return setmetatable({gui=gui,race=race,speed=0},View)
end

function View:update(model,hull,seated,phase,dt,held)
 local gui,race=self.gui,self.race
 local playing=phase=="Playing"
 local driving=playing and seated
 local visible=playing and hull~=nil
 gui.ItemSlot.Visible=visible;gui.Item.Visible=visible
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
 if not visible then self.speed=0;gui.Warning.Visible=false;return end
 local now=workspace:GetServerTimeNow()
 local id=model:GetAttribute("Item")
 for _,icon in gui.ItemSlot.Icons:GetChildren() do icon.Visible=icon.Name==id end
 gui.ItemSlot.NameLabel.Text=names[id] or "EMPTY"
 gui.Item.Text=id and (driving and (Input.TouchEnabled and "USE" or "USE [F]") or "UNAVAILABLE") or (Input.TouchEnabled and "NO ITEM" or "[F] EMPTY")
 gui.Item.Active=driving and id~=nil
 gui.Item.AutoButtonColor=gui.Item.Active
 gui.Item.BackgroundTransparency=gui.Item.Active and .12 or .55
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
