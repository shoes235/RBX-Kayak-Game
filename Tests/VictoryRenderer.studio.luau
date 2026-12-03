local f=Instance.new("Folder");f.Parent=game.ServerStorage
for _,n in {"VictoryEmoteData","VictoryConfig","VictorySequences","VictoryRenderer"} do game.ReplicatedStorage.PaddlePanic[n]:Clone().Parent=f end
local d=require(f.VictoryEmoteData);local R=require(f.VictoryRenderer)
local assets=workspace.VictorySystemReview.VictoryAssets
local parent=Instance.new("WorldModel");parent.Parent=f
for _,e in d.Items do
 local rig=assets.RigR6
 local r=R.new(parent,e.Mode=="Duo" and {rig,rig} or {rig},assets,CFrame.identity,true)
 for loop=1,3 do for step=0,20 do r:update(e.Id,e.Duration*step/20) end end
 for _,actor in r.actors do assert(actor.root.CollisionGroup=="VictoryPresentation") end
 r:destroy();assert(#parent:GetChildren()==0)
end
f:Destroy();return {rendered=36,loops=3,cleanup=true}