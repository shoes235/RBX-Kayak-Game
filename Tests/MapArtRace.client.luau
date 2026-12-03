local shared=game.ReplicatedStorage:WaitForChild("PaddlePanic")
local remote=shared:WaitForChild("MapArtRaceProbe")
local run=game:GetService("RunService")
remote.OnClientEvent:Connect(function(map)
	shared:SetAttribute("ArtSampleView",map)
	local dtList={}
	local elapsed,strokeAt,left=0,.1,true
	while elapsed<4 do
		local dt=run.RenderStepped:Wait()
		elapsed+=dt
		if elapsed>=strokeAt then
			shared.Action:FireServer(left and "Left" or "Right")
			left=not left
			strokeAt=elapsed+.18
		end
		if elapsed>=1 then table.insert(dtList,dt*1000) end
	end
	table.sort(dtList)
	local size=workspace.CurrentCamera.ViewportSize
	remote:FireServer(map,{n=#dtList,p50=dtList[math.ceil(#dtList*.50)],p95=dtList[math.ceil(#dtList*.95)],width=size.X,height=size.Y})
	shared:SetAttribute("ArtSampleView",nil)
end)
while not shared:GetAttribute("ArtRaceStatus") do
	remote:FireServer("Ready")
	task.wait(1)
end
