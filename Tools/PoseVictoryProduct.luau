-- Sample the existing deterministic performance in a detached scene, including stage props.
local frames = {
	VE_001=.5,VE_002=.35,VE_003=1,VE_004=1.5,VE_005=.8,VE_006=2.15,
	VE_007=.8,VE_008=.4,VE_009=1.43,VE_010=.33,VE_011=.35,VE_012=.82,
	VE_013=1.65,VE_014=2.7,VE_015=2.75,VE_016=2.1,VE_017=.45,VE_018=.92,
	VE_019=1.2,VE_020=1.95,VE_021=1.8,VE_022=1.4,VE_023=2.15,VE_024=2.8,
	VE_025=1.6,VE_026=1.0,VE_027=1.8,VE_028=1.2,
	VE_D001=1.1,VE_D002=1.3,VE_D003=.65,VE_D004=1.3,VE_D005=1.3,VE_D006=2.4,
	VE_D007=1.5,VE_D008=1.65
}
local function poseVictory(id, assets)
	local data=game.ReplicatedStorage.PaddlePanic
	local item=assert(require(data.VictoryEmoteData).ById[id],"Unknown victory emote")
	local rig=assets.RigR6
	local stage=Instance.new("Folder")
	local duo=item.Mode=="Duo"
	local actor=require(data.VictoryRenderer).new(stage,duo and {rig,rig} or {rig},assets,CFrame.identity,true)
	local time=frames[id] or item.Duration*.5
	for t=0,time,.1 do actor:update(id,t) end
	actor:update(id,time)
	return stage
end
return poseVictory
