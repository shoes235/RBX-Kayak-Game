return function(Data,catalog)
 local values={}
 local function copy(v) if type(v)~="table" then return v end local r={} for k,x in v do r[k]=copy(x) end return r end
 local store={};function store:UpdateAsync(k,fn) values[k]=copy(fn(copy(values[k])));return copy(values[k]) end
 local cfg=table.clone(require(game.ReplicatedStorage.PaddlePanic.DataConfig));cfg.RetryDelay=0
 local p={UserId=99101,Parent=true,attributes={}};function p:SetAttribute(k,v)self.attributes[k]=v end;function p:GetAttribute(k)return self.attributes[k]end
 local offered={victory_cheer=true,trail_blue=true,aura_mint=true}
 local rotation={canPurchase=function(_,id) return offered[id]==true,"NotInDailyShop" end}
 local data=Data.new(store,cfg,rotation);assert(data:load(p))
 data.profiles[p].data.Coins=10000
 local report={}
 for _,id in {"victory_cheer","trail_blue","aura_mint"} do assert(data:shop(p,"Buy",id,true));table.insert(report,"purchase "..id) end
 assert(p:GetAttribute("EquippedVictory")=="victory_cheer" and p:GetAttribute("EquippedTrail")=="trail_blue" and p:GetAttribute("EquippedAura")=="aura_mint");table.insert(report,"independent equipment slots")
 assert(p:GetAttribute("Coins")==8300);table.insert(report,"exact coin debit")
 assert(not data:shop(p,"Buy","victory_confetti") and not data:shop(p,"Buy","victory_trophy"));table.insert(report,"retired victories unavailable")
 assert(data:release(p));data=Data.new(store,cfg,rotation);assert(data:load(p))
 assert(p:GetAttribute("EquippedVictory")=="victory_cheer" and p:GetAttribute("EquippedTrail")=="trail_blue" and p:GetAttribute("EquippedAura")=="aura_mint");table.insert(report,"mock store reconnect")
 assert(data:shop(p,"Unequip","trail_blue"));assert(not p:GetAttribute("EquippedTrail") and p:GetAttribute("EquippedAura")=="aura_mint");table.insert(report,"independent unequip")
 assert(catalog.ById.victory_confetti and catalog.ById.victory_trophy);table.insert(report,"legacy IDs retained")
 data:release(p);return report
end
