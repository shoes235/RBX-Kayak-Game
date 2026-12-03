-- Run in Studio Edit mode. The existing controllers own visibility and wallet values.
local session = game.StarterGui.SessionHUD
local hud = game.StarterGui.PaddleHUD
for _, gui in {session, hud} do
 gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
 gui.ClipToDeviceSafeArea = true
end
local menu = session.Lobby
menu.Size = UDim2.fromOffset(138, 208)
menu.Position = UDim2.new(0, 16, .5, 20)
for i, name in {"ShopButton", "ServerButton", "PartyButton", "SettingsButton"} do
 local button = menu[name]
 button.Size = UDim2.fromOffset(138, 44)
 button.Position = UDim2.fromOffset(0, (i-1)*54)
 local icon = button.LobbyIcon
 icon.AnchorPoint = Vector2.new(0,.5)
 icon.Position = UDim2.new(0,5,.5,0)
 icon.Size = UDim2.fromOffset(38,38)
 local caption = button:FindFirstChild("LobbyCaption")
 if not caption then
  caption = menu.ShopButton.LobbyCaption:Clone()
  caption.Text = "Settings"
  caption.Parent = button
 end
 caption.Position = UDim2.fromOffset(47,3)
 caption.Size = UDim2.new(1,-53,1,-6)
 caption.ZIndex = button.ZIndex+2
end
local coins = session.Coins
coins.Position = UDim2.fromOffset(16,8)
coins.Size = UDim2.fromOffset(138,44)
coins.CoinIcon.Position = UDim2.new(0,6,.5,0)
coins.CoinIcon.Size = UDim2.fromOffset(34,34)
coins.Value.Position = UDim2.fromOffset(48,3)
coins.Value.Size = UDim2.new(1,-56,1,-6)
coins.Value.TextXAlignment = Enum.TextXAlignment.Left
coins.Value.TextScaled = true
local walletType = coins.Value:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
walletType.MinTextSize = 10
walletType.MaxTextSize = 24
walletType.Parent = coins.Value
local info = hud.RoundInfo
info:SetAttribute("LandscapePosition",UDim2.new(.5,0,0,8))
info:SetAttribute("PortraitPosition",UDim2.new(.5,0,0,62))
info.Status.Position = UDim2.new(.025,0,0,3)
info.Status.Size = UDim2.new(.41,0,0,34)
info.LobbyTimer.Position = UDim2.new(.44,0,0,3)
info.LobbyTimer.Size = UDim2.new(.23,0,0,34)
info.AFK.Position = UDim2.new(.69,0,0,3)
info.AFK.Size = UDim2.new(.295,0,0,34)
local strings = game:GetService("LocalizationService"):FindFirstChild("LobbyArcadeStrings")
if strings then strings:SetEntryValue("", "Settings", "", "ko", "설정") end
return "Marina HUD installed"
