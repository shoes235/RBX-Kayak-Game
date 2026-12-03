local clone=game.ServerScriptService.VictoryService:Clone();clone.Parent=game.ServerStorage
local Service=require(clone)
local function boat(rank,finished,members) return {race={finishRank=rank,finished=finished},members=members or {}} end
local ranked=Service.standings({boat(3,true),boat(4,true),boat(1,true),boat(2,false),boat(0,true),boat(1,true)},3)
assert(#ranked==2 and ranked[1].Rank==1 and ranked[2].Rank==3,"Ranks filter and holes")
local request=Instance.new("BindableEvent");local changed=Instance.new("BindableEvent")
local attrs={Phase="Results"};local messages={}
local shared={
 VictoryRequest={OnServerEvent=request.Event},
 VictoryEvent={FireAllClients=function(_,action,packet) table.insert(messages,{action,packet}) end,FireClient=function() end},
 GetAttribute=function(_,key)return attrs[key]end,
 SetAttribute=function(_,key,value)attrs[key]=value end,
 GetAttributeChangedSignal=function()return changed.Event end
}
local data={profiles={},ready=function(_,p)return data and true or true end}
local players={};local resources={}
for i=1,6 do
 local event=Instance.new("BindableEvent");local model=Instance.new("Model");local root=Instance.new("Part");root.Name="HumanoidRootPart";root.Parent=model
 local p={UserId=i,DisplayName="Test"..i,Parent=game.Players,Character=model,CharacterRemoving=event.Event}
 players[i]=p;data.profiles[p]={data={Owned={},Equipped={}}};table.insert(resources,event);table.insert(resources,model)
end
local configModule=game.ReplicatedStorage.PaddlePanic.VictoryConfig:Clone();configModule.Parent=game.ServerStorage
local config=table.clone(require(configModule));config.Enabled=true
local s=Service.new(data,shared,config)
s:finish({boat(3,true,{players[5],players[6]}),boat(1,true,{players[1],players[2]}),boat(2,true,{players[3],players[4]}),boat(4,true,{players[1]})},"three")
assert(s.active and #s.active.Entries==3,"Three podium ranks")
for rank,entry in s.active.Entries do assert(entry.Rank==rank and #entry.UserIds==2 and entry.Id=="victory_cheer","Duo fallback") end
local token=s.active.Token;s:finish({},"three");assert(s.active.Token==token,"No duplicate round")
s:finish({boat(2,true,{players[3]})},"single");assert(#s.active.Entries==1 and s.active.Entries[1].Rank==2,"Only actual finisher")
resources[5]:Fire();task.wait();assert(not s.active and not attrs.VictoryPresentation,"Respawn cleanup")
s:finish({boat(1,false,{players[1]})},"dnf");assert(not s.active,"DNF excluded")
s:destroy();clone:Destroy();configModule:Destroy();request:Destroy();changed:Destroy();for _,v in resources do v:Destroy() end
return {Passed=true,Checks={"top three","rank holes","duplicates","six duo actors","approved fallback","single finisher","respawn cleanup","DNF excluded"}}