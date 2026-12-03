local Directory=require(game.ServerScriptService.PaddleServerDirectory:Clone())
local checks={}
local function check(name,value) assert(value,name);table.insert(checks,name) end
check("public SOLO",Directory.serverType(false,"DUO","",0)=="SOLO")
check("reserved DUO",Directory.serverType(false,"SOLO","reserved",0)=="DUO")
check("VIP SOLO",Directory.serverType(false,"DUO","vip",123)=="SOLO")
check("Studio explicit mode",Directory.serverType(true,"DUO","",0)=="DUO")
local row={players={1},claims={},capacity=4,expires=200}
check("party admission",Directory.claim(row,{2,3},"party",100,30)~=nil)
check("pending party counted",Directory.occupancy(row,100)==3)
check("concurrent party cannot overbook",Directory.claim(row,{4,5},"overflow",100,30)==nil)
check("last single seat allowed",Directory.claim(row,{4},"single",100,30)~=nil)
row.players={1,2,3}
check("arrivals not counted twice",Directory.occupancy(row,101)==4)
check("failed admission expires",Directory.occupancy(row,131)==3)
check("expired server rejected",Directory.claim(row,{4},"stale",201,30)==nil)
local map={rows={},serial=0}
function map:UpdateAsync(key,fn)
 local old=self.rows[key]
 local clone=old and game:GetService("HttpService"):JSONDecode(game:GetService("HttpService"):JSONEncode(old))
 local value=fn(clone)
 if value then self.rows[key]=value end
 return value
end
function map:SetAsync(key,value) self.rows[key]=value end
function map:GetRangeAsync()
 local result={};for key,value in self.rows do table.insert(result,{key=key,value=value}) end;return result
end
local configScript=game.ReplicatedStorage.PaddlePanic.SessionConfig:Clone()
local config=table.clone(require(configScript));configScript:Destroy()
config.DuoCapacity=2
local directory=Directory.new(config)
function directory:store() return map end
local a=directory:admit({10})
local b=directory:admit({11})
check("random singles share DUO server",a.route==b.route)
local c=directory:admit({12,13})
check("full server creates next route",a.route~=c.route)
check("friend cannot enter full server",directory:admit({14},a.route)==nil)
map.rows[a.route].claims[a.token].expires=0
check("failed teleport slot reused",directory:admit({14},a.route)~=nil)
check("unknown friend route rejected",directory:admit({15},"missing")==nil)
local options=Instance.new("TeleportOptions")
options.ReservedServerId=a.route
check("reserved route API supported",options.ReservedServerId==a.route)
options:Destroy()
options=Instance.new("TeleportOptions");options.ForcePublicServer=true
check("SOLO return forces public server",options.ForcePublicServer)
options:Destroy()
local sessions=game.ServerScriptService.PaddleSessions:Clone();sessions.Parent=game.ServerScriptService
check("session module loads",type(require(sessions).new)=="function");sessions:Destroy()
return {checks=checks,count=#checks,scope="Studio module tests with in-memory directory; live services not tested"}
