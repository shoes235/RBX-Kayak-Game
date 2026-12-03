-- Run after BuildSessionUI in Edit mode. Reparents the existing authored controls.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local gui=game.StarterGui.SessionHUD
assert(not gui:FindFirstChild("ServerPopup"),"Popups already configured")
local lobby=gui.Lobby
local function panel(name,w,h)
 local p=Instance.new("Frame");p.Name=name;p.Size=UDim2.fromOffset(w,h)
 p.AnchorPoint=Vector2.new(.5,.5);p.Position=UDim2.fromScale(.5,.5)
 p.BackgroundColor3=lobby.BackgroundColor3;p.BackgroundTransparency=.05;p.BorderSizePixel=0;p.Visible=false;p.ZIndex=4
 lobby.Corner:Clone().Parent=p;lobby.Outline:Clone().Parent=p;lobby.ResponsiveScale:Clone().Parent=p
 p.Parent=gui;return p
end
local function move(name,parent,x,y,w,h)
 local object=lobby[name];object.Parent=parent
 object.Position=UDim2.fromOffset(x,y);object.Size=UDim2.fromOffset(w,h)
 return object
end
local function button(parent,name,text,x,y,w,h)
 local b=gui.ServerPopup.Solo:Clone();b.Name=name;b.Text=text
 b.Position=UDim2.fromOffset(x,y);b.Size=UDim2.fromOffset(w,h);b.Parent=parent;return b
end
local server=panel("ServerPopup",400,230)
move("Server",server,16,16,320,32)
move("Solo",server,16,64,178,64)
move("Duo",server,206,64,178,64)
move("Matching",server,16,140,368,32)
move("Notice",server,16,178,368,36)
button(server,"Close","×",350,12,36,36)
local party=panel("PartyPopup",400,300)
move("Party",party,16,54,368,32)
move("Create",party,16,94,178,40)
move("Leave",party,206,94,178,40)
move("Target",party,16,144,238,44)
move("Invite",party,264,144,120,44)
move("Next",party,16,198,368,40)
local title=server.Server:Clone();title.Name="Title";title.Text="PARTY";title.Size=UDim2.fromOffset(320,32);title.Parent=party
local notice=server.Notice:Clone();notice.Position=UDim2.fromOffset(16,248);notice.Parent=party
button(party,"Close","×",350,12,36,36)
lobby.Size=UDim2.fromOffset(122,106);lobby.Position=UDim2.new(0,14,.5,0);lobby.AnchorPoint=Vector2.new(0,.5)
lobby.BackgroundTransparency=1;lobby.Outline.Enabled=false
button(lobby,"ServerButton","SERVERS",0,0,122,48)
button(lobby,"PartyButton","PARTY",0,58,122,48)
local dim=Instance.new("TextButton");dim.Name="Dim";dim.Text="";dim.AutoButtonColor=false
dim.Size=UDim2.fromScale(1,1);dim.BackgroundColor3=Color3.new();dim.BackgroundTransparency=.4
dim.BorderSizePixel=0;dim.ZIndex=3;dim.Visible=false;dim.Parent=gui
gui.Invitation.Position=UDim2.fromScale(.5,.5);gui.Invitation.AnchorPoint=Vector2.new(.5,.5);gui.Invitation.ZIndex=5
gui.Vote.ZIndex=4
gui.Vote:SetAttribute("WideSize",gui.Vote.Size)
gui.Vote:SetAttribute("CompactSize",UDim2.fromOffset(360,510))
gui.Vote.Title.Size=UDim2.new(1,-24,0,32)
for i=1,4 do
 local b=gui.Vote["Option"..i]
 b:SetAttribute("WidePosition",b.Position);b:SetAttribute("WideSize",b.Size)
 b:SetAttribute("CompactPosition",UDim2.fromOffset(12,48+(i-1)*114))
 b:SetAttribute("CompactSize",UDim2.fromOffset(336,108))
 for _,name in {"Title","Description","Count"} do local label=b[name];label.Size=UDim2.new(1,-16,0,label.Size.Y.Offset) end
end
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
lobby.Size=UDim2.fromOffset(122,164)
lobby.ServerButton.Position=UDim2.fromOffset(0,58)
lobby.PartyButton.Position=UDim2.fromOffset(0,116)
button(lobby,"ShopButton","SHOP",0,0,122,48)
local shop=panel("ShopPopup",400,230)
local heading=server.Server:Clone();heading.Name="Title";heading.Text="SHOP";heading.Parent=shop
local empty=server.Matching:Clone();empty.Name="Empty";empty.Text="No items are available.";empty.Position=UDim2.fromOffset(16,76);empty.Size=UDim2.fromOffset(368,92);empty.Parent=shop
button(shop,"Close","×",350,12,36,36)
local coins=panel("Coins",170,44);coins.Visible=true;coins.ZIndex=2;coins.AnchorPoint=Vector2.zero;coins.Position=UDim2.fromOffset(14,14)
local value=server.Server:Clone();value.Name="Value";value.Text="COINS  0";value.Position=UDim2.fromOffset(10,6);value.Size=UDim2.fromOffset(150,32);value.TextColor3=Color3.fromRGB(255,219,70);value.TextXAlignment=Enum.TextXAlignment.Left;value.Parent=coins
local hud=game.StarterGui.PaddleHUD
hud.ItemSlot.Position=UDim2.fromOffset(14,70)
hud.RoundInfo:SetAttribute("LandscapePosition",hud.RoundInfo.Position)
hud.RoundInfo:SetAttribute("PortraitPosition",UDim2.new(.5,0,0,70))
return "Shop/server/party popups and top-left coins configured"
