-- Receipt handling and sound remain in the draw controller. This view animates confirmed results.
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local Presentation={}
Presentation.__index=Presentation
local scale=UDim2.fromScale
local white=Color3.new(1,1,1)
local ink=Color3.fromHex("20304B")
local gold=Color3.fromHex("FFC63B")
local introTime=.54
local styles={
 Common={rays=0,stars=0,wash=.12},
 Uncommon={rays=0,stars=3,wash=.24},
 Rare={rays=14,stars=5,wash=.36},
 Epic={rays=0,stars=7,wash=.46,pulse=true},
 Legendary={rays=22,stars=9,wash=.62,pulse=true},
}

local function make(class,parent,name,properties)
 local object=Instance.new(class);object.Name=name
 for key,value in properties do object[key]=value end
 object.Parent=parent
 return object
end
local function disc(parent,name,z)
 local o=make("Frame",parent,name,{AnchorPoint=Vector2.new(.5,.5),Position=scale(.5,.5),
  Size=scale(1,1),BackgroundColor3=white,BorderSizePixel=0,ZIndex=z})
 make("UICorner",o,"Round",{CornerRadius=UDim.new(.5,0)})
 return o
end
local function progress(t,start,duration)
 return math.clamp((t-start)/duration,0,1)
end
local function pop(t)
 return TweenService:GetValue(t,Enum.EasingStyle.Back,Enum.EasingDirection.Out)
