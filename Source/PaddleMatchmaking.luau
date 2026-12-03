local Matching={}
Matching.__index=Matching

function Matching.new(random)
 return setmetatable({waits={},random=random or Random.new()},Matching)
end

function Matching:build(players,serverType,partyOf)
 local available,teams={},{}
 for _,p in players do available[p]=true end
 if serverType=="SOLO" then
  for _,p in players do table.insert(teams,{p}) end
  return teams
 end
 -- Incomplete friend parties wait together; never split or fill them randomly.
 for _,p in players do
  local party=partyOf(p)
  if available[p] and party then
   if #party.members==2 and available[party.members[1]] and available[party.members[2]] then
    table.insert(teams,table.clone(party.members))
    for _,member in party.members do available[member]=nil;self.waits[member]=nil end
   end
  end
 end
 local singles={}
 for _,p in players do
  if available[p] and not partyOf(p) then table.insert(singles,p) end
 end
 for i=#singles,2,-1 do local j=self.random:NextInteger(1,i);singles[i],singles[j]=singles[j],singles[i] end
 local order={}
 for i,p in singles do order[p]=i end
 table.sort(singles,function(a,b)
  local wa,wb=self.waits[a] or 0,self.waits[b] or 0
  return wa==wb and order[a]<order[b] or wa>wb
 end)
 for i=1,#singles-1,2 do
  table.insert(teams,{singles[i],singles[i+1]})
  self.waits[singles[i]]=nil;self.waits[singles[i+1]]=nil
 end
 if #singles%2==1 then local p=singles[#singles];self.waits[p]=(self.waits[p] or 0)+1 end
 return teams
end

function Matching:remove(player) self.waits[player]=nil end
return Matching
