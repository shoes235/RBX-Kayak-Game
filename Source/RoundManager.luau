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
   else
    self.roster=ready
    if e.reveal then e.reveal() end
    self:set("Revealing",now+c.RevealSeconds)
   end
  end
 elseif self.phase=="ModeVote" and now>=self.deadline then
  e.voteEnd()
  e.voteBegin("MapVote")
  self:set("MapVote",now+c.MapVoteSeconds)
 elseif self.phase=="MapVote" and now>=self.deadline then
  e.voteEnd()
  self.roster=e.candidates()
  if e.reveal then e.reveal() end
  self:set("Revealing",now+c.RevealSeconds)
 elseif self.phase=="Revealing" and now>=self.deadline then
  self.loadingSince=now
  self:set("Preparing",now+c.PrepareTimeout)
 elseif self.phase=="Preparing" then
  if not self.prepareTask then
   self.prepareDone=false
   self.prepareTask=task.defer(function()
    local earliestStart=now+c.PrepareTimeout+c.ReadyTimeout+c.PreviewSeconds+c.Countdown
    self.prepareOK,self.prepared=pcall(e.prepare,self.roster,earliestStart)
    self.prepareDone=true
   end)
  elseif self.prepareDone or now>=self.deadline then
   local timedOut=not self.prepareDone
   if timedOut then task.cancel(self.prepareTask) end
   self.prepareTask=nil;self.roster=nil
   if not timedOut and self.prepareOK and self.prepared then
    self:set("Loading",now+c.ReadyTimeout)
   else
    if e.loadFailed then e.loadFailed(timedOut and "Map preparation timed out" or tostring(self.prepared)) end
    self:set("LoadFailed",now+c.FailureSeconds)
   end
  end
 elseif self.phase=="Loading" then
  local expired=now>=self.deadline
  if now-self.loadingSince>=c.MinimumSeconds and (e.ready() or expired) then
   if e.preview then e.preview(expired) end
   self:set("Preview",now+c.PreviewSeconds)
  end
 elseif self.phase=="Preview" and now>=self.deadline then
  self:set("Starting",now+c.Countdown)
 elseif self.phase=="LoadFailed" and now>=self.deadline then
  self:set("Resetting")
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
