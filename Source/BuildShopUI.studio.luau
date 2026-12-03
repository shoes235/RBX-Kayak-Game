assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local gui=game.StarterGui.SessionHUD
local shop=gui.ShopPopup
assert(not shop:FindFirstChild("Products"),"Shop UI already authored")
shop.Size=UDim2.fromOffset(760,500)
shop.Close.Position=UDim2.fromOffset(710,12)
shop.Empty.Visible=false
local function label(parent,name,text,x,y,w,h)
 local l=shop.Empty:Clone();l.Name=name;l.Text=text;l.Visible=true
 l.Position=UDim2.fromOffset(x,y);l.Size=UDim2.fromOffset(w,h);l.TextSize=16
 l.TextXAlignment=Enum.TextXAlignment.Left;l.Parent=parent;return l
end
local function button(parent,name,text,x,y,w,h)
 local b=gui.ServerPopup.Solo:Clone();b.Name=name;b.Text=text;b.TextSize=16
 b.Position=UDim2.fromOffset(x,y);b.Size=UDim2.fromOffset(w,h);b.Parent=parent;return b
end
local tabs=Instance.new("ScrollingFrame");tabs.Name="Categories";tabs.Position=UDim2.fromOffset(16,55)
tabs.Size=UDim2.fromOffset(728,40);tabs.BackgroundTransparency=1;tabs.BorderSizePixel=0
tabs.AutomaticCanvasSize=Enum.AutomaticSize.X;tabs.CanvasSize=UDim2.new();tabs.ScrollBarThickness=3;tabs.Parent=shop
local layout=Instance.new("UIListLayout");layout.FillDirection=Enum.FillDirection.Horizontal;layout.Padding=UDim.new(0,6);layout.SortOrder=Enum.SortOrder.LayoutOrder;layout.Parent=tabs
local tab=button(tabs,"Template","CATEGORY",0,0,118,34);tab.Visible=false
local products=Instance.new("ScrollingFrame");products.Name="Products";products.Position=UDim2.fromOffset(16,105)
products.Size=UDim2.fromOffset(280,320);products.BackgroundTransparency=1;products.BorderSizePixel=0
products.AutomaticCanvasSize=Enum.AutomaticSize.Y;products.CanvasSize=UDim2.new();products.ScrollBarThickness=4;products.Parent=shop
local list=layout:Clone();list.FillDirection=Enum.FillDirection.Vertical;list.Parent=products
local row=button(products,"Template","",0,0,272,86);row.Visible=false
label(row,"NameLabel","ITEM NAME",86,8,178,25)
label(row,"Price","PRICE",86,36,178,20)
label(row,"State","",86,59,178,20)
local function viewport(parent,name,x,y,w,h)
 local v=Instance.new("ViewportFrame");v.Name=name;v.Position=UDim2.fromOffset(x,y);v.Size=UDim2.fromOffset(w,h)
 v.BackgroundTransparency=1;v.Ambient=Color3.fromRGB(210,210,210);v.LightColor=Color3.new(1,1,1);v.Parent=parent
 local cam=Instance.new("Camera");cam.Name="PreviewCamera";cam.FieldOfView=35;cam.Parent=v
 local world=Instance.new("WorldModel");world.Name="World";world.Parent=v
 return v
end
viewport(row,"Preview",4,4,78,78)
local image=Instance.new("ImageLabel");image.Name="Thumbnail";image.BackgroundTransparency=1;image.Size=UDim2.fromOffset(78,78);image.Position=UDim2.fromOffset(4,4);image.Visible=false;image.Parent=row
label(shop,"ProductName","SELECT AN ITEM",314,105,425,30)
label(shop,"Rarity","",314,138,425,24)
viewport(shop,"Preview",314,168,425,155)
label(shop,"Description","",314,327,425,48)
label(shop,"Price","",314,378,425,25)
button(shop,"Action","BUY",314,409,205,38)
button(shop,"BuyEquip","BUY & EQUIP",529,409,210,38)
label(shop,"Notice","",16,456,728,32)
local confirm=Instance.new("Frame");confirm.Name="Confirmation";confirm.Size=UDim2.fromScale(1,1);confirm.BackgroundColor3=shop.BackgroundColor3;confirm.BackgroundTransparency=.02;confirm.Visible=false;confirm.ZIndex=8;confirm.Parent=shop
label(confirm,"Message","",40,150,680,70)
button(confirm,"Accept","CONFIRM",160,255,210,48)
button(confirm,"Cancel","CANCEL",390,255,210,48)
return "Shop templates authored"