end
local function makeStage(panel)
 local stage=make("Frame",panel,"Stage",{Position=scale(.008,.125),Size=scale(.984,.50),
  BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=true,ZIndex=1})
 local dots=make("ImageLabel",stage,"Halftone",{Size=scale(1,1),BackgroundTransparency=1,
  Image="rbxassetid://134203995155583",ImageTransparency=.79,ScaleType=Enum.ScaleType.Stretch,ZIndex=1})
 local rays=make("Frame",stage,"Rays",{Size=scale(1,1),BackgroundTransparency=1,ZIndex=2})
 for i=1,styles.Legendary.rays do
  local ray=make("Frame",rays,"Ray"..i,{AnchorPoint=Vector2.new(.5,.5),BackgroundColor3=white,
   BorderSizePixel=0,Visible=false,ZIndex=2})
  make("UIGradient",ray,"Fade",{Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.19,.5),NumberSequenceKeypoint.new(.72,.02),NumberSequenceKeypoint.new(1,.40),
  })})
 end
 local halo=disc(stage,"Halo",3)
 halo.BackgroundTransparency=.46
 local inner=disc(halo,"Core",3);inner.Size=scale(.75,.75);inner.BackgroundTransparency=.46
 local ring=disc(stage,"HaloPulse",4);ring.BackgroundTransparency=1
 make("UIStroke",ring,"Ring",{Color=white,Thickness=3,Transparency=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
 local stars=make("Frame",stage,"Stars",{Size=scale(1,1),BackgroundTransparency=1,ZIndex=5})
 for i=1,styles.Legendary.stars do
  make("ImageLabel",stars,"Star"..i,{AnchorPoint=Vector2.new(.5,.5),BackgroundTransparency=1,
   Image="rbxasset://textures/particles/sparkles_main.dds",ScaleType=Enum.ScaleType.Fit,Visible=false,ZIndex=5})
 end
 return stage,dots,rays,halo,ring,stars
end

function Presentation.new(panel,colors)
 local self=setmetatable({panel=panel,colors=colors,stars={},rays={}},Presentation)
 self.stage,self.dots,self.rayFolder,self.halo,self.ring,self.starFolder=makeStage(panel)
 for i=1,styles.Legendary.rays do self.rays[i]=self.rayFolder["Ray"..i] end
 for i=1,styles.Legendary.stars do self.stars[i]=self.starFolder["Star"..i] end
 self.heading=panel.Heading
 self.heading.Rotation=-3;self.heading.TextColor3=Color3.fromHex("FFF580")
 make("UIStroke",self.heading,"Ink",{Color=ink,Thickness=2.6,ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual,LineJoinMode=Enum.LineJoinMode.Round})
 self.headingShadow=self.heading:Clone();self.headingShadow.Name="HeadingShadow";self.headingShadow.ZIndex=self.heading.ZIndex-1
 self.headingShadow.TextColor3=ink;self.headingShadow.Position=self.heading.Position+UDim2.fromOffset(2,4);self.headingShadow.Parent=panel
 self.art=panel.Art;self.artBase=self.art.Position
 self.iconScale=make("UIScale",self.art,"RevealScale",{Scale=1})
 self.titleScale=make("UIScale",self.heading,"RevealScale",{Scale=1})
 self.shadowScale=make("UIScale",self.headingShadow,"RevealScale",{Scale=1})
 self.name=panel:FindFirstChild("Name");self.rarity=panel.Rarity;self.effect=panel.Effect;self.badge=panel.New
 self.badge.Rotation=9
 self.resize=self.stage:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:_layout() end)
 return self
end

function Presentation:_layout()
 if not self.style then return end
 local size=self.stage.AbsoluteSize
 if size.X<=0 or size.Y<=0 then return end
 local minimum=math.min(size.X,size.Y)
 local diameter=minimum*.94
 self.halo.Size=scale(diameter/size.X,diameter/size.Y)
 self.ring.Size=self.halo.Size
 for i,ray in self.rays do
  ray.Visible=i<=self.style.rays
  if not ray.Visible then continue end
  local angle=(i-.40)*2*math.pi/self.style.rays
  local x,y=math.cos(angle),math.sin(angle)
  local outer=math.min(size.X*.51/math.max(.001,math.abs(x)),size.Y*.51/math.max(.001,math.abs(y)))
  local inner=minimum*(i%2==0 and .21 or .30)
  local center=(outer+inner)/2
  ray.Position=scale(.5+x*center/size.X,.5+y*center/size.Y)
  ray.Size=scale((outer-inner)/size.X,(i%3==0 and .047 or .020)*minimum/size.Y)
  ray.Rotation=math.deg(angle)
 end
 for i,star in self.stars do
  star.Visible=i<=self.style.stars
  if not star.Visible then continue end
  local angle=(i+.16)*2*math.pi/self.style.stars
  local dx=math.min(size.X*.43,minimum*(.53+.05*(i%3)))*math.cos(angle)
  local dy=size.Y*(.28+.08*(i%2))*math.sin(angle)
  star.Position=scale(.5+dx/size.X,.5+dy/size.Y)
  local diameter=minimum*(i%3==1 and .13 or .08)
  star.Size=scale(diameter/size.X,diameter/size.Y);star.Rotation=(i%3-1)*9
 end
end

function Presentation:_sample(t,animate)
 local title=animate and progress(t,0,.21) or 1
 local image=animate and progress(t,.07,.29) or 1
 local info=animate and progress(t,.21,.19) or 1
 local description=animate and progress(t,.29,.18) or 1
 local actions=animate and progress(t,.36,.18) or 1
 self.titleScale.Scale=.75+.25*pop(title);self.shadowScale.Scale=self.titleScale.Scale
 self.iconScale.Scale=.55+.45*pop(image)
 self.art.Visible=self.hasArt and image>0
 self.art.Position=self.artBase+scale(0,((1-image)*.028)+.006*math.sin(math.max(0,t-introTime)*2.5))
 self.name.TextTransparency=1-info;self.rarity.TextTransparency=1-info
 self.rarity.BackgroundTransparency=1-info;self.rarity.Outline.Transparency=1-info
 self.effect.TextTransparency=1-description
 self.badge.Visible=self.isNew and info>0
 self.panel.Done.Visible=actions>0;self.panel.Inventory.Visible=actions>0
 self.panel.Done.TextTransparency=1-actions;self.panel.Inventory.TextTransparency=1-actions
 self.panel.Done.BackgroundTransparency=1-actions;self.panel.Inventory.BackgroundTransparency=1-actions
 self.panel.Done.Outline.Transparency=1-actions;self.panel.Inventory.Outline.Transparency=1-actions
 if self.style.pulse and animate and t<.85 then
  local k=progress(t,.12,.73)
  self.ring.Visible=k>0 and k<1
  self.ring.Size=UDim2.fromScale(self.halo.Size.X.Scale*(.67+.62*k),self.halo.Size.Y.Scale*(.67+.62*k))
  self.ring.Ring.Transparency=.20+.80*k
 else self.ring.Visible=false end
 for i=1,self.style.stars do
  local star=self.stars[i]
  local k=animate and progress(t,.09+i*.025,.21) or 1
  star.ImageTransparency=1-k*(.75+.22*math.sin(t*2.3+i*1.8))
 end
end

function Presentation:show(rarity,isNew,hasArt,animate)
 self:cancel()
 self.style=styles[rarity] or styles.Common
 self.isNew=isNew;self.hasArt=hasArt
 local tint=self.colors[rarity] or self.colors.Common
 local color=rarity=="Legendary" and gold or tint
 self.panel:SetAttribute("Rarity",rarity);self.panel:SetAttribute("Animating",animate)
 self.panel:SetAttribute("IdleHover",not animate and hasArt)
 self.panel.Wash.Color=ColorSequence.new({
  ColorSequenceKeypoint.new(0,white:Lerp(color,self.style.wash*.65)),
  ColorSequenceKeypoint.new(.58,white:Lerp(color,self.style.wash)),
  ColorSequenceKeypoint.new(1,white:Lerp(color,.12)),
 })
 self.panel.Outline.Color=color:Lerp(ink,.26)
 self.halo.BackgroundColor3=color:Lerp(white,.40);self.halo.Core.BackgroundColor3=white
 self.halo.Visible=rarity~="Common"
 self.dots.ImageColor3=color:Lerp(ink,.35);self.dots.ImageTransparency=rarity=="Common" and .94 or .80
 self.ring.Ring.Color=color:Lerp(white,.38)
 for i,ray in self.rays do
  ray.BackgroundColor3=i%2==0 and white or color
  ray.BackgroundTransparency=rarity=="Legendary" and .16 or .48
 end
 for i,star in self.stars do star.ImageColor3=i%3==1 and color:Lerp(ink,.25) or color end
 self.rarity.BackgroundColor3=tint:Lerp(ink,.53);self.rarity.Outline.Color=tint
 self:_layout()
 local elapsed=animate and 0 or 1
 self:_sample(elapsed,animate)
 local entering=animate
 self.step=RunService.RenderStepped:Connect(function(dt)
  elapsed+=dt
  if entering and elapsed>=introTime then
   entering=false;self.panel:SetAttribute("Animating",false);self.panel:SetAttribute("IdleHover",hasArt)
  end
  if elapsed<.9 then self:_sample(elapsed,animate) else
   if self.ring.Visible then self.ring.Visible=false end
   -- Keep one lightweight idle movement after the brief entrance.
   self.art.Position=self.artBase+scale(0,.006*math.sin((elapsed-introTime)*2.5))
   if entering==false and self.panel.Done.BackgroundTransparency>0 then self:_sample(1,false) end
  end
 end)
end

function Presentation:cancel()
 if self.step then self.step:Disconnect();self.step=nil end
 self.panel:SetAttribute("Animating",false);self.panel:SetAttribute("IdleHover",false)
 self.ring.Visible=false
end
function Presentation:destroy()
 self:cancel();self.resize:Disconnect()
end
return Presentation
