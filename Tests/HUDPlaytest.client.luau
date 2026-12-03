local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local remote=shared:WaitForChild("HUDTest")
local player=game.Players.LocalPlayer
remote.OnClientEvent:Connect(function(kind,id,value)
 if kind=="action" then shared.Action:FireServer(value);task.wait(.25);remote:FireServer(id,{sent=true});return end
 if kind~="inspect" then return end
 local limit=os.clock()+12
 repeat
  task.wait(.2)
  local playing=shared:GetAttribute("Phase")=="Playing"
  local g=player.PlayerGui.RaceHUD
  local h=player.PlayerGui.PaddleHUD
  if g.Panel.Visible==playing and (not playing or #g.Panel.Map.Markers:GetChildren()>0) then break end
 until os.clock()>limit
 task.wait(.8)
 local hud=player.PlayerGui.PaddleHUD
 local gui=player.PlayerGui.RaceHUD
 local markers,rows={},{}
 for _,m in gui.Panel.Map.Markers:GetChildren() do markers[m.Name]={rank=m:GetAttribute("Rank"),status=m:GetAttribute("Status"),yellow=m.Arrow.TextColor3==gui.Templates.TeamMarker:GetAttribute("OwnColor"),position={m.Position.X.Offset,m.Position.Y.Offset}} end
 for _,r in gui.Panel.Ranking.List:GetChildren() do if r:IsA("Frame") then rows[r.Name]={rank=r.Place.Text,status=r.Status.Text,team=r.Team.Text} end end
 local errors={}
 for _,log in game:GetService("LogService"):GetLogHistory() do if log.messageType==Enum.MessageType.MessageError then table.insert(errors,log.message) end end
 remote:FireServer(id,{phase=shared:GetAttribute("Phase"),errors=errors,map=gui.Panel.Visible,timer=gui.Timer.Visible,time=gui.Timer.Value.Text,
  markers=markers,rows=rows,item=hud.ItemSlot.Visible,itemName=hud.ItemSlot.NameLabel.Text,
  left=hud.Left.Visible,right=hud.Right.Visible,speed=gui.Speed.Visible,speedValue=gui.Speed.Value.Text,
  fill=gui.Speed.Track.Fill.Size.Y.Scale,spectator=hud.Spectator.Visible,own=player:GetAttribute("Boat"),
  mapName=gui.Panel.MapName.Text,segments=#gui.Panel.Map.Route:GetChildren()})
end)
player.PlayerGui:WaitForChild("RaceHUD"):WaitForChild("Speed")
local timeout=os.clock()+30
repeat task.wait(.1) until (not player.PlayerGui.RaceHUD.Timer.Visible and not player.PlayerGui.PaddleHUD.ItemSlot.Visible) or os.clock()>timeout
remote:FireServer("ready",{})
