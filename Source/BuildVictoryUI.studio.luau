assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local physics=game:GetService("PhysicsService")
local group="VictoryPresentation"
if not physics:IsCollisionGroupRegistered(group) then physics:RegisterCollisionGroup(group) end
for _,entry in physics:GetRegisteredCollisionGroups() do physics:CollisionGroupSetCollidable(group,entry.name,entry.name==group) end
local gui=game.StarterGui.SessionHUD
local shop=gui.ShopPopup
local function button(parent,name,text,position,size)
 local b=parent:FindFirstChild(name)
 if not b then b=shop.Action:Clone();b.Name=name;b.Parent=parent end
 b.Text=text;b.Position=position;b.Size=size;b.Visible=true;b.TextScaled=true
 return b
end
button(shop,"RarityFilter","등급: 전체",UDim2.fromOffset(16,105),UDim2.fromOffset(136,30))
button(shop,"ModeFilter","대상: 전체",UDim2.fromOffset(158,105),UDim2.fromOffset(138,30))
shop.Products.Position=UDim2.fromOffset(16,141);shop.Products.Size=UDim2.fromOffset(280,284)
button(shop,"VictoryRandom","랜덤: 꺼짐",UDim2.fromOffset(16,429),UDim2.fromOffset(280,24))
local hud=game.StarterGui:FindFirstChild("VictoryHUD")
if not hud then hud=Instance.new("ScreenGui");hud.Name="VictoryHUD";hud.ResetOnSpawn=false;hud.DisplayOrder=30;hud.Parent=game.StarterGui end
local caption=hud:FindFirstChild("Caption")
if not caption then caption=shop.ProductName:Clone();caption.Name="Caption";caption.Parent=hud end
caption.AnchorPoint=Vector2.new(.5,0);caption.Position=UDim2.fromScale(.5,.08);caption.Size=UDim2.fromScale(.7,.06);caption.TextScaled=true;caption.TextXAlignment=Enum.TextXAlignment.Center;caption.Visible=false
local skip=button(hud,"Skip","연출 건너뛰기",UDim2.fromScale(.5,.88),UDim2.fromScale(.35,.07));skip.AnchorPoint=Vector2.new(.5,0);skip.Visible=false
local invite=hud:FindFirstChild("Invite")
if not invite then invite=Instance.new("Frame");invite.Name="Invite";invite.Parent=hud end
invite.AnchorPoint=Vector2.new(.5,.5);invite.Position=UDim2.fromScale(.5,.5);invite.Size=UDim2.fromScale(.7,.28);invite.BackgroundColor3=shop.BackgroundColor3;invite.Visible=false
local message=invite:FindFirstChild("Message")
if not message then message=shop.Description:Clone();message.Name="Message";message.Parent=invite end
message.Position=UDim2.fromScale(.05,.05);message.Size=UDim2.fromScale(.9,.5);message.TextWrapped=true;message.TextScaled=true
button(invite,"Accept","함께하기",UDim2.fromScale(.05,.65),UDim2.fromScale(.43,.28))
button(invite,"Decline","혼자 보기",UDim2.fromScale(.52,.65),UDim2.fromScale(.43,.28))
return "Victory controls authored and editable before Play"
