assert(not game:GetService("RunService"):IsRunning(),"Edit mode required")
local module=game.ServerScriptService.PaddleMaps
local src=module.Source
local function insert(anchor,addition)
	if src:find(addition,1,true) then return end
	local a,b=src:find(anchor,1,true)
	assert(a and not src:find(anchor,b+1,true),"Unexpected map loader")
	src=src:sub(1,b)..addition..src:sub(b+1)
end
insert("function Maps:applyEnvironment(map)",[[

 local settings=map:FindFirstChild("LightingSettings")
 if settings and settings:GetAttribute("GradeTint") then
  local grade=Instance.new("ColorCorrectionEffect")
  grade.Name="PaddleCourseGrade"
  grade.TintColor=settings:GetAttribute("GradeTint")
  grade.Saturation=settings:GetAttribute("GradeSaturation") or 0
  grade.Parent=Lighting
  self.courseGrade=grade
 end]])
insert("function Maps:unload()",[[

 if self.courseGrade then self.courseGrade:Destroy();self.courseGrade=nil end]])
if src~=module.Source then module.Source=src end
return "Course grade bound"
