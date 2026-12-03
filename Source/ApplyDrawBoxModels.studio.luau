-- Run once in Studio Edit mode to update only the three shop display models.
-- All detailing uses geometry so that it is visible inside a ViewportFrame.
local tiers={"BOX_NORMAL","BOX_PREMIUM","BOX_LEGENDARY"}
local metals={B5C9E1=true,E7F2FA=true,["7288A8"]=true,ECA335=true,FFD05F=true,FFF0A0=true}
local function sculpt(tier,add)
 local function block(name,color,x,y,z,w,h,d,rx,ry,rz)
  add("Part",name,color,x,y,z,w,h,d,rx or 0,ry or 0,rz or 0)
 end
 local function wedge(name,color,x,y,z,w,h,d,rx,ry,rz)
  add("WedgePart",name,color,x,y,z,w,h,d,rx or 0,ry or 0,rz or 0)
 end
 local function cylinder(name,color,x,y,z,length,diameter,axis)
  add("Cylinder",name,color,x,y,z,length,diameter,diameter,0,axis=="Z" and 90 or 0,axis=="Y" and 90 or 0)
 end
 local function frontDiamond(name,color,x,y,z,width,depth)
  local edge=width/math.sqrt(2)
  block(name,color,x,y,z,edge,edge,depth,0,0,45)
 end
 local function jewel(x,y,z,width,bezel,shadow,face,glint)
  frontDiamond("GemBezel",bezel,x,y,z,width,.20)
  frontDiamond("GemSeat",shadow,x,y,z-.105,width*.78,.15)
  frontDiamond("GemFace",face,x,y,z-.187,width*.63,.12)
  block("CrystalFacet",glint,x-.095*width,y+.10*width,z-.253,width*.20,.067*width,.018,0,0,-44)
 end
 local function bolt(name,color,x,y,z,r,axis)
  cylinder(name,color,x,y,z,.115,r*2,axis)
 end
 if tier=="BOX_NORMAL" then
  local deep,teal,mint,cream="166675","1AA9AC","70E9D6","FFFAE5"
  block("LowerBumper",deep,0,.30,0,4.62,.38,3.02)
  block("MoldedCase",teal,0,1.13,0,4.48,1.49,2.90)
  block("LidGasket","125967",0,1.86,0,4.59,.13,3.00)
  block("LidOverhang",mint,0,2.08,0,4.78,.33,3.16)
  block("RecessedLid","39C6BF",0,2.29,0,4.43,.19,2.84)
  for _,side in ipairs({-1,1}) do
   for _,front in ipairs({-1,1}) do
    block("CornerShoe",deep,side*2.16,.41,front*1.42,.43,.52,.34)
    block("LidPad",teal,side*1.76,2.41,front*.92,.55,.13,.44)
   end
   block("CarryGripMount",deep,side*.58,2.54,0,.24,.43,.34)
   block("SideGripSocket",deep,side*2.27,1.39,0,.13,.51,1.41)
   block("SideGripBar",mint,side*2.38,1.47,0,.18,.18,1.13)
   block("LidStrap",deep,side*1.57,1.85,-1.53,.35,.60,.17)
   block("SnapLatch","A9F7E2",side*1.57,1.87,-1.65,.27,.38,.13)
   for _,rib in ipairs({-.65,0,.65}) do
    block("ImpactRib","28BDB6",side*2.27,.84,rib,.13,.58,.23)
   end
  end
  block("TopCarryHandle",deep,0,2.79,0,1.42,.24,.38)
  block("HandleGrip","316574",0,2.82,0,.71,.27,.39)
  block("BadgeRecess","188D98",0,1.15,-1.47,1.52,1.35,.11)
  -- A broad, stepped white glyph remains legible at small card sizes.
  local rows={"01110","11011","00011","00110","00100","00000","00100"}
  local cell=.176
  for row,mask in ipairs(rows) do
   local i=1
   while i<=#mask do
    if mask:sub(i,i)=="1" then
     local j=i+1
     while j<=#mask and mask:sub(j,j)=="1" do j=j+1 end
     block("QuestionMark",cream,(3-(i+j-1)/2)*cell,1.72-(row-1)*cell,-1.56,(j-i)*cell+.007,cell+.007,.10)
     i=j
    else i=i+1 end
   end
  end
 elseif tier=="BOX_PREMIUM" then
  local ink,violet,plum,silver,pearl="392961","7752B6","996DE1","B5C9E1","E7F2FA"
  block("FootRail",ink,0,.29,0,4.52,.40,2.94)
  block("Vault",violet,0,1.22,0,4.38,1.59,2.86)
  block("LidSeal",ink,0,2.03,0,4.52,.17,2.97)
  block("ArmoredCollar",silver,0,2.19,0,4.75,.20,3.16)
  block("Lid",plum,0,2.42,0,4.55,.33,2.99)
  block("SlopedLidCenter","A477E6",0,2.76,0,4.22,.34,1.65)
  for _,endSign in ipairs({-1,1}) do
   wedge("SlopedLidFace",plum,0,2.73,endSign*1.13,4.22,.32,.64,0,endSign==1 and 180 or 0,0)
   for _,side in ipairs({-1,1}) do
    block("SilverCornerFoot",silver,side*2.13,.49,endSign*1.38,.47,.43,.43)
    block("CornerUpright","7288A8",side*2.15,1.20,endSign*1.40,.27,1.33,.26)
    block("SilverCornerCap",pearl,side*2.17,2.33,endSign*1.40,.50,.47,.45)
    bolt("CapStud",ink,side*2.15,2.35,endSign*1.65,.063,"Z")
   end
  end
  for _,side in ipairs({-1,1}) do
   local x=side*1.58
   block("SilverShoulder",silver,x,2.95,0,.26,.13,1.70)
   for _,z in ipairs({-1,1}) do
    block("ShoulderSlope",silver,x,2.80,z*1.11,.26,.135,.74,z*26,0,0)
    block("ShoulderEnd",silver,x,2.51,z*1.50,.26,.35,.10)
   end
   block("FrontRim",silver,side*1.22,.55,-1.48,1.48,.14,.12)
   block("Brace",ink,side*1.31,1.30,-1.49,1.35,.27,.10,0,0,side*31)
   block("BraceInlay","AA8BE6",side*1.31,1.32,-1.55,1.04,.095,.04,0,0,side*31)
   block("SidePanel",ink,side*2.21,1.30,0,.12,.94,1.73)
   for _,z in ipairs({-.60,-.20,.20,.60}) do
    block("SideVent","A894CF",side*2.30,1.31,z,.075,.53,.13,-22,0,0)
   end
  end
  block("GemClaspSpine",ink,0,1.82,-1.54,.47,1.05,.15)
  jewel(0,1.66,-1.67,1.52,pearl,"473566","8F53DC","EEC3FF")
  frontDiamond("LidInsignia",pearl,0,2.50,-1.52,.33,.08)
 else
  local shade,bronze,gold,honey,light="75442C","AE672B","ECA335","FFD05F","FFF0A0"
  block("Plinth",shade,0,.27,0,4.67,.32,2.99)
  block("GiltBase",gold,0,.46,0,4.88,.19,3.18)
  block("Treasury",bronze,0,1.21,0,4.59,1.38,2.97)
  block("EmbossedFront",gold,0,1.20,-1.50,4.27,1.10,.12)
  block("LidReveal",shade,0,1.97,0,4.75,.18,3.10)
  block("GiltCollar",light,0,2.10,0,4.99,.17,3.26)
  block("VaultedLid",honey,0,2.32,0,4.78,.32,3.06)
  block("VaultedLidPeak",honey,0,2.65,0,4.64,.48,1.69)
  for _,endSign in ipairs({-1,1}) do
   wedge("LidFacet",gold,0,2.65,endSign*1.18,4.64,.48,.68,0,endSign==1 and 180 or 0,0)
   for _,side in ipairs({-1,1}) do
    block("GiltCorner",gold,side*2.26,.61,endSign*1.42,.43,.45,.43)
    block("CornerPillar",honey,side*2.24,1.27,endSign*1.43,.33,1.18,.31)
    block("PillarCapital",light,side*2.25,1.80,endSign*1.43,.46,.24,.42)
   end
  end
  for _,s in ipairs({-1,1}) do
   block("GoldBinding",light,s*1.60,2.94,0,.23,.15,1.74)
   for _,z in ipairs({-1,1}) do
    block("BindingSlope",light,s*1.60,2.69,z*1.18,.23,.14,.87,z*35,0,0)
    block("BindingEnd",light,s*1.60,2.38,z*1.53,.23,.34,.13)
   end
   block("RoyalPanel",shade,s*2.31,1.28,0,.15,.85,1.81)
   block("RoyalPanelInset",bronze,s*2.41,1.29,0,.08,.66,1.60)
   for _,k in ipairs({-1,1}) do
    block("SideChevron",honey,s*2.47,1.27,k*.53,.09,.09,.79,k*30,0,0)
   end
   bolt("SideMedallion",light,s*2.48,1.31,0,.25,"X")
   bolt("SideTurquoise","26C5BE",s*2.55,1.31,0,.16,"X")
   block("InlaidRail",light,s*1.32,.78,-1.57,1.36,.11,.11)
   block("FrontScroll",honey,s*1.29,1.21,-1.58,1.14,.16,.12,0,0,s*27)
   frontDiamond("FiligreeStar",light,s*1.80,1.51,-1.57,.34,.095)
  end
  jewel(0,1.65,-1.65,1.58,light,"117C85","32DFCC","C6FFF1")
  -- A three-point, free-standing gold crown with thick beveled tips.
  block("CrownSeat",shade,0,3.00,-.11,2.38,.20,.72)
  block("CrownBand",gold,0,3.18,-.11,2.28,.26,.58)
  for _,x in ipairs({-.78,0,.78}) do
   local h=(x==0) and .81 or .61
   local w=(x==0) and .74 or .69
   for _,s in ipairs({-1,1}) do
    wedge("CrownPoint",s==-1 and light or honey,x+s*w*.25,3.30+h*.5,-.11,.52,h,w*.50,0,-s*90,0)
   end
   frontDiamond("CrownTipJewel",x==0 and "44D9C1" or gold,x,3.30+h*.51,-.392,.145,.06)
  end
  frontDiamond("CrownGemSeat",light,0,3.20,-.42,.40,.11)
  frontDiamond("CrownTurquoise","2CC9BA",0,3.20,-.493,.24,.075)
 end
