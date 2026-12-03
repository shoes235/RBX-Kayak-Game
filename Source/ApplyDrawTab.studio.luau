assert(not game:GetService("RunService"):IsRunning(),"Edit mode required")
local hud=game.StarterGui:WaitForChild("SessionHUD")
local shop=hud:WaitForChild("ShopPopup")
local categories=shop:WaitForChild("Categories")
local drawTab=categories:FindFirstChild("Draw")
if not drawTab then
 drawTab=categories.Daily:Clone()
 drawTab.Name="Draw";drawTab.Text="DRAW";drawTab.Parent=categories
 local gap=categories.UIListLayout.Padding
 categories.CanvasSize=UDim2.new();categories.AutomaticCanvasSize=Enum.AutomaticSize.None
 for index,button in {categories.Daily,drawTab,categories.Inventory,categories.Cash} do
  button.LayoutOrder=index
  button.Size=UDim2.new((1-3*gap.Scale)/4,-math.ceil(3*gap.Offset/4),button.Size.Y.Scale,button.Size.Y.Offset)
 end
 categories.Daily.Text="SHOP"
end

-- Initialize missing authored objects only. Reapplying this script preserves Inspector edits.
local function ensure(parent,class,name,props)
 local existing=parent:FindFirstChild(name)
 if existing then assert(existing:IsA(class),existing:GetFullName().." requires "..class);return existing end
 local o=Instance.new(class);o.Name=name
 for k,v in props do o[k]=v end
 o.Parent=parent
 return o
end
local panel=ensure(shop,"Frame","DrawPanel",{BackgroundTransparency=1,ZIndex=shop.DailyProducts.ZIndex,
 Position=shop.DailyProducts.Position,Size=shop.DailyProducts.Size,Visible=false})
-- Older DRAW panels used the shorter daily product grid and left its footer blank.
-- Migrate only that original geometry, leaving any authored custom panel size intact.
local daily=shop.DailyProducts
if panel.Position==daily.Position and panel.Size==daily.Size then
 panel.Size=UDim2.new(daily.Size.X.Scale,daily.Size.X.Offset,1-daily.Position.Y.Scale,-daily.Position.Y.Offset-20)
end
local s=UDim2.fromScale
local white=Color3.new(1,1,1)
local ink=Color3.fromHex("243047")
local function rounded(o,name,corner)
 return ensure(o,"UICorner",name,{CornerRadius=UDim.new(0,corner)})
end
local function outline(o,thickness)
 return ensure(o,"UIStroke","Outline",{Color=white,Thickness=thickness,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
  BorderStrokePosition=Enum.BorderStrokePosition.Inner,LineJoinMode=Enum.LineJoinMode.Round})
end
local function label(parent,name,text,pos,size,align,font,maximum)
 local o=ensure(parent,"TextLabel",name,{Position=pos,Size=size,Text=text,TextColor3=ink,TextScaled=true,TextWrapped=false,
  TextXAlignment=align,Font=font,BackgroundTransparency=1,ZIndex=3})
 local limit=ensure(o,"UITextSizeConstraint","FontLimit",{MinTextSize=6,MaxTextSize=maximum})
 if limit:GetAttribute("WideMaximum")==nil then limit:SetAttribute("WideMaximum",limit.MaxTextSize) end
 return o
end
local card=ensure(panel,"TextButton","DrawCardTemplate",{Text="",Visible=false,AutoButtonColor=false,
 Size=UDim2.fromOffset(240,350),BorderSizePixel=0,BackgroundColor3=white})
rounded(card,"Corner",13);outline(card,3)
ensure(card,"UIGradient","Wash",{Rotation=90})
label(card,"Name","랜덤박스",s(.04,.015),s(.92,.105),Enum.TextXAlignment.Center,Enum.Font.GothamBlack,25)
local field=ensure(card,"Frame","PreviewField",{Position=s(.025,.12),Size=s(.95,.39),
 BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=true,ZIndex=2})
local dotSource=shop:FindFirstChild("DitherPattern")
dotSource=dotSource and dotSource:FindFirstChild("DotTexture")
local dots=ensure(field,"ImageLabel","Halftone",{Position=s(0,0),Size=s(1,1),BackgroundTransparency=1,
 Image=dotSource and dotSource.Image or "rbxassetid://134203995155583",ImageTransparency=.83,
 ScaleType=Enum.ScaleType.Stretch,ZIndex=1})
rounded(dots,"Corner",9)
local rays=ensure(field,"Frame","Rays",{Size=s(1,1),BackgroundTransparency=1,ZIndex=1,ClipsDescendants=true})
for i=1,12 do
 local angle=(i-1)*math.pi/6
 local ray=ensure(rays,"Frame","Ray"..i,{AnchorPoint=Vector2.new(.5,.5),
  Position=s(.5+.29*math.cos(angle),.53+.35*math.sin(angle)),Size=s(.32,.038),Rotation=math.deg(angle),
  BackgroundColor3=white,BackgroundTransparency=.44,BorderSizePixel=0})
 rounded(ray,"Round",8)
end
ensure(field,"ViewportFrame","Model",{Position=s(.015,0),Size=s(.97,1),ZIndex=2,BackgroundTransparency=1,
 Ambient=Color3.fromRGB(220,224,234),LightColor=white,LightDirection=Vector3.new(-1,-2,1)})
local rates=ensure(card,"Frame","Rates",{Position=s(.055,.515),Size=s(.89,.295),
 BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2})
ensure(rates,"UIListLayout","Rows",{SortOrder=Enum.SortOrder.LayoutOrder,VerticalAlignment=Enum.VerticalAlignment.Center})
local row=ensure(rates,"Frame","Template",{Visible=false,Size=s(1,.195),BackgroundTransparency=1,BorderSizePixel=0})
local dot=ensure(row,"Frame","Dot",{AnchorPoint=Vector2.new(0,.5),Position=s(.015,.5),Size=s(.033,.43),
 BackgroundColor3=ink,BorderSizePixel=0})
ensure(dot,"UIAspectRatioConstraint","Square",{AspectRatio=1});ensure(dot,"UICorner","Corner",{CornerRadius=UDim.new(1,0)})
label(row,"Label","희귀도",s(.085,.02),s(.50,.96),Enum.TextXAlignment.Left,Enum.Font.GothamBold,16)
label(row,"Chance","0%",s(.59,.02),s(.395,.96),Enum.TextXAlignment.Right,Enum.Font.GothamBlack,17)
local buy=ensure(card,"TextButton","Buy",{Position=s(.045,.835),Size=s(.91,.14),Text="",TextTransparency=1,
 AutoButtonColor=false,BackgroundColor3=white,BorderSizePixel=0,ZIndex=3})
rounded(buy,"Corner",9);outline(buy,2)
local iconSource=hud.Coins:FindFirstChild("CoinIcon")
local icon=ensure(buy,"ImageLabel","CoinIcon",{AnchorPoint=Vector2.new(0,.5),Position=s(.09,.5),Size=s(.19,.72),BackgroundTransparency=1,
 Image=iconSource and iconSource.Image or "rbxassetid://91564163652290",
 ImageRectOffset=iconSource and iconSource.ImageRectOffset or Vector2.new(256,128),
 ImageRectSize=iconSource and iconSource.ImageRectSize or Vector2.new(128,128),ScaleType=Enum.ScaleType.Fit,ZIndex=3})
ensure(icon,"UIAspectRatioConstraint","Square",{AspectRatio=1})
label(buy,"Amount","250",s(.29,.08),s(.62,.84),Enum.TextXAlignment.Center,Enum.Font.GothamBlack,22)
return "DRAW tab and editable card template are ready"
