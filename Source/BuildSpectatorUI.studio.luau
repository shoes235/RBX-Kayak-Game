-- Run once in Studio Edit mode. Creates persistent, editable HUD objects.
local gui=game.StarterGui.PaddleHUD
assert(not gui:FindFirstChild("Spectator"),"Spectator UI already exists")
local panel=Instance.new("Frame")
panel.Name="Spectator"
panel.AnchorPoint=Vector2.new(.5,1)
panel.Position=UDim2.new(.5,0,1,-20)
panel.Size=UDim2.new(.9,0,0,158)
panel.BackgroundColor3=gui.RoundInfo.BackgroundColor3
panel.BackgroundTransparency=.12
panel.BorderSizePixel=0
panel.Visible=false
local size=Instance.new("UISizeConstraint")
size.MaxSize=Vector2.new(620,158)
size.Parent=panel
local corner=Instance.new("UICorner")
corner.CornerRadius=UDim.new(0,12)
corner.Parent=panel
local function label(name,text,y,height)
 local v=gui.Stats:Clone()
 v.Name=name;v.Text=text;v.AnchorPoint=Vector2.zero
 v.Position=UDim2.new(.03,0,0,y);v.Size=UDim2.new(.94,0,0,height)
 v.BackgroundTransparency=1;v.TextScaled=true;v.Visible=true
 v.TextWrapped=true
 v.Parent=panel
 local bound=v:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
 bound.MinTextSize=10;bound.MaxTextSize=18;bound.Parent=v
 return v
end
label("Title","SPECTATING",8,21).TextColor3=gui.Lobby.Solo.BackgroundColor3
label("Team","Team members",32,25)
label("Progress","#1 · Checkpoints 0 / 0",60,22)
local function button(name,text,x,width)
 local v=gui.RoundInfo.AFK:Clone()
 v.Name=name;v.Text=text;v.AnchorPoint=Vector2.zero
 v.Position=UDim2.new(x,0,0,98);v.Size=UDim2.new(width,0,0,48)
 v.Visible=true;v.TextScaled=true;v.Parent=panel
 local bound=v:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
 bound.MinTextSize=10;bound.MaxTextSize=18;bound.Parent=v
end
button("Previous","◀ PREV",.03,.27)
button("Exit","EXIT TO LOBBY",.32,.36)
button("Next","NEXT ▶",.70,.27)
panel.Parent=gui
local enter=gui.RoundInfo.AFK:Clone()
enter.Name="Spectate";enter.Text="SPECTATE"
enter.AnchorPoint=Vector2.new(.5,1)
enter.Position=UDim2.new(.5,0,1,-24);enter.Size=UDim2.fromOffset(180,48)
enter.Visible=false;enter.Parent=gui
return "Editable Spectator panel and lobby button created"
