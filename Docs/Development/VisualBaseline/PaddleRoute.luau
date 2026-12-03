local Route={}
Route.__index=Route

function Route.new(nodes)
 local points=nodes:GetChildren()
 table.sort(points,function(a,b) return a:GetAttribute("Order")<b:GetAttribute("Order") end)
 local self=setmetatable({segments={},length=0},Route)
 for i=1,#points-1 do
  local a,b=points[i].Position,points[i+1].Position
  local delta=(b-a)*Vector3.new(1,0,1)
  local length=delta.Magnitude
  assert(length>0,"Route contains duplicate points")
  table.insert(self.segments,{a=a,b=b,direction=delta/length,length=length,start=self.length})
  self.length+=length
 end
 return self
end

function Route:nearest(position)
 local best,distance
 for _,segment in self.segments do
  local along=math.clamp((position-segment.a):Dot(segment.direction),0,segment.length)
  local point=segment.a+segment.direction*along
  local squared=((position-point)*Vector3.new(1,0,1)).Magnitude^2
  if not distance or squared<distance then
   distance=squared
   best={point=point,direction=segment.direction,distance=math.sqrt(squared),along=segment.start+along}
  end
 end
 return best
end

function Route:sample(distance)
 distance=math.clamp(distance,0,self.length)
 for i,segment in self.segments do
  if distance<=segment.start+segment.length or i==#self.segments then
   local p=segment.a+segment.direction*(distance-segment.start)
   return CFrame.lookAt(p,p+segment.direction)
  end
 end
end
return Route

