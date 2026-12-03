-- Idempotent Edit installer for the runtime map loader.
assert(not game:GetService("RunService"):IsRunning())
local module=game.ServerScriptService.PaddleMaps
local src=module.Source
local anchor=" self:applyEnvironment(map)"
local beginAt,endAt=src:find(anchor,1,true)
assert(beginAt and not src:find(anchor,endAt+1,true),"Expected unique environment initialization")
local code=[[
 for _,groupName in {"MovingObstacles","Gimmicks"} do
  local group=map:FindFirstChild(groupName)
  if not group then continue end
  for _,object in group:GetChildren() do
   local cue=object:FindFirstChild("CourseWarning")
   if cue and cue:IsA("Highlight") then
    local function refresh()
     cue.Enabled=object:GetAttribute("Warning")==true
    end
    object:GetAttributeChangedSignal("Warning"):Connect(refresh)
    refresh()
   end
  end
 end]]
if not src:find(code,1,true) then module.Source=src:sub(1,endAt).."\n"..code..src:sub(endAt+1) end
-- The legacy moving-obstacle controller fades only its root on bridge collapse.
local sync=[[
 for _,body in map.MovingObstacles:GetChildren() do
  local art=body:FindFirstChild("CourseObstacleArt")
  if art then
   local parts=art:GetChildren()
   local function syncObstacleAlpha()
    for _,part in parts do part.Transparency=body.Transparency end
   end
   body:GetPropertyChangedSignal("Transparency"):Connect(syncObstacleAlpha)
   syncObstacleAlpha()
  end
 end]]
local updated=module.Source
if not updated:find(sync,1,true) then
 module.Source=updated:sub(1,endAt).."\n"..sync..updated:sub(endAt+1)
end
return "Course warnings and obstacle visibility bound"
