-- A separate test store and key; never touches a real player's profile.
return function(args)
 assert(game:GetService("RunService"):IsStudio(),"Studio only")
 assert(type(args.key)=="string" and args.key:match("^MemeKayak_"),"Test key required")
 local shared=game.ReplicatedStorage.PaddlePanic
 local config=table.clone(require(shared.DataConfig))
 local Data=require(game.ServerScriptService.PaddleData)
 local real=game:GetService("DataStoreService"):GetDataStore("PaddleMemeKayak_Test_v1")
 local store={}
 function store:GetAsync(_) return real:GetAsync(args.key) end
 function store:UpdateAsync(_,fn) return real:UpdateAsync(args.key,fn) end
 local p={UserId=99001403,Parent=true,attributes={}}
 function p:SetAttribute(k,v) self.attributes[k]=v end
 function p:GetAttribute(k) return self.attributes[k] end
 local daily={canPurchase=function()return true end}
 if args.phase=="write" then
  assert(real:GetAsync(args.key)==nil,"Use a new test key")
  real:UpdateAsync(args.key,function()return 100000 end)
 end
 local data=Data.new(store,config,daily)
 assert(data:load(p),"Load isolated persistent profile")
 local spent=0
 for _,skin in require(shared.MemeKayakCatalog).Items do
  spent+=skin.Price
  if args.phase=="write" then
   local ok,code=data:shop(p,"Buy",skin.Id,true)
   assert(ok,"Persistent purchase "..skin.Id..": "..tostring(code))
  else
   assert(data.profiles[p].data.Owned[skin.Id],"Restored ownership "..skin.Id)
   assert(data.profiles[p].data.Purchases[skin.Id].Price==skin.Price,"Restored receipt")
  end
 end
 assert(p:GetAttribute("Coins")==100000-spent,"Exact saved balance")
 assert(p:GetAttribute("EquippedKayak")=="KAYAK_UFO","Saved equipment")
 assert(data:release(p),"Release persistent test profile")
 return {ok=true,phase=args.phase,store="PaddleMemeKayak_Test_v1",key=args.key,skins=14,coins=100000-spent,equipped="KAYAK_UFO"}
end
