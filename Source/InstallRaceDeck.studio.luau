-- Invoke in Studio Edit mode with RaceDeck.luau and RaceDeckUI.client.luau as strings.
return function(deckSource, controllerSource)
 assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
 local server=game.ServerScriptService
 local shared=game.ReplicatedStorage.PaddlePanic
 local config=require(shared.ItemConfig)
 if config.Draw and config.Draw.Boxes then return 0 end
 assert(typeof(deckSource)=="string" and typeof(controllerSource)=="string")
 local pending={}
 local function patch(scriptObject, before, after)
  local source=pending[scriptObject] or scriptObject.Source
  if source:find(after,1,true) then return end
  local a,b=source:find(before,1,true)
  assert(a and not source:find(before,b+1,true),"Expected unique anchor in "..scriptObject.Name)
  pending[scriptObject]=source:sub(1,a-1)..after..source:sub(b+1)
 end
 patch(shared.ItemConfig,[==[Weights={1,4,3},Radius=30,Duration=5,Strength=15]==],[==[Weights={1,4,3},Radius=24,Duration=4,Strength=12]==])
 patch(shared.ItemConfig,[==[Weights={2,3,4},Duration=4,ThrustMultiplier=1.5]==],[==[Weights={2,3,5},Duration=4,ThrustMultiplier=1.4]==])
 patch(shared.ItemConfig,[==[Speed=23, Duration=3]==],[==[Speed=18, Duration=3]==])
 patch(shared.ItemConfig,[==[Weights={7,3,2}, Duration=12]==],[==[Weights={6,3,2}, Duration=8]==])
 patch(shared.ItemConfig,[==[Radius=40, SpeedMultiplier=.7, Lift=0, Duration=3]==],[==[Radius=32, SpeedMultiplier=.75, Lift=0, Duration=2.5]==])
 patch(shared.ItemConfig,[==[DropDistance=9, Spin=7, Duration=14]==],[==[DropDistance=9, Spin=3.5, Duration=10]==])
 patch(shared.ItemConfig,[==[Weights={6,2,2}, Duration=3]==],[==[Weights={2,3,4}, Duration=2.5]==])
 patch(server.PaddleGear,[==[function Gear.pick(rank,count)
 local band=count<3 and 2 or math.clamp(math.ceil(rank/count*3),1,3)
 local total=0
 for _,item in config.Items do total+=item.Weights[band] end
 local target=random:NextInteger(1,total)
 for _,item in config.Items do
  target-=item.Weights[band]
  if target<=0 then return item.Id end
 end
end]==],[==[function Gear.pick(rank,count,equipped)
 local band=count==1 and 2 or math.clamp(math.ceil(rank/count*3),1,3)
 if count==2 and rank==1 then band=1 end
 local total=0
 for _,item in config.Items do
  if not equipped or equipped[item.Id] then total+=item.Weights[band] end
 end
 if total==0 then return nil end
 local target=random:NextInteger(1,total)
 for _,item in config.Items do
  if equipped and not equipped[item.Id] then continue end
  target-=item.Weights[band]
  if target<=0 then return item.Id end
 end
end]==])
 patch(server.PaddleData,[==[local Data={}]==],[==[local RaceDeck=require(game.ReplicatedStorage.PaddlePanic.RaceDeck)
local Data={}]==])
 patch(server.PaddleData,[==[function Data:publish(player,p)]==],[==[function Data:publish(player,p)
 local equipped,owned=RaceDeck.read(p)
 player:SetAttribute("LegacyRaceDeck",HttpService:JSONEncode({Equipped=equipped,Owned=owned}))]==])
 patch(server.PaddleData,[==[function Data:shop(player,action,id,equipAfter)]==],[==[function Data:getRaceDeck(player)
 if not self:ready(player) then return {} end
 local equipped=RaceDeck.read(self.profiles[player].data)
 return equipped
end

function Data:setRaceItem(player,id,equip)
 if not self:ready(player) then return false,"NotReady" end
 if player:GetAttribute("Boat") then return false,"InRace" end
 local e=self.profiles[player]
 if e.saving or e.shopPending then return false,"Busy" end
 local ok,code=RaceDeck.set(e.data,id,equip)
 if not ok or code=="Unchanged" then return ok,code end
 e.shopPending=true
 player:SetAttribute("ShopSavePending",true)
 self:publish(player,e.data)
 local saved=self:flush(player)
 return saved,saved and "Saved" or "SavePending"
end

function Data:shop(player,action,id,equipAfter)]==])
 patch(server.PaddleShop,[==[ local item=Catalog.ById[id]]==],[==[ if action=="RaceEquip" or action=="RaceUnequip" then
  local ok,code=Data:setRaceItem(player,id,action=="RaceEquip")
  return {Ok=ok,Code=code}
 end
 local item=Catalog.ById[id]]==])
 patch(server.PaddleServer,[==[   boxReady[box]=os.clock()+itemConfig.BoxRespawnTime]==],[==[   local equipped={}
   for slot,member in boat.members do
    local occupant=boat.model["Seat"..slot].Occupant
    if occupant and occupant.Parent==member.Character and occupant.Health>0 then
     for id in Data:getRaceDeck(member) do equipped[id]=true end
    end
   end
   local draw=Gear.pick(boat.model:GetAttribute("Rank") or 1,boat.model:GetAttribute("FieldSize") or 1,equipped)
   if not draw then continue end
   boxReady[box]=os.clock()+itemConfig.BoxRespawnTime]==])
 patch(server.PaddleServer,[==[boat.model:SetAttribute("Item",Gear.pick(boat.model:GetAttribute("Rank") or 1,boat.model:GetAttribute("FieldSize") or 1))]==],[==[boat.model:SetAttribute("Item",draw)]==])

 local function node(parent,class,name)
  local object=parent:FindFirstChild(name)
  if object then assert(object:IsA(class),object:GetFullName()); return object end
  object=Instance.new(class);object.Name=name;object.Parent=parent
  return object
 end
 node(shared,"ModuleScript","RaceDeck").Source=deckSource
 for scriptObject,source in pending do scriptObject.Source=source end
 local header=game.StarterGui.SessionHUD.ShopPopup.InventoryTools
 header.ZIndex=math.max(header.ZIndex,7)
 header.Search.Size=UDim2.new(1,-310,0,36)
 local function button(parent,name,caption,position,size)
  local b=node(parent,"TextButton",name)
  b.Text=caption;b.Font=Enum.Font.GothamBold;b.TextSize=18;b.TextColor3=Color3.fromHex("243047")
  b.BackgroundColor3=Color3.fromHex("FFD447");b.BorderSizePixel=0
  b.Position=position;b.Size=size;b.ZIndex=parent.ZIndex+1
  node(b,"UICorner","Corner").CornerRadius=UDim.new(0,8)
  return b
 end
 button(header,"RaceDeckButton","레이스 장비",UDim2.new(1,-295,0,0),UDim2.fromOffset(142,36))
 local panel=node(header,"Frame","RaceDeckPanel")
 panel.Size=UDim2.new(1,0,0,300);panel.Position=UDim2.fromOffset(0,42)
 panel.BackgroundColor3=Color3.fromHex("D6F1FC");panel.BorderSizePixel=0
 panel.ZIndex=header.ZIndex+3;panel.Active=true;panel.Visible=false
 node(panel,"UICorner","Corner").CornerRadius=UDim.new(0,12)
 local close=button(panel,"Close","닫기",UDim2.new(1,-80,0,8),UDim2.fromOffset(70,36))
 local status=node(panel,"TextLabel","Status")
 status.BackgroundTransparency=1;status.TextXAlignment=Enum.TextXAlignment.Left
 status.Position=UDim2.fromOffset(16,8);status.Size=UDim2.new(1,-105,0,36)
 status.Font=Enum.Font.GothamBold;status.TextSize=18;status.TextColor3=Color3.fromHex("243047")
 status.ZIndex=close.ZIndex;status.Text="랜덤 박스에서는 장착한 아이템만 나와요."
 local captions={Whirlpool="소용돌이",SuperPaddle="슈퍼 패들",Rocket="로켓 부스터",WaterShield="물 보호막",WaterBomb="물폭탄",Banana="바나나",RepairKit="수리 키트"}
 for index,item in require(shared.ItemConfig).Items do
  local column=(index-1)%2
  local pos=UDim2.new(column*.5,10,0,52+math.floor((index-1)/2)*59)
  local b=button(panel,item.Id,captions[item.Id] or item.Name,pos,UDim2.new(.5,-20,0,50))
  b:SetAttribute("RaceItem",item.Id);b:SetAttribute("Caption",b.Text)
 end
 node(header,"LocalScript","RaceDeckController").Source=controllerSource
 return #require(shared.ItemConfig).Items
end
