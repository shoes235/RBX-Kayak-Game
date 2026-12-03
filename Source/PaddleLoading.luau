local Http=game:GetService("HttpService")
local Players=game:GetService("Players")
local Introduction=require(game.ReplicatedStorage.PaddlePanic.MapIntroduction)
local TrackPreview=require(script.Parent.PaddleTrackPreview)
local Loading={}
Loading.__index=Loading

function Loading.new(shared)
 local self=setmetatable({shared=shared,participants={},ready={}},Loading)
 shared.LoadingReady.OnServerEvent:Connect(function(player,token,status)
  if token~=self.token or not self.mapReady or not self.participants[player] or self.ready[player] then return end
  if status~="Ready" and status~="Degraded" then return end
  self.ready[player]=status
  self:counts()
 end)
 Players.PlayerRemoving:Connect(function(player)
  self.participants[player]=nil;self.ready[player]=nil;self:counts()
 end)
 return self
end
function Loading:counts()
 local total,ready=0,0
 for p in self.participants do
  if p.Parent==Players then total+=1;if self.ready[p] then ready+=1 end end
 end
 self.shared:SetAttribute("LoadingPlayers",total)
 self.shared:SetAttribute("LoadingReadyPlayers",ready)
 return ready,total
end
function Loading:begin(template)
 self.token=Http:GenerateGUID(false);self.mapReady=false
 self.participants={};self.ready={}
 self.shared:SetAttribute("LoadingMapReady",false)
 self.shared:SetAttribute("LoadingError",nil)
 self.shared:SetAttribute("LoadingTimedOut",false)
 self.shared:SetAttribute("LoadingManifest",nil)
 self.shared:SetAttribute("LoadingIntroduction",Http:JSONEncode(Introduction.fromMap(template)))
 self.shared:SetAttribute("LoadingToken",self.token)
 if self.previewModel then self.previewModel:Destroy() end
 self.previewModel=TrackPreview.build(template,self.token)
 self.previewModel.Parent=self.shared
 self:counts()
end
function Loading:prepared(map,boats)
 local assets,seen={},{}
 local function add(id)
  if type(id)=="string" and id~="" and not seen[id] then seen[id]=true;table.insert(assets,id) end
 end
 local function scan(root)
  for _,v in root:GetDescendants() do
   if v:IsA("MeshPart") then add(v.MeshId);add(v.TextureID)
   elseif v:IsA("SpecialMesh") then add(v.MeshId);add(v.TextureId)
   elseif v:IsA("Decal") or v:IsA("Texture") then add(v.Texture)
   elseif v:IsA("Sound") then add(v.SoundId)
   elseif v:IsA("Animation") then add(v.AnimationId)
   elseif v:IsA("ParticleEmitter") then add(v.Texture) end
  end
 end
 scan(map)
 local intro=Introduction.fromMap(map)
 add(intro.ThumbnailImageId)
 for boat in boats do
  scan(boat.model)
  for _,p in boat.members do if p.Parent==Players then self.participants[p]=true end end
 end
 local points={}
 local folder=map:FindFirstChild("IntroCameraPoints")
 if folder then
  local sorted=folder:GetChildren()
  table.sort(sorted,function(a,b)return (a:GetAttribute("Order") or 0)<(b:GetAttribute("Order") or 0) end)
  for _,p in sorted do if p:IsA("BasePart") then table.insert(points,{p.CFrame:GetComponents()}) end end
 end
 local start=map.Start.CFrame
 if #points<2 then
  points={{CFrame.lookAt((start*CFrame.new(95,75,85)).Position,start.Position+start.LookVector*85):GetComponents()},
   {CFrame.lookAt((start*CFrame.new(-65,50,35)).Position,start.Position+start.LookVector*100):GetComponents()}}
 end
 self.shared:SetAttribute("LoadingCameraPoints",Http:JSONEncode(points))
 self.shared:SetAttribute("LoadingStart",start.Position)
 self.shared:SetAttribute("LoadingManifest",Http:JSONEncode(assets))
 map:SetAttribute("LoadingToken",self.token)
 self.mapReady=true
 self:counts()
 self.shared:SetAttribute("LoadingMapReady",true)
end
function Loading:complete()
 local ready,total=self:counts()
 return ready==total
end
function Loading:clear()
 if self.previewModel then self.previewModel:Destroy();self.previewModel=nil end
 self.token=nil;self.mapReady=false;self.participants={};self.ready={}
 self.shared:SetAttribute("LoadingToken",nil)
 self.shared:SetAttribute("LoadingMapReady",false)
 self:counts()
end
return Loading
