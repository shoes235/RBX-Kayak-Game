-- Client presentation only. The server receipt supplies the only winning card.
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local shared = game.ReplicatedStorage:WaitForChild("PaddlePanic")
local items = require(shared:WaitForChild("ItemConfig"))
local colors = require(shared:WaitForChild("ShopCatalog")).Rarities
local theme = require(shared:WaitForChild("UITheme"))
local c = theme.Colors
local white = Color3.new(1, 1, 1)
local ink = c.Ink
local teal = Color3.fromRGB(20, 135, 162)
local rarityLabels = {Common="일반", Uncommon="고급", Rare="희귀", Epic="에픽", Legendary="전설"}
local accelerationTime, cruiseTime, brakingTime, accentTime = .50, 1.03, 1.56, .38
local runTime = accelerationTime + cruiseTime + brakingTime
local travelAtFullSpeed = accelerationTime*.5 + cruiseTime + brakingTime*.5
local bufferCards, startIndex, winningIndex = 5, 6, 22
local halftoneImage = "rbxassetid://134203995155583"
local random = Random.new()
local scale = UDim2.fromScale

local DrawReel = {}
DrawReel.__index = DrawReel

local function create(parent, class, name, props)
 local instance = Instance.new(class)
 instance.Name = name
 for key, value in props do instance[key] = value end
 instance.Parent = parent
 return instance
end

local function corner(parent, radius)
 return create(parent, "UICorner", "Corners", {CornerRadius=UDim.new(0, radius)})
end

local function text(parent, name, content, pos, size, color, layer, maximum)
 local label = create(parent, "TextLabel", name, {
  Position=pos, Size=size, BackgroundTransparency=1, BorderSizePixel=0, ZIndex=layer,
  Text=content, TextColor3=color, TextScaled=true, TextWrapped=true, Font=Enum.Font.GothamBold,
 })
 create(label, "UITextSizeConstraint", "FontSize", {MinTextSize=6, MaxTextSize=maximum})
 return label
end

local function createCard(strip, layer)
 local card = create(strip, "Frame", "Card", {
  AnchorPoint=Vector2.new(.5, .5), BackgroundColor3=white, BorderSizePixel=0, ZIndex=layer,
 })
 corner(card, 9)
 local outline = create(card, "UIStroke", "Outline", {
  Color=white, Thickness=2, ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
 })
 local gradient = create(card, "UIGradient", "RarityGradient", {Rotation=80})
 local dots = create(card, "ImageLabel", "Halftone", {
  Size=scale(1,1), Image=halftoneImage, BackgroundTransparency=1,
  ImageTransparency=.89, ZIndex=layer,
 })
 corner(dots,9)
 local icon = create(card, "ImageLabel", "ItemImage", {
  Position=scale(.025,.015), Size=scale(.95,.67), ScaleType=Enum.ScaleType.Fit,
  BackgroundTransparency=1, ZIndex=layer+1,
 })
 local name = text(card, "ItemName", "", scale(.035,.675), scale(.93,.15), ink, layer+1, 20)
 local badge = text(card, "Rarity", "", scale(.18,.835), scale(.64,.125), white, layer+1, 13)
 badge.BackgroundTransparency=0
 corner(badge, 6)
 local shade = create(card,"Frame","DistanceShade",{
  Size=scale(1,1), BackgroundColor3=ink, BorderSizePixel=0, BackgroundTransparency=1, ZIndex=layer+2,
 })
 corner(shade,9)
 local flash = create(card, "Frame", "RevealFlash", {
  Size=scale(1,1), BackgroundColor3=white, BorderSizePixel=0, BackgroundTransparency=1, ZIndex=layer+3,
 })
 corner(flash, 9)
 local zoom = create(card, "UIScale", "Emphasis", {Scale=1})
 return {frame=card, icon=icon, name=name, badge=badge, outline=outline, gradient=gradient,
  dots=dots, shade=shade, flash=flash, zoom=zoom}
end

local function setItem(card, item)
 local tint = colors[item.Rarity]
 card.outline.Color = tint:Lerp(ink,.22)
 card.gradient.Color = ColorSequence.new(tint:Lerp(white,.86), tint:Lerp(white,.31))
 card.dots.ImageColor3 = tint:Lerp(ink,.35)
 card.badge.BackgroundColor3 = tint:Lerp(ink,.48)
 card.badge.Text = rarityLabels[item.Rarity] or item.Rarity
 card.name.Text = item.DisplayName
 items.applyIcon(card.icon,item)
 card.frame:SetAttribute("ItemId",item.Id)
end

local function fadeEdge(track, side, layer)
 local fade = create(track, "Frame", side == 0 and "LeftFade" or "RightFade", {
  AnchorPoint=Vector2.new(side,0), Position=scale(side,0), Size=scale(.105,1),
  BackgroundColor3=teal:Lerp(ink,.22), BorderSizePixel=0, ZIndex=layer,
 })
 create(fade,"UIGradient","EdgeGradient",{
  Rotation=side*180, Transparency=NumberSequence.new(.03,1),
 })
