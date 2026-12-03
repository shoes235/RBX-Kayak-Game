assert(not game:GetService("RunService"):IsRunning(),"Edit mode only")
local shop=game.StarterGui.SessionHUD.ShopPopup
local function rect(o,x,y,w,h) o.Position=UDim2.fromOffset(x,y);o.Size=UDim2.fromOffset(w,h) end
local bar=shop:FindFirstChild("InventoryTools") or Instance.new("Frame")
bar.Name="InventoryTools";bar.BackgroundTransparency=1;bar.Size=UDim2.fromOffset(724,36);bar.Position=UDim2.fromOffset(88,140);bar.Visible=false;bar.Parent=shop
local search=bar:FindFirstChild("Search") or Instance.new("TextBox")
search.Name="Search";search.Text="";search.PlaceholderText="검색";search.ClearTextOnFocus=false
search.TextSize=23;search.Font=Enum.Font.Gotham;search.TextColor3=Color3.new(0,0,0);search.PlaceholderColor3=Color3.fromRGB(25,30,40)
search.BackgroundColor3=Color3.fromRGB(47,85,151);search.BorderSizePixel=0;rect(search,0,0,550,36);search.Parent=bar
if not search:FindFirstChildOfClass("UICorner") then local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,6);c.Parent=search end
if not search:FindFirstChildOfClass("UIStroke") then local s=Instance.new("UIStroke");s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;s.Color=Color3.fromRGB(25,45,75);s.Parent=search end
local filter=bar:FindFirstChild("Filter") or shop.Categories.Inventory:Clone()
filter.Name="Filter";filter.Text="필터: 전체";filter.TextSize=18;filter.BackgroundColor3=search.BackgroundColor3;rect(filter,586,0,138,36);filter.Parent=bar
rect(shop.Products,88,210,760,354)
shop.Products.ScrollingEnabled=true;shop.Products.CardGrid.FillDirectionMaxCells=4
shop.Products.CardGrid.CellSize=UDim2.fromOffset(150,155);shop.Products.CardGrid.CellPadding=UDim2.fromOffset(40,32)
local card=shop.Products.Template;card.Size=UDim2.fromOffset(150,155);card.Visible=false
for _,name in {"Preview","Thumbnail","PreviewText"} do rect(card[name],10,8,130,81) end
rect(card.NameLabel,6,92,138,20);card.NameLabel.TextSize=14;card.NameLabel.TextTruncate=Enum.TextTruncate.AtEnd
rect(card.Rarity,6,115,138,15);card.Rarity.TextSize=11
rect(card.State,6,134,138,16);card.State.TextSize=11;card.Price.Visible=false
for _,button in shop.Categories:GetChildren() do if button:IsA("TextButton") then button:SetAttribute("IdleColor",shop.BackgroundColor3);button:SetAttribute("SelectedColor",Color3.fromRGB(232,232,232)) end end
return "Inventory search/filter and four-column template authored; no empty slots"
