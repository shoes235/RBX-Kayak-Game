-- Studio Edit only. Run against the integrated 16-item place.
assert(not game:GetService("RunService"):IsRunning(), "Stop Play first")
local server = game.ServerScriptService.PaddleServer
local original = server.Source
local needle = "  local pool=boat.loadouts[rider]"
local guard = [[  local occupant=boat.model["Seat"..seat].Occupant
  if not occupant or occupant.Parent~=rider.Character or occupant.Health<=0 then continue end
]]
if not original:find(guard..needle, 1, true) then
 local first, last = original:find(needle, 1, true)
 assert(first and not original:find(needle, last+1, true), "Expected one integrated collectBox loadout lookup")
 server.Source = original:sub(1,first-1)..guard..original:sub(first)
end
return "Verified seat occupant before equipment draw"
