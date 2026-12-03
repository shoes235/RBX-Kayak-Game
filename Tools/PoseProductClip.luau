-- Build the paddle preview at the keyframe with the largest arm/torso rotation.
-- R15 victory performances use their own authored rig and review capture.
local function poseProduct(itemId, rigTemplate)
	local shared=game.ReplicatedStorage.PaddlePanic
	local definition=assert(require(shared.PaddleAnimationData).ById[itemId],"Unknown paddle clip")
	local clip=definition.PreviewAnimationId
	local sequence=game:GetService("AnimationClipProvider"):GetAnimationClipAsync(clip)
	local selected,best=nil,-1
	for _,key in sequence:GetKeyframes() do
		local score=0
		for _,pose in key:GetDescendants() do
			if pose:IsA("Pose") and (pose.Name=="Right Arm" or pose.Name=="Left Arm" or pose.Name=="Torso") then
				local _,angle=pose.CFrame:ToAxisAngle()
				score+=math.abs(angle)
			end
		end
		if score>best then best,selected=score,key end
	end
	assert(selected,"Animation has no keyframes")
	local rig=rigTemplate:Clone()
	rig:PivotTo(CFrame.identity)
	local partFrames={HumanoidRootPart=rig.HumanoidRootPart.CFrame}
	local motors={}
	for _,joint in rig:GetDescendants() do
		if joint:IsA("Motor6D") then motors[joint.Part1.Name]=joint end
	end
	local gear
	if not definition.HidePaddle then
		gear=shared.ShopAssets.DefaultPaddle:Clone()
		gear.Parent=rig
	end
	local function apply(pose,parent)
		local joint=motors[pose.Name]
		local here=parent
		if joint then
			here=parent*joint.C0*pose.CFrame*joint.C1:Inverse()
			partFrames[pose.Name]=here
		elseif pose.Name=="Shaft" and gear then
			local target=parent*require(shared.VisualConfig).IdleOffset*pose.CFrame
			gear:PivotTo(target*gear.Shaft.CFrame:ToObjectSpace(gear:GetPivot()))
		end
		for _,child in pose:GetSubPoses() do apply(child,here) end
	end
	for _,root in selected:GetPoses() do apply(root,rig.HumanoidRootPart.CFrame) end
	for name,cf in partFrames do rig[name].CFrame=cf end
	return rig
end
return poseProduct
