-- Apply to an editable place, before starting a client.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local hud = game.StarterGui.PaddleHUD
local session = game.StarterGui.SessionHUD
local info = hud.RoundInfo
local ink = Color3.fromHex("243047")
local white = Color3.new(1, 1, 1)
local function child(parent, kind, name)
 local result = parent:FindFirstChild(name) or Instance.new(kind)
 result.Name = name
 result.Parent = parent
 return result
end
local function surface(object, base, dots, transparency)
 object.BackgroundColor3 = Color3.fromHex(base)
 local stroke = object:FindFirstChildOfClass("UIStroke") or child(object, "UIStroke", "Outline")
 stroke.Color = white
 stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
 stroke.Thickness = 2
 local image = child(object, "ImageLabel", "LobbyHalftone")
 image.BackgroundTransparency = 1
 image.Size = UDim2.fromScale(1, 1)
 image.Image = "rbxassetid://126147479362617"
 image.ImageColor3 = Color3.fromHex(dots)
 image.ScaleType=Enum.ScaleType.Crop
 image.ImageTransparency = transparency or 0
 image.ZIndex = object.ZIndex
 local corner = object:FindFirstChildOfClass("UICorner")
 child(image, "UICorner", "Corner").CornerRadius = corner and corner.CornerRadius or UDim.new(0, 8)
 local shadow = object:FindFirstChild("StickerShadow")
 if shadow then shadow.BackgroundColor3 = image.ImageColor3 end
end
local function label(parent,name,text,x,width)
 local view = child(parent,"TextLabel",name)
 view.BackgroundTransparency = 1
 view.Position = UDim2.new(0,x,0,3)
 view.Size = UDim2.new(width, width==1 and -x-5 or 28,1,-6)
 view.Text = text
 view.TextScaled = true
 view.Font = Enum.Font.GothamBlack
 view.TextColor3 = ink
 view.ZIndex = parent.ZIndex+2
 child(view,"UITextSizeConstraint","TextBounds").MaxTextSize = 23
 return view
end
local function comicIcon(parent,name,index,x,size)
 local old=parent:FindFirstChild(name)
 if old and old:IsA("TextLabel") then old:Destroy() end
 local icon=child(parent,"ImageLabel",name)
 parent.ClipsDescendants=false
 icon.BackgroundTransparency=1
 icon.AnchorPoint=Vector2.new(0,.5)
 icon.Position=UDim2.new(0,x,.5,0)
 icon.Size=UDim2.fromOffset(size,size)
 icon.Image="rbxassetid://91564163652290"
 icon.ImageRectOffset=Vector2.new(index%3*128,math.floor(index/3)*128)
 icon.ImageRectSize=Vector2.new(128,128)
 icon.ZIndex=parent.ZIndex+2
end
local translations = {}
local function title(button,base,dots,icon,en,ko)
 local shadow=child(button,"Frame","StickerShadow")
 shadow.Position=UDim2.fromScale(0,1)
 shadow.Size=UDim2.new(1,0,0,4)
 shadow.BorderSizePixel=0
 shadow.Active=false
 button.AutoButtonColor=false
 surface(button,base,dots)
 button.TextTransparency = 1
 comicIcon(button,"LobbyIcon",icon,-10,52)
 label(button,"LobbyCaption",en,45,1)
 translations[en] = ko
end
title(session.Lobby.ShopButton,"FFD447","E8AF25",0,"Shop","Shop")
title(session.Lobby.ServerButton,"43C6E8","198FBF",1,"Servers","Servers")
title(session.Lobby.PartyButton,"FF8243","D95D29",2,"Party","Party")
local settings=session.Lobby:FindFirstChild("SettingsButton")
if settings then title(settings,"A6B1C3","758399",3,"Settings","Settings") end
local spectate=info:FindFirstChild("Spectate") or hud.Spectate
spectate.Parent=info
spectate.AnchorPoint=Vector2.new(1,0)
local afk=info.AFK
spectate.Position=UDim2.new(afk.Position.X.Scale+afk.Size.X.Scale,afk.Position.X.Offset+afk.Size.X.Offset,afk.Position.Y.Scale+afk.Size.Y.Scale,afk.Position.Y.Offset+afk.Size.Y.Offset+10)
spectate.Size=UDim2.new(afk.Size.X.Scale,afk.Size.X.Offset,0,36)
info.ClipsDescendants=false
title(spectate,"FFD447","E8AF25",4,"Spectate","Spectate")
surface(info,"198FBF","2DAFD6",.65)
info.Status.ZIndex=info.ZIndex+2
info.Status.TextColor3=white
local timer=label(info,"LobbyTimer","00:00",0,1)
timer.Position=UDim2.new(.43,0,0,2)
timer.Size=UDim2.new(.25,0,0,36)
timer.TextColor3=white
timer.Visible=false
info.Results.ZIndex=info.Status.ZIndex
afk.ZIndex=info.Status.ZIndex
local edge=afk:FindFirstChildOfClass("UIStroke") or child(afk,"UIStroke","Outline")
edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
edge.Color=white
afk.TextColor3=ink
afk.Font=Enum.Font.GothamBlack
spectate.ZIndex=afk.ZIndex
spectate.LobbyCaption.ZIndex=spectate.ZIndex+2
spectate.LobbyIcon.ZIndex=spectate.ZIndex+2
session.Coins.Size=UDim2.fromOffset(126,44)
session.Coins.Outline.Color=white
local bounds=session.Coins:FindFirstChildOfClass("UISizeConstraint")
if bounds then bounds.MinSize=Vector2.new(0,bounds.MinSize.Y) end
comicIcon(session.Coins,"CoinIcon",5,-6,46)
session.Coins.Value.Position=UDim2.fromOffset(44,5)
session.Coins.Value.Size=UDim2.new(1,-50,1,-10)
session.Coins.Value.Font=Enum.Font.GothamBlack
local loc=game:GetService("LocalizationService")
local strings=child(loc,"LocalizationTable","LobbyArcadeStrings")
strings.SourceLocaleId="en"
translations["Away · On"]="Away · On"
translations["Away · Off"]="Away · Off"
translations["Next race"]="Next race"
for source,korean in translations do
 strings:SetEntryValue("",source,"","ko",korean)
end
return "Lobby arcade surfaces applied"
