local Players=game:GetService("Players")
local shared=game.ReplicatedStorage.PaddlePanic
local config=require(shared.MinimapConfig)
local feed=require(script.Parent.PaddleMinimapFeed).new(config)
local remote=shared.RaceHUDSnapshot
local course=workspace.PaddlePanic
local requests={}
local nextUI=0
local latest

local function snapshot(includeStandings)
 local phase=shared:GetAttribute("Phase")
 local showing=phase=="Playing" or phase=="Starting"
 feed:setMap(showing and course:FindFirstChild("ActiveMap") or nil)
 local packet={revision=feed.revision,phase=phase,deadline=shared:GetAttribute("PhaseUntil"),
  positions=showing and feed:positions(course.Kayaks) or {},sentAt=workspace:GetServerTimeNow()}
 if includeStandings then
  packet.teams=showing and feed:standings(course.Kayaks,Players:GetPlayers()) or {}
 end
 return packet
end

remote.OnServerEvent:Connect(function(player)
 local now=os.clock()
 if now-(requests[player] or -math.huge)<1 then return end
 requests[player]=now
 local packet=snapshot(true)
 packet.course=feed.course
 remote:FireClient(player,packet)
end)
Players.PlayerRemoving:Connect(function(player) requests[player]=nil end)

while true do
 local now=os.clock()
 local revision=feed.revision
 local include=now>=nextUI
 local packet=snapshot(include)
 if include then nextUI=now+config.UIInterval end
 if revision~=feed.revision then packet.course=feed.course end
 -- One empty packet clears a finished round; no idle network traffic.
 if feed.course or latest~=packet.phase or revision~=feed.revision then remote:FireAllClients(packet) end
 latest=packet.phase
 task.wait(config.PositionInterval)
end
