-- Run in Edit mode. Reuses the authored UI and never changes layout or event connections.
local theme=require(game.ReplicatedStorage.PaddlePanic.UITheme)
local c=theme.Colors
local borderColor=Color3.new(1,1,1)
local root=game.StarterGui
local function component(o,class,name)
 local child=o:FindFirstChildOfClass(class)
 if not child then child=Instance.new(class);child.Name=name;child.Parent=o end
 return child
end
local function outline(o,thickness)
 local s=component(o,"UIStroke","Outline")
 s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;s.Color=borderColor;s.Thickness=thickness or theme.Stroke;s.Transparency=0
 s.LineJoinMode=Enum.LineJoinMode.Round
 if o:FindFirstAncestorWhichIsA("ScrollingFrame") then s.BorderStrokePosition=Enum.BorderStrokePosition.Inner end
end
local function rounded(o)
 component(o,"UICorner","Corner").CornerRadius=UDim.new(0,theme.Corner)
end
local function panel(o,color)
 o.BackgroundColor3=color;o.BackgroundTransparency=0;o.BorderSizePixel=0;outline(o);rounded(o)
end
local lightPanels={ServerPopup=true,PartyPopup=true,ShopPopup=true,Invitation=true,Vote=true}
local accentButtons={Solo="Main",Duo="Secondary",ServerButton="Main",PartyButton="Secondary",ShopButton="Accent",Accept="Success",Decline="Danger",Close="Danger",Leave="Danger",Exit="Secondary",Invite="Accent",Create="Accent",Item="Accent"}
local total=0
for _,o in root:GetDescendants() do
 if not o:IsA("GuiObject") or o.Name=="StickerShadow" then continue end
 total+=1
 local text=o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")
 local inIcon=o:FindFirstAncestor("Icons")~=nil
 local inTemplates=o:FindFirstAncestor("Templates")~=nil
 if o.Name=="Dim" then o.BackgroundColor3=c.Ink;continue end
 if text then
  local title=o.Name=="Title" or o.Name=="Server" or o.Name=="Countdown" or o.Name=="MapName"
  o.Font=title and theme.Fonts.Title or theme.Fonts.Body
  o.TextColor3=c.Cream;o.TextStrokeColor3=c.Ink;o.TextStrokeTransparency=1
  local a=o.Parent
  while a and a~=root do
   if lightPanels[a.Name] or a:IsA("GuiButton") then o.TextColor3=c.Ink;break end
   a=a.Parent
  end
  if o.Name=="Count" then o.TextColor3=c.Ink;o.BackgroundColor3=c.Accent;o.BackgroundTransparency=0;rounded(o) end
  if title and o.TextColor3~=c.Ink then o.TextColor3=c.Main end
  if o.Name=="Value" or o.Name=="Rank" or o.Name=="Place" then o.Font=theme.Fonts.Body end
 end
 if o:IsA("GuiButton") then
  panel(o,c[accentButtons[o.Name] or "Main"]);o.AutoButtonColor=false
  if text then o.TextColor3=c.Ink end
  if o.Name:match("^Option") then o.BackgroundColor3=c.Cream end
  local shadow=o:FindFirstChild("StickerShadow")
  if not shadow then
   shadow=Instance.new("Frame");shadow.Name="StickerShadow";shadow.Parent=o
   shadow.Position=UDim2.new(0,0,1,0);shadow.Size=UDim2.new(1,0,0,theme.Shadow)
   shadow.BorderSizePixel=0;shadow.Active=false;shadow.BackgroundColor3=c.Ink;shadow.ZIndex=o.ZIndex
   local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,theme.Shadow);corner.Parent=shadow
  end
  if not o:FindFirstChildOfClass("UIScale") then component(o,"UIScale","StickerScale") end
 elseif o:IsA("TextBox") then
  panel(o,c.Cream);o.TextColor3=c.Ink;o.PlaceholderColor3=c.Ink
 elseif inIcon then
  if o.BackgroundTransparency<1 then
   local palette={Body=c.Cream,FinL=c.Secondary,FinR=c.Secondary,Flame=c.Accent,Shield=c.Main,Tip=c.Main,Bomb=c.Main,Fuse=c.Accent,Fruit=c.Accent,Inset=c.Ink,Horizontal=c.Success,Vertical=c.Success}
   o.BackgroundColor3=palette[o.Name] or c.Main
   if o.Name~="Inset" then outline(o,2) end
  end
 elseif o:IsA("Frame") or o:IsA("ScrollingFrame") then
  if o.BackgroundTransparency<1 and not inTemplates then
   if o.Name=="Fill" then o.BackgroundColor3=c.Main
   elseif o.Name=="Track" or o.Name=="ProgressTrack" then panel(o,c.Ink)
   else panel(o,lightPanels[o.Name] and c.Cream or c.Ink) end
  end
 elseif text and o.BackgroundTransparency<1 then
  panel(o,o.Name=="Warning" and c.Danger or c.Ink)
 end
 if o.Name=="Title" or o.Name=="Server" then
  if lightPanels[o.Parent.Name] then
   o.BackgroundColor3=c.Main;o.BackgroundTransparency=0;o.TextColor3=c.Ink;rounded(o)
  end
 end
 if o.Name=="Countdown" then o.TextColor3=c.Accent;o.TextStrokeTransparency=0 end
 if o.Name=="Notice" and o.Parent.Name=="RacePresentation" then o.TextColor3=c.Accent;o.TextStrokeTransparency=0 end
 if o.Name=="Crew" then o.TextColor3=c.Cream;o.TextStrokeTransparency=0 end
end
-- State colours consumed by existing gameplay presentation code.
for _,b in {root.PaddleHUD.Left,root.PaddleHUD.Right} do b:SetAttribute("IdleColor",c.Ink);b:SetAttribute("ActiveColor",c.Main) end
root.RaceHUD.Timer:SetAttribute("NormalColor",c.Cream);root.RaceHUD.Timer:SetAttribute("UrgentColor",c.Danger)
local templates=root.RaceHUD.Templates
templates.TeamMarker:SetAttribute("OwnColor",c.Accent);templates.TeamMarker:SetAttribute("OtherColor",c.Cream);templates.TeamMarker:SetAttribute("DNFColor",c.Danger)
templates.Gate:SetAttribute("NextColor",c.Accent);templates.Gate.TextColor3=c.Cream
templates.RouteSegment.BackgroundColor3=c.Main
root.SessionHUD.Coins.Value.TextColor3=c.Accent
-- Transparent grouping containers must remain transparent and undecorated.
for _,o in {root.SessionHUD.Lobby,root.RaceHUD.Panel} do
 local s=o:FindFirstChildOfClass("UIStroke");if s then s.Color=borderColor;s.Transparency=0 end
end
for _,o in root:GetDescendants() do
 if o:IsA("UIStroke") then o.Color=borderColor;o.Transparency=0 end
end
return {styled=total}