end

-- Apply only the named models. Preserve their roots, other folder entries and config references.
assert(not game:GetService("RunService"):IsRunning(),"Edit mode required")
local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic",5)
assert(shared,"PaddlePanic is missing")
local folder=shared:FindFirstChild("DrawBoxModels")
assert(not folder or folder:IsA("Folder"),"DrawBoxModels must be a Folder")
if not folder then
 folder=Instance.new("Folder")
 folder.Name="DrawBoxModels"
 folder.Parent=shared
end
for _,id in ipairs(tiers) do
 local existing=folder:FindFirstChild(id)
 assert(not existing or existing:IsA("Model"),id.." must be a Model")
end
for _,id in ipairs(tiers) do
 local parts={}
 sculpt(id,function(kind,name,color,x,y,z,w,h,d,rx,ry,rz)
  local part=Instance.new(kind=="WedgePart" and "WedgePart" or "Part")
  if kind=="Cylinder" then part.Shape=Enum.PartType.Cylinder end
  part.Name=name
  part.Size=Vector3.new(w,h,d)
  part.CFrame=CFrame.new(x,y,z)*CFrame.fromOrientation(math.rad(rx),math.rad(ry),math.rad(rz))
  part.Color=Color3.fromHex(color)
  part.Material=metals[color] and Enum.Material.Metal or Enum.Material.SmoothPlastic
  part.Anchored=true
  part.CanCollide=false
  part.CanTouch=false
  part.CanQuery=false
  part.TopSurface=Enum.SurfaceType.Smooth
  part.BottomSurface=Enum.SurfaceType.Smooth
  table.insert(parts,part)
 end)
 local model=folder:FindFirstChild(id) or Instance.new("Model")
 model.Name=id
 local old=model:GetChildren()
 for _,part in ipairs(parts) do part.Parent=model end
 for _,part in ipairs(old) do if part:IsA("BasePart") then part:Destroy() end end
 model.Parent=folder
end
return #tiers
