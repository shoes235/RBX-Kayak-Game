-- Run in the Studio client command bar during Intermission.
local run = game:GetService("RunService")
local stats = game:GetService("Stats")
local camera = workspace.CurrentCamera
local shared = game.ReplicatedStorage:WaitForChild("PaddlePanic")
local pose = CFrame.lookAt(Vector3.new(0, 40, 90), Vector3.new(0, 6, 0))
local oldType, oldPose = camera.CameraType, camera.CFrame
local frames, phases = {}, {}

run:BindToRenderStep("IntegrationBenchCamera", Enum.RenderPriority.Camera.Value + 10, function()
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = pose
end)
for _ = 1, 45 do
	run.RenderStepped:Wait()
end
local start = os.clock()
while os.clock() - start < 8 do
	local dt = run.RenderStepped:Wait()
	table.insert(frames, dt * 1000)
	phases[tostring(shared:GetAttribute("Phase"))] = true
end
run:UnbindFromRenderStep("IntegrationBenchCamera")
camera.CameraType, camera.CFrame = oldType, oldPose
table.sort(frames)
return game.HttpService:JSONEncode({
	frames = #frames,
	medianMS = frames[math.ceil(#frames * 0.5)],
	p95MS = frames[math.ceil(#frames * 0.95)],
	maxMS = frames[#frames],
	viewport = {camera.ViewportSize.X, camera.ViewportSize.Y},
	phases = phases,
	world = #workspace:GetDescendants(),
	memoryMB = stats:GetTotalMemoryUsageMb(),
	map = shared:GetAttribute("MapId"),
})
