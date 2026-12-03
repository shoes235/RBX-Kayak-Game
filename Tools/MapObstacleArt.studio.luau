-- Decorative pieces are welded to the existing animated collision body. Units below are
-- fractions of that body's dimensions, so the same carvings fit differently sized variants.
-- shape, material, color, size xyz, offset xyz, optional rotation xyz (degrees).
local specs={
 RapidCanyon={"FallingShale","Slate",{
  {"Wedge","Slate","D09A73",.69,.42,.68,-.13,.28,-.03,0,15,-8},
  {"Block","Sandstone","E4B48A",.78,.075,.61,.02,.14,.18,0,-12,-12}}},
 TropicalIsland={"DriftingLog","Wood",{
  {"Ball","Wood","AD8352",.16,1.15,.85,-.46,0,0},
  {"Block","Wood","8D633B",.24,.54,.41,.18,.56,0,0,12,24},
  {"Ball","Grass","72AC4E",.31,.33,.52,.24,.80,0,0,-25,12}}},
 PirateBay={"DriftingBarrel","WoodPlanks",{
  {"Block","Metal","C59A52",.14,.31,.66,.02,.43,0},
  {"Ball","Wood","68472F",.19,.16,.26,.23,.49,.06}}},
 StormySea={"CrossSwell","Glass",{
  {"Ball","SmoothPlastic","DEFAF7",.65,.48,.44,-.17,.40,-.22,0,-8,2},
  {"Ball","SmoothPlastic","9FE4E7",.44,.55,.38,.24,.29,-.13,0,15,-4}}},
 FloodedCity={"CollapsingBridge","Concrete",{
  {"Block","Metal","687A80",1.0,.46,.09,0,.32,.42},
  {"Block","Metal","687A80",1.0,.46,.09,0,.32,-.42},
  {"Block","DiamondPlate","D5AC50",.12,.09,.79,-.25,.48,0,0,11,0}}},
 FrozenOcean={"MovingIceberg","Glacier",{
  {"Wedge","Ice","AEEDFA",.47,.58,.58,-.12,.32,-.13,0,22,0},
  {"Wedge","Glacier","82BEDC",.28,.44,.47,.20,.27,.16,0,-27,8}}},
 VolcanicIsland={"SteamVent","Basalt",{
  {"Ball","Basalt","655459",1.25,.26,1.25,0,-.40,0},
  {"Ball","Neon","E78740",.65,.15,.64,0,-.24,0},
  {"Ball","SmoothPlastic","F5DCC1",.55,.42,.6,-.19,.25,0}}},
 Sewer={"WasteDrum","CorrodedMetal",{
  {"Block","Metal","384C4E",1.02,.095,1.02,0,.33,0},
  {"Block","Metal","384C4E",1.02,.095,1.02,0,-.33,0},
  {"Block","DiamondPlate","DBB25B",.72,.21,.07,0,.02,-.51,0,0,17}}},
 WildRiver={"FloatingLog","Wood",{
  {"Ball","Wood","AD8352",.84,.83,.065,0,0,-.48},
  {"Block","Wood","705139",.5,.72,.17,.26,.32,.19,6,0,-28},
  {"Ball","Grass","71865C",.57,.23,.36,-.08,.44,-.16}}},
 LostOcean={"Wreckage","WoodPlanks",{
  {"Block","Wood","B79A72",.85,.27,.60,-.03,.56,.03,0,11,0},
  {"Block","Metal","416967",.90,.15,.095,0,.67,-.17},
  {"Block","Metal","416967",.90,.15,.095,0,.67,.17}}},
 HauntedMansion={"SlammingDoor","WoodPlanks",{
  {"Block","Wood","675368",.13,.85,.10,-.36,0,-.50},
  {"Block","Wood","675368",.13,.85,.10,.36,0,-.50},
  {"Ball","Metal","C99262",.075,.10,.36,-.20,-.05,-.54}}},
 EgyptianOasis={"StoneGate","Sandstone",{
  {"Block","Sandstone","D7A965",.76,.085,.12,0,.32,-.50},
  {"Block","Rock","497D80",.65,.047,.13,0,.24,-.50},
  {"Ball","Metal","D7AB58",.13,.23,.25,0,.02,-.53}}},
}

return function(map)
 local spec=assert(specs[map.Name],map.Name)
 local targets={}
 for _,groupName in {"Gimmicks","MovingObstacles"} do
  local group=map:FindFirstChild(groupName)
  if group then
   for _,o in group:GetChildren() do
    if o.Name==spec[1] then table.insert(targets,o:IsA("Model") and o.PrimaryPart or o) end
   end
  end
 end
 assert(#targets>0,map.Name.." missing "..spec[1])
 table.sort(targets,function(a,b)
  if a.Position.Z==b.Position.Z then return a.Position.X<b.Position.X end
  return a.Position.Z>b.Position.Z
 end)
 local count=0
 for i=1,math.min(3,#targets) do
  local index=if #targets<=3 then i else math.round(1+(i-1)*(#targets-1)/2)
  local body=targets[index]
  if body.Material~=Enum.Material[spec[2]] then
   if not body.CustomPhysicalProperties then body.CustomPhysicalProperties=body.CurrentPhysicalProperties end
   body.Material=Enum.Material[spec[2]]
  end
  local folder=body:FindFirstChild("CourseObstacleArt")
  if folder then folder:ClearAllChildren() else folder=Instance.new("Folder");folder.Name="CourseObstacleArt";folder.Parent=body end
  for n,row in spec[3] do
   local p=Instance.new(if row[1]=="Wedge" then "WedgePart" else "Part")
   if row[1]=="Ball" then p.Shape=Enum.PartType.Ball end
   p.Name="Detail"..n
   p.Material=Enum.Material[row[2]]
   p.Color=Color3.fromHex(row[3])
   p.Size=body.Size*Vector3.new(row[4],row[5],row[6])
   p.CFrame=body.CFrame*CFrame.new(body.Size*Vector3.new(row[7],row[8],row[9]))
    *CFrame.Angles(math.rad(row[10] or 0),math.rad(row[11] or 0),math.rad(row[12] or 0))
   p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
   p.Massless=true;p.Anchored=false
   p.Transparency=body.Transparency
   local weld=Instance.new("WeldConstraint")
   weld.Part0=body;weld.Part1=p;weld.Parent=p
   p.Parent=folder
   count+=1
  end
 end
 return count
end