end

local function buildTrack(host)
 local z = host.ZIndex
 local track = create(host, "Frame", "Track", {
  Size=scale(1,1), BackgroundColor3=white, BorderSizePixel=0,
  ClipsDescendants=true, Visible=false, ZIndex=z,
 })
 corner(track,12)
 create(track,"UIGradient","TealGradient",{
  Color=ColorSequence.new(Color3.fromRGB(102,224,221),teal), Rotation=70,
 })
 local dots = create(track, "ImageLabel", "Halftone", {
  Size=scale(1,1), Image=halftoneImage, BackgroundTransparency=1,
  ImageTransparency=.83, ImageColor3=teal, ZIndex=z+1,
 })
 corner(dots,12)
 local strip = create(track,"Frame","Strip",{
  Size=scale(1,1), BackgroundTransparency=1, BorderSizePixel=0, ZIndex=z+2,
 })
 fadeEdge(track,0,z+7)
 fadeEdge(track,1,z+7)
 local selection=create(track,"Frame","SelectionFrame",{
  AnchorPoint=Vector2.new(.5,.5), Position=scale(.5,.5), BackgroundTransparency=1,
  BorderSizePixel=0, ZIndex=z+8,
 })
 corner(selection,11)
 create(selection,"UIStroke","GoldBorder",{
  Color=c.Accent, Thickness=3, ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
 })
 local line=create(track,"Frame","CenterLine",{
  AnchorPoint=Vector2.new(.5,0), Position=scale(.5,0), Size=UDim2.new(0,2,1,0),
  BackgroundColor3=c.Accent, BorderSizePixel=0, ZIndex=z+8,
 })
 create(line,"UIGradient","MarkerFade",{
  Rotation=90, Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,.10), NumberSequenceKeypoint.new(.23,.43),
   NumberSequenceKeypoint.new(.5,.77), NumberSequenceKeypoint.new(.77,.43), NumberSequenceKeypoint.new(1,.10),
  }),
 })
 for i, glyph in {"▼","▲"} do
  local marker = text(track, i==1 and "TopMarker" or "BottomMarker", glyph,
   scale(.5,i==1 and 0 or 1), scale(.10,.17), c.Accent, z+9, 39)
  marker.AnchorPoint=Vector2.new(.5,i==1 and 0 or 1)
  marker.Font=Enum.Font.GothamBlack
  marker.TextStrokeTransparency=.14
  marker.TextStrokeColor3=ink
 end
 return track,strip,selection
end

local function createSounds(parent)
 local group=SoundService:FindFirstChild("RaceEffects")
 local click=SoundService:FindFirstChild("ButtonClickSound")
 local tickId=click and click.SoundId~="" and click.SoundId or "rbxasset://sounds/volume_slider.ogg"
 local sounds={}
 for _,cue in {
  {"Opening","rbxasset://sounds/impact_water.mp3",.23,1.32},
  {"Tick",tickId,.12,1.64},
  {"Stop","rbxasset://sounds/action_jump_land.mp3",.18,1.24},
 } do
  sounds[cue[1]]=create(parent,"Sound",cue[1],{
   SoundId=cue[2], Volume=cue[3], PlaybackSpeed=cue[4], SoundGroup=group,
  })
 end
 return sounds
end

local function playCue(sound)
 sound:Stop()
 sound:Play()
end

-- Each decoration is an independent sample from the positive weights in the user's quote.
-- Cards on either side of the reward use the very same sampler.
local function makeSequence(winner, weights)
 local entries,total={},0
 for _,item in items.Items do
  local weight=weights and weights[item.Id]
  if item.IsActive and weight and weight>0 then
   total+=weight
   table.insert(entries,{item=item,limit=total})
  end
 end
 if total==0 then return nil end
 local sequence={}
 for i=1,winningIndex+bufferCards do
  if i==winningIndex then
   sequence[i]=winner
  else
   local ticket=random:NextNumber()*total
   for _,entry in entries do
    if ticket<entry.limit then sequence[i]=entry.item;break end
   end
   sequence[i]=sequence[i] or entries[#entries].item
  end
 end
 return sequence
end

function DrawReel.new(host)
 local track,strip,selection=buildTrack(host)
 local self=setmetatable({host=host,track=track,strip=strip,selection=selection,cards={},cursor=startIndex},DrawReel)
 for i=1,bufferCards*2+1 do self.cards[i]=createCard(strip,host.ZIndex+3) end
 self.sounds=createSounds(track)
 self.resize=track:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:_layout() end)
 self.hostDestroy=host.Destroying:Connect(function() self:destroy() end)
 self:_layout()
 return self
end

function DrawReel:_layout()
 local pixels=self.track.AbsoluteSize
 local aspect=pixels.X/math.max(1,pixels.Y)
 local width=math.clamp(.83/math.max(.01,aspect),.18,.53)
 self.pitch=width*1.10
 local height=math.min(.82,width*aspect/1.02)
 self.selection.Size=scale(width*1.08,height*1.08)
 for _,card in self.cards do card.frame.Size=scale(width,height) end
 if self.sequence then self:_move(self.cursor,true) end
