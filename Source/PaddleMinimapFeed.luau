-- Presentation snapshots only: ranks/progress are owned by PaddleServer/PaddleRace.
local Feed = {}
Feed.__index = Feed

function Feed.new(config)
 return setmetatable({config=config, revision=0, map=nil, course=nil, names={}},Feed)
end

local function ordered(folder)
 local parts=folder:GetChildren()
 table.sort(parts,function(a,b) return a:GetAttribute("Order")<b:GetAttribute("Order") end)
 return parts
end

function Feed:setMap(map)
 if self.map==map then return false end
 self.map=map
 self.revision+=1
 self.course=nil
 table.clear(self.names)
 if not map then return true end
 local gates,points={},{}
 for _,gate in ordered(map.Checkpoints) do table.insert(gates,gate.Position) end
 if map:FindFirstChild("RouteNodes") then
  for _,node in ordered(map.RouteNodes) do table.insert(points,node.Position) end
 else
  table.insert(points,map.Start.Position)
  for _,position in gates do table.insert(points,position) end
 end
 local low,high=Vector2.new(math.huge,math.huge),Vector2.new(-math.huge,-math.huge)
 local function include(p)
  low=Vector2.new(math.min(low.X,p.X),math.min(low.Y,p.Z))
  high=Vector2.new(math.max(high.X,p.X),math.max(high.Y,p.Z))
 end
 for _,p in points do include(p) end
 for _,p in gates do include(p) end
 include(map.Start.Position)
 local pad=Vector2.one*self.config.BoundsPadding
 self.course={points=points,gates=gates,start=map.Start.Position,low=low-pad,high=high+pad,
  name=map:GetAttribute("DisplayName") or map.Name}
 return true
end

function Feed:positions(models)
 local positions={}
 for _,model in models:GetChildren() do
  local hull=model:FindFirstChild("Hull")
  if hull then positions[model.Name]=hull.CFrame end
 end
 return positions
end

function Feed:standings(models,players)
 local names={}
 for _,player in players do
  local id=player:GetAttribute("Boat")
  if id then
   names[id]=names[id] or {}
   table.insert(names[id],player.DisplayName)
  end
 end
 local teams={}
 for _,model in models:GetChildren() do
  local rank=model:GetAttribute("Rank")
  if not rank then continue end
  local members=names[model.Name]
  if members then table.sort(members) end
  if members then self.names[model.Name]=table.concat(members," + ") end
  table.insert(teams,{id=model.Name,name=self.names[model.Name] or "Team "..model.Name,
   rank=rank,status=model:GetAttribute("RaceStatus") or "Racing",
   progress=model:GetAttribute("Progress") or 0,checkpoint=model:GetAttribute("Checkpoint") or 0,
   checkpointCount=model:GetAttribute("CheckpointCount") or 0})
 end
 -- This orders already adjudicated ranks; it does not compute race progress/rank.
 table.sort(teams,function(a,b) return a.rank==b.rank and a.id<b.id or a.rank<b.rank end)
 return teams
end

return Feed
