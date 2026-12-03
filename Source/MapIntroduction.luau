-- Map attributes are the editable source of truth; defaults cover all current courses.
local Http=game:GetService("HttpService")
local Introduction={}
local descriptions={
 WildRiver="Follow the winding river and whirlpools to the finish.",
 HauntedMansion="Break through the mansion waterway filled with ghosts, zombies, and closing doors.",
 EgyptianOasis="Cross the ancient waterway while avoiding mummies, spinning statues, and falling rocks.",
 Sewer="Navigate the underground waterway blocked by pressure jets, fans, and floodgates.",
 LostOcean="Cross the lost ocean while avoiding giant swells and sea monsters.",
 TropicalIsland="Navigate the tropical island waterway and its whirlpools.",
 FrozenOcean="Stay on course while avoiding obstacles in the frozen ocean.",
 RapidCanyon="Find your path through the canyon rapids and obstacles.",
 FloodedCity="Break through the narrow waterways of the flooded city.",
 PirateBay="Paddle toward the finish while avoiding obstacles in Pirate Bay.",
 StormySea="Keep your balance to the end along the stormy sea route.",
 VolcanicIsland="Break through the obstacles along the volcanic island waterway.",
}
local colors={WildRiver="238D9D",HauntedMansion="7053A0",EgyptianOasis="B47B27",Sewer="397D69",
 LostOcean="2568AE",TropicalIsland="269A89",FrozenOcean="468AAB",RapidCanyon="B26D43",
 FloodedCity="507D9A",PirateBay="9B5C48",StormySea="4C6299",VolcanicIsland="B75243"}
local kinds={
 Whirlpool={"◎","Whirlpool","Keep your distance to avoid being pulled in."},
 Chase={"!","Chaser","Create distance from the approaching enemy."},
 Gate={"▥","Floodgate","Pass when the gate opens."},
 Rotate={"↻","Rotating Hazard","Watch the direction of movement."},
 Jet={"↑","Pressure Jet","Avoid the jet warning."},
 Wave={"≈","Swell","Keep your balance across the waves."},
 Rockfall={"▲","Rockfall","Avoid the falling rocks."},
 Ghost={"◇","Ghost","Avoid the appearing ghosts."},
 Blackout={"◐","Blackout","Stay on course even when the lights go out."},
}
local tips={"Alternate your paddles to move forward.","Hold both paddles to recover your balance.",
 "If you fall in, swim back to your team's kayak.","In Duo mode, match your timing with your teammate."}
function Introduction.fromMap(map)
 local hazards,seen={},{}
 for _,v in map:GetDescendants() do
  local kind=v:GetAttribute("Kind")
  if kinds[kind] and not seen[kind] then
   seen[kind]=true
   local h=kinds[kind];table.insert(hazards,{Icon=h[1],Name=h[2],Description=h[3]})
  end
 end
 table.sort(hazards,function(a,b)return a.Name<b.Name end)
 if #hazards==0 then
  hazards={{Icon="≈",Name="Rapids",Description="Steer along the route."},
   {Icon="▲",Name="Course Hazard",Description="Watch ahead to avoid collisions."}}
 end
 local function data(name,fallback)
  local encoded=map:GetAttribute(name)
  if type(encoded)~="string" or encoded=="" then return fallback end
  local ok,value=pcall(Http.JSONDecode,Http,encoded)
  return ok and type(value)=="table" and value or fallback
 end
 local id=map:GetAttribute("MapId") or map.Name
 local color=map:GetAttribute("ThemeColor") or Color3.fromHex(colors[id] or "238D9D")
 return {MapId=id,DisplayName=map:GetAttribute("DisplayName") or id,
  ThumbnailImageId=map:GetAttribute("ThumbnailImageId") or map:GetAttribute("Thumbnail") or "",
  Description=map:GetAttribute("Description") or descriptions[id] or "Avoid hazards along the route and reach the finish line.",
  Objective=map:GetAttribute("Objective") or "Pass the checkpoints in order and reach the finish line!",
  Hazards=data("Hazards",hazards),ThemeColor={color.R,color.G,color.B},GameplayTips=data("GameplayTips",tips)}
end
return Introduction
