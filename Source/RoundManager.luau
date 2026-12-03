local RoundManager={}
RoundManager.__index=RoundManager

function RoundManager.new(config,events)
 local self=setmetatable({config=config,events=events},RoundManager)
 self:set("WaitingForPlayers")
 return self
end

function RoundManager:set(phase,deadline)
 self.phase=phase
 self.deadline=deadline
 self.events.publish(phase,deadline)
end

function RoundManager:update(now)
 if self.busy then return end
 local e,c=self.events,self.config
 if self.phase=="WaitingForPlayers" or self.phase=="Intermission" then
  local ready=e.candidates()
  if #ready<c.MinimumPlayers then
   if self.phase=="Intermission" then self:set("WaitingForPlayers") end
  elseif self.phase=="WaitingForPlayers" then
   self:set("Intermission",now+c.Intermission)
  elseif now>=self.deadline then
   if e.voteBegin then
    e.voteBegin("ModeVote")
    self:set("ModeVote",now+c.VoteSeconds)
   else self.roster=ready;self:set("Preparing") end
  end
 elseif self.phase=="ModeVote" and now>=self.deadline then
  e.voteEnd()
  e.voteBegin("MapVote")
  self:set("MapVote",now+c.MapVoteSeconds)
 elseif self.phase=="MapVote" and now>=self.deadline then
  e.voteEnd()
  self.roster=e.candidates()
  self:set("Preparing")
 elseif self.phase=="Preparing" then
  local start=now+c.Countdown
  self.busy=true
  local launched=e.prepare(self.roster,start)
  self.busy=false
  self.roster=nil
  if launched then self:set("Starting",workspace:GetServerTimeNow()+c.Countdown) else self:set("WaitingForPlayers") end
 elseif self.phase=="Starting" and now>=self.deadline then
  e.start(now)
  self:set("Playing",now+c.Timeout)
 elseif self.phase=="Playing" and (now>=self.deadline or e.done()) then
  self:set("Results",now+c.Results)
  e.results()
 elseif self.phase=="Results" and now>=self.deadline then
  self:set("Resetting")
 elseif self.phase=="Resetting" then
  self.busy=true
  e.reset()
  self.busy=false
  self:set("WaitingForPlayers")
 end
end
return RoundManager