-- ModuleScript for Studio Edit: require(module)(mapTemplate).
local themes = {
 -- Terrain water, foam, outdoor fill, hazard warning, wave size, wave speed
 WildRiver={"267D92","D1F8EB","9FB9B0","FFB635",.32,15},
 RapidCanyon={"237F92","C0F2DF","C5A78C","FFD65B",.28,15},
 TropicalIsland={"16A8AF","CDFCF0","A4C8C6","FF8252",.20,11},
 PirateBay={"227B94","B7ECE4","C5ABA1","FFD166",.24,11},
 StormySea={"265374","B4DAE8","919EB7","FFCB55",.44,17},
 FloodedCity={"427D91","C7E8EE","ACB3C4","FFC345",.14,9},
 FrozenOcean={"589BB5","E8FAFF","AABFD6","FCA95C",.12,8},
 VolcanicIsland={"34596E","C7DAD4","CAA198","FFCF60",.20,12},
 Sewer={"42796F","BFE0AE","879F94","FFD851",.11,8},
 LostOcean={"245D8B","A6E2F0","A2AEC9","FFAC61",.37,13},
 HauntedMansion={"484C70","CDCFEE","9792AF","FFCA70",.09,7},
 EgyptianOasis={"288C94","DAEFCA","D4B697","F09A48",.13,9},
}

-- Fog start/end in studs, Terrain reflectance and transparency.
local visibility={
 WildRiver={230,1500,.17,.32}, RapidCanyon={270,1750,.15,.30},
 TropicalIsland={300,1900,.22,.45}, PirateBay={230,1480,.20,.35},
 StormySea={125,890,.25,.22}, FloodedCity={200,1320,.26,.28},
 FrozenOcean={230,1580,.30,.38}, VolcanicIsland={155,1090,.15,.23},
 Sewer={85,620,.13,.22}, LostOcean={300,2050,.25,.39},
 HauntedMansion={90,700,.20,.24}, EgyptianOasis={280,1830,.19,.41},
}

local function stripe(folder,name,size,cf,color,alpha,shape)
 local p=Instance.new("Part")
 p.Name=name
 p.Size=size
 p.Shape=shape
 p.CFrame=cf
 p.Color=color
 p.Transparency=alpha
 p.Anchored=true
 p.CanCollide=false
 p.CanTouch=false
 p.CanQuery=false
 p.CastShadow=false
 p.Material=Enum.Material.SmoothPlastic
 p:SetAttribute("KeepRaceBackdrop",true)
 p.Parent=folder
end

return function(map)
 local t=assert(themes[map.Name],map.Name)
 local foam,warning=Color3.fromHex(t[2]),Color3.fromHex(t[4])
 local nodes=map.RouteNodes:GetChildren()
 table.sort(nodes,function(a,b) return a.Name<b.Name end)
 local profile=visibility[map.Name]
 map.LightingSettings:SetAttribute("FogStart",profile[1])
 map.LightingSettings:SetAttribute("FogEnd",profile[2])
 local water=map.WaterSettings
 water:SetAttribute("WaterReflectance",profile[3])
 water:SetAttribute("WaterTransparency",profile[4])
 water:SetAttribute("WaterColor",Color3.fromHex(t[1]))
 water:SetAttribute("WaterWaveSize",t[5])
 water:SetAttribute("WaterWaveSpeed",t[6])
 map.LightingSettings:SetAttribute("OutdoorAmbient",Color3.fromHex(t[3]))
 local folder=map:FindFirstChild("CourseWaterArt")
 if folder then folder:ClearAllChildren() else folder=Instance.new("Folder");folder.Name="CourseWaterArt";folder.Parent=map end
 local surfaces={}
 for _,p in map:GetChildren() do
  if p:IsA("BasePart") and (p.Name=="River" or p.Name=="WaterSegment") then table.insert(surfaces,p) end
 end
 local width=assert(map:GetAttribute("ChannelWidth"))
 for sample=-3,9 do
  local opening=sample<=0
  local i=if opening then 1 else math.floor(#nodes*sample/10)
  local center=nodes[i].Position
  local outgoing=(nodes[i+1].Position-center)*Vector3.new(1,0,1)
  local incoming=if opening then outgoing else (center-nodes[i-2].Position)*Vector3.new(1,0,1)
  if opening then
   local distance=({18,46,82,128})[sample+4]
   local firstLength=outgoing.Magnitude
   if distance>firstLength then
    center=nodes[2].Position
    outgoing=(nodes[3].Position-center)*Vector3.new(1,0,1)
    distance-=firstLength
   end
   if outgoing.Magnitude>0 then center+=outgoing.Unit*distance end
  else
   outgoing=(nodes[i+2].Position-center)*Vector3.new(1,0,1)
  end
  if incoming.Magnitude<.1 or outgoing.Magnitude<.1 then continue end
  local bend=incoming.Unit:Cross(outgoing.Unit).Y
  local side=if math.abs(bend)>.08 then math.sign(bend) else (sample%2)*2-1
  local along=CFrame.lookAt(center,center+outgoing)
  local pos=along:PointToWorldSpace(Vector3.new(side*(if opening then math.min(width*.29,28) else width*.37),0,0))
  local surfaceY
  for _,p in surfaces do
   local q=p.CFrame:PointToObjectSpace(pos)
   if math.abs(q.X)<p.Size.X/2 and math.abs(q.Z)<p.Size.Z/2 then
    surfaceY=math.max(surfaceY or -math.huge,math.round((p:GetAttribute("WaterTop") or 8)/4)*4)
   end
  end
  if not surfaceY then continue end
  local base=CFrame.new(pos.X,surfaceY+.23,pos.Z)*along.Rotation
  for k=1,3 do
   local cf=base*CFrame.new(side*(k-1)*1.45,0,(k%2)*3.3)*CFrame.Angles(0,side*.10*k,0)
   stripe(folder,"Foam",Vector3.new(.85,.12,9-k*1.3),cf,foam,.28+k*.08,Enum.PartType.Ball)
  end
  if opening or math.abs(bend)>.08 then
   -- Open chevron on the outer edge points along the outgoing channel.
   local guide=base*CFrame.new(side*width*.06,.28,0)
   for _,arm in {-1,1} do
    stripe(folder,"TurnChevron",Vector3.new(1.2,.22,5.5),
     guide*CFrame.new(arm*1.45,0,0)*CFrame.Angles(0,arm*.55,0),foam,.10,Enum.PartType.Block)
   end
  end
 end
 for _,name in {"MovingObstacles","Gimmicks"} do
  local group=map:FindFirstChild(name)
  if not group then continue end
  for _,object in group:GetChildren() do
   local cue=object:FindFirstChild("CourseWarning")
   if not cue then cue=Instance.new("Highlight");cue.Name="CourseWarning";cue.Parent=object end
   cue.Adornee=object
   cue.DepthMode=Enum.HighlightDepthMode.Occluded
   cue.FillColor=warning
   cue.OutlineColor=Color3.fromRGB(255,247,208)
   cue.FillTransparency=.60
   cue.OutlineTransparency=.08
   cue.Enabled=false
  end
 end
 return #folder:GetChildren()
end
