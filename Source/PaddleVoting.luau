local Http=game:GetService("HttpService")
local Voting={}
Voting.__index=Voting
function Voting.new(shared,config,storage)
 return setmetatable({shared=shared,config=config,storage=storage,votes={},random=Random.new()},Voting)
end
function Voting:maps(mode)
 local choices={}
 local mapStyles={
  TropicalIsland="Tropical",RapidCanyon="Canyon",FrozenOcean="Frozen",FloodedCity="City",
  PirateBay="Pirate",StormySea="Storm",VolcanicIsland="Volcano",WildRiver="River",
  Sewer="Sewer",HauntedMansion="Haunted",EgyptianOasis="Oasis",LostOcean="Ocean",
 }
 local mapThumbnails={
  TropicalIsland="rbxassetid://113986542753920",RapidCanyon="rbxassetid://90460894612949",FrozenOcean="rbxassetid://114742200787444",
  FloodedCity="rbxassetid://118952557611113",PirateBay="rbxassetid://95106131297958",StormySea="rbxassetid://79074250134510",
  VolcanicIsland="rbxassetid://96468975066520",WildRiver="rbxassetid://125617407278494",Sewer="rbxassetid://122639988715167",
  HauntedMansion="rbxassetid://139535818135640",EgyptianOasis="rbxassetid://118572284954013",LostOcean="rbxassetid://84024645215228",
 }
 for _,map in self.storage:GetChildren() do
  local supports=","..(map:GetAttribute("SupportedModes") or "Classic,Chaos,NaturalDisaster,Escape")..","
  if map:IsA("Model") and map:GetAttribute("Enabled")~=false and string.find(supports,","..(mode=="ItemRace" and "Classic" or mode)..",",1,true) then
   table.insert(choices,{Id=map.Name,Name=map:GetAttribute("DisplayName") or map.Name,Description=mode.." race",Thumbnail=map:GetAttribute("Thumbnail") or mapThumbnails[map.Name] or "",Style=map:GetAttribute("VoteStyle") or mapStyles[map.Name] or "River"})
  end
 end
 return choices
end
function Voting:begin(kind)
 self.kind=kind;self.votes={};self.options={}
 local candidates={}
 local limit
 if kind=="ModeVote" then
  for _,mode in self.config.Modes do if #self:maps(mode.Id)>0 then table.insert(candidates,mode) end end
  limit=self.config.MaxModeCandidates
 else
  candidates=self:maps(self.mode)
  limit=self.config.MaxMapCandidates
 end
 for i=#candidates,2,-1 do local j=self.random:NextInteger(1,i);candidates[i],candidates[j]=candidates[j],candidates[i] end
 for i=1,math.min(#candidates,limit) do table.insert(self.options,candidates[i]) end
 assert(#self.options>0,"No compatible voting candidates")
 self:publish()
end
function Voting:publish()
 local counts={}
 for _,option in self.options do counts[option.Id]=0 end
 for _,id in self.votes do if counts[id] then counts[id]+=1 end end
 self.shared:SetAttribute("VoteOptions",Http:JSONEncode(self.options))
 self.shared:SetAttribute("VoteCounts",Http:JSONEncode(counts))
end
function Voting:cast(player,id)
 if type(id)~="string" then return false end
 for _,option in self.options or {} do
  if id==option.Id then self.votes[player]=id;player:SetAttribute("VoteChoice",id);self:publish();return true end
 end
 return false
end
function Voting:remove(player) self.votes[player]=nil;if self.options then self:publish() end end
function Voting:finish()
 local counts={};local best=-1;local tied={}
 for _,option in self.options do counts[option.Id]=0 end
 for _,id in self.votes do if counts[id] then counts[id]+=1 end end
 for _,option in self.options do
  local n=counts[option.Id]
  if n>best then best=n;tied={option.Id} elseif n==best then table.insert(tied,option.Id) end
 end
 local winner=tied[self.random:NextInteger(1,#tied)]
 if self.kind=="ModeVote" then self.mode=winner;self.shared:SetAttribute("GameMode",winner)
 else self.map=winner end
 self.kind=nil
 return winner
end
return Voting
