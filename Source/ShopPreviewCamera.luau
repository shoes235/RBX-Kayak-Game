-- Model bounds seed the camera target; visible part bounds avoid empty bounding-box corners.
local PreviewCamera={}
local function collect(root,points,bodyPoints,basis)
 for _,part in root:GetDescendants() do
  if part:IsA("BasePart") and part.Transparency<1 then
   local body=part.Parent:IsA("Model") and part.Parent:FindFirstChildOfClass("Humanoid")~=nil
   for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
    local p=basis:PointToObjectSpace(part.CFrame:PointToWorldSpace(part.Size*Vector3.new(x,y,z)*.5))
    table.insert(points,p)
    if body then table.insert(bodyPoints,p) end
   end end end
  end
 end
end
local function centerOf(points)
 local low=Vector3.new(math.huge,math.huge,math.huge);local high=-low
 for _,p in points do low=low:Min(p);high=high:Max(p) end
 return (low+high)*.5
end
function PreviewCamera.fit(view,profile)
 local camera=view.CurrentCamera;local size=view.AbsoluteSize
 if not camera or size.X<=0 or size.Y<=0 then return end
 camera.FieldOfView=profile.FOV
 local basis=CFrame.lookAt(Vector3.zero,-profile.Direction.Unit)*CFrame.Angles(0,0,math.rad(profile.Roll or 0))
 local points,bodyPoints={},{}
 collect(view.World,points,bodyPoints,basis)
 if #points==0 then return end
 local center=centerOf(profile.Character and #bodyPoints>0 and bodyPoints or points)
 -- Read the model box for a stable depth origin, then fit rendered geometry around the subject.
 local model=view.World:FindFirstChildWhichIsA("Model",true)
 if model then
  local box=model:GetBoundingBox()
  center=Vector3.new(center.X,center.Y,basis:PointToObjectSpace(box.Position).Z)
 end
 local tangent=math.tan(math.rad(camera.FieldOfView*.5))*profile.Fill
 local aspect=size.X/size.Y;local distance=.5
 for _,p in points do
  local relative=p-center
  distance=math.max(distance,relative.Z+math.abs(relative.X)/(tangent*aspect),relative.Z+math.abs(relative.Y)/tangent)
 end
 camera.CFrame=basis*CFrame.new(center+Vector3.new(0,0,distance))
 camera.Focus=CFrame.new(basis:PointToWorldSpace(center))
end
return PreviewCamera
