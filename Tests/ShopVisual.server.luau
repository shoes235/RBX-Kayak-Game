return function(c)
 local Players=game:GetService("Players")
 local shared=game.ReplicatedStorage.PaddlePanic
 c.round.busy=true
 assert(c.data.store==nil,"Session-only visual test")
 local player
 repeat task.wait(.1);player=Players:GetPlayers()[1] until player and c.data:ready(player) and #c.round.events.candidates()>0
 c.data.profiles[player].data.Coins=30000
 c.data:publish(player,c.data.profiles[player].data)
 for _,id in {"kayak_racing","kayak_log","kayak_duck","kayak_ghost","kayak_pirate"} do assert(c.data:shop(player,"Buy",id,true)) end
 c.sessions.serverType="SOLO"
 c.voting.mode="Classic";c.voting.map="TropicalIsland";c.modes:choose("Classic")
 local roster=c.round.events.candidates();c.round:set("Preparing")
 assert(c.round.events.prepare(roster,workspace:GetServerTimeNow()+1))
 c.round:set("Starting");task.wait(1);c.round.events.start(workspace:GetServerTimeNow());c.round:set("Playing",workspace:GetServerTimeNow()+300)
 local boat=c.kayaks[player]
 task.wait(2)
 boat.hull.Anchored=true
 shared:SetAttribute("ShopVisualReady",true)
 shared.ShopVisual.OnServerEvent:Connect(function(p,id)
  if p==player then c.data:shop(p,"Equip",id) end
 end)
end
