local Spectators = {}
Spectators.__index = Spectators

function Spectators.new(shared, config, dock)
 local catalog = Instance.new("Folder")
 catalog.Name = "SpectatorTeams"
 catalog.Parent = shared
 return setmetatable({catalog=catalog, config=config, dock=dock, teams={}, focus={}, requests={}}, Spectators)
end

function Spectators:select(player, boat)
 local hull = boat and boat.hull
 local previous = self.focus[player]
 if previous ~= hull then
  if previous then player:RemoveReplicationFocus(previous) end
  self.focus[player] = hull
  if hull then player:AddReplicationFocus(hull) end
 end
 player:SetAttribute("SpectateBoat", boat and boat.model.Name)
end

function Spectators:set(player, enabled)
 player:SetAttribute("Spectating", enabled and true or nil)
 if enabled then
  self.dock(player)
  self:select(player, self.teams[1])
 else
  self:select(player, nil)
 end
end

function Spectators:remove(player)
 self:select(player, nil)
 self.requests[player] = nil
end

function Spectators:request(player, action, boat, phase, now)
 if action ~= "Spectate" and action ~= "SpectateExit" and action ~= "SpectatePrevious" and action ~= "SpectateNext" then return false end
 if now - (self.requests[player] or -math.huge) < self.config.RequestInterval then return true end
 self.requests[player] = now
 -- Racing crews cannot use spectating to abandon or move their kayak.
 if boat and not boat.race.finished and not boat.race.dnf then return true end
 if phase == "Results" or phase == "Resetting" or phase == "Preparing" then return true end
 if action == "Spectate" then
  self:set(player, true)
 elseif action == "SpectateExit" then
  self:set(player, false)
  self.dock(player)
 elseif player:GetAttribute("Spectating") then
  local index = 0
  for i, team in self.teams do
   if team.model.Name == player:GetAttribute("SpectateBoat") then index = i; break end
  end
  if #self.teams > 0 then
   local step = action == "SpectatePrevious" and -1 or 1
   self:select(player, self.teams[(index - 1 + step) % #self.teams + 1])
  end
 end
 return true
end

function Spectators:refresh(active, phase, players)
 local teams, valid = {}, {}
 if phase == "Playing" then
  for boat in active do
   if boat.model.Parent and boat.hull.Parent and next(boat.members) and not boat.race.finished and not boat.race.dnf then
    table.insert(teams, boat)
    valid[boat.model.Name] = boat
    local entry = self.catalog:FindFirstChild(boat.model.Name)
    if not entry then
     entry = Instance.new("StringValue")
     entry.Name = boat.model.Name
     entry.Parent = self.catalog
    end
    local names = {}
    for slot=1,2 do
     local member = boat.members[slot]
     if member then table.insert(names, member.DisplayName) end
    end
    entry.Value = table.concat(names, " + ")
    entry:SetAttribute("Rank", boat.model:GetAttribute("Rank"))
    entry:SetAttribute("Checkpoint", boat.race.index)
    entry:SetAttribute("CheckpointCount", #boat.race.route)
   end
  end
 end
 -- Stable order prevents rank changes from moving the selected team.
 table.sort(teams, function(a,b) return a.model.Name < b.model.Name end)
 self.teams = teams
 for _,entry in self.catalog:GetChildren() do
  if not valid[entry.Name] then entry:Destroy() end
 end
 for _,player in players do
  if player:GetAttribute("Spectating") then
   local id = player:GetAttribute("SpectateBoat")
   local target = id and valid[id]
   if not target then
    for _,boat in teams do
     if not id or boat.model.Name > id then target=boat; break end
    end
    target = target or teams[1]
   end
   self:select(player, target)
  else
   self:select(player, nil)
  end
 end
end

return Spectators