end

function DrawReel:_move(cursor,force)
 self.cursor=cursor
 self.strip.Position=scale(.5-(cursor-1)*self.pitch,0)
 local center=math.floor(cursor+.5)
 local refreshCards=self.center~=center or force
 self.center=center
 for index=center-bufferCards,center+bufferCards do
  local card=self.cards[(index-1)%#self.cards+1]
  if refreshCards then
   local item=self.sequence[index]
   card.frame.Visible=item~=nil
   if item then
    if card.item~=item then
     setItem(card,item)
     card.item=item
    end
    card.frame.Name=index==winningIndex and "RewardCard" or "Card"
    card.frame.Position=scale((index-1)*self.pitch,.5)
    if index==winningIndex then self.winningCard=card end
   end
  end
  local distance=math.min(1,math.abs(index-cursor)*self.pitch*2)
  card.shade.BackgroundTransparency=1-.23*distance
 end
end

function DrawReel:_stop(silent)
 if self.stopped then return end
 self.stopped=true
 self:_move(winningIndex,true)
 self.winningCard.outline.Thickness=3
 self.host:SetAttribute("CenteredItemId",self.winner.Id)
 self.sounds.Tick:Stop()
 if not silent then playCue(self.sounds.Stop) end
end

function DrawReel:_finish(silent)
 if not self.active then return end
 self.active=false
 if self.step then self.step:Disconnect();self.step=nil end
 if silent then
  for _,sound in self.sounds do sound:Stop() end
 end
 self:_stop(silent)
 self.winningCard.zoom.Scale=1.045
 self.winningCard.flash.BackgroundTransparency=1
 self.host:SetAttribute("Progress",1)
 self.host:SetAttribute("Running",false)
 local callback=self.callback
 self.callback=nil
 if callback then callback(silent==true) end
end

-- Integrating a smoothstep velocity ramp keeps speed continuous at the cruise boundaries.
local function rampDistance(u)
 return u*u*u*(1-.5*u)
end

local function travelFraction(elapsed)
 if elapsed<accelerationTime then
  return accelerationTime*rampDistance(elapsed/accelerationTime)/travelAtFullSpeed
 end
 local cruising=elapsed-accelerationTime
 if cruising<cruiseTime then
  return (.5*accelerationTime+cruising)/travelAtFullSpeed
 end
 local remaining=math.clamp((runTime-elapsed)/brakingTime,0,1)
 return 1-brakingTime*rampDistance(remaining)/travelAtFullSpeed
end

function DrawReel:play(winnerId, oddsItems, onFinished)
 self:cancel()
 local winner=assert(items.ById[winnerId],"Unknown server reward: "..tostring(winnerId))
 self.winner=winner
 self.callback=onFinished
 self.active=true
 self.stopped=false
 self.host:SetAttribute("Running",true)
 self.host:SetAttribute("Progress",0)
 self.track.Visible=true
 self.sequence=makeSequence(winner,oddsItems)
 if not self.sequence then
  -- A recovered receipt can arrive without its original quote. Show only the confirmed reward.
  self.sequence={[winningIndex]=winner}
  self:_finish()
  return
 end
 self:_move(startIndex,true)
 playCue(self.sounds.Opening)
 local elapsed=0
 self.step=RunService.RenderStepped:Connect(function(dt)
  elapsed+=dt
  self.host:SetAttribute("Progress",math.min(1,elapsed/(runTime+accentTime)))
  if elapsed<runTime then
   local fraction=travelFraction(elapsed)
   local previous=self.center
   self:_move(startIndex+(winningIndex-startIndex)*fraction,false)
   if previous~=self.center then playCue(self.sounds.Tick) end
  else
   self:_stop()
   local k=math.clamp((elapsed-runTime)/accentTime,0,1)
   self.winningCard.zoom.Scale=1+.045*k+.074*math.sin(math.pi*k)
   self.winningCard.flash.BackgroundTransparency=.66+.34*k
   if k>=1 then self:_finish() end
  end
 end)
end

function DrawReel:skip()
 self:_finish(true)
end

function DrawReel:cancel()
 self.active=false
 self.callback=nil
 if self.step then self.step:Disconnect();self.step=nil end
 for _,sound in self.sounds do sound:Stop() end
 if self.winningCard then
  self.winningCard.zoom.Scale=1
  self.winningCard.flash.BackgroundTransparency=1
  self.winningCard.outline.Thickness=2
 end
 self.sequence=nil
 self.winningCard=nil
 self.center=nil
 self.track.Visible=false
 self.host:SetAttribute("Running",false)
 self.host:SetAttribute("Progress",0)
 self.host:SetAttribute("CenteredItemId",nil)
end

function DrawReel:destroy()
 if self.destroyed then return end
 self.destroyed=true
 self:cancel()
 self.resize:Disconnect()
 self.hostDestroy:Disconnect()
 self.track:Destroy()
end

return DrawReel
