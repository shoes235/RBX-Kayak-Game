-- Execute in Edit mode. Exercises the real RoundManager with controlled time.
local Round=loadstring(game.ServerScriptService.RoundManager.Source)()
local c={MinimumPlayers=1,Intermission=0,VoteSeconds=0,MapVoteSeconds=0,RevealSeconds=1,
 PrepareTimeout=5,ReadyTimeout=4,MinimumSeconds=3,PreviewSeconds=2.7,Countdown=3,Timeout=30,Results=1,FailureSeconds=1}
local ready,starts,expired,reset=false,0,false,0
local e={publish=function()end,candidates=function()return {1,2}end,
 voteBegin=function()end,voteEnd=function()end,reveal=function()end,
 prepare=function()return true end,ready=function()return ready end,
 preview=function(timeout)expired=timeout end,start=function()starts+=1 end,
 done=function()return false end,results=function()end,reset=function()reset+=1 end,loadFailed=function()end}
local r=Round.new(c,e)
r:update(0);r:update(0);r:update(0);r:update(0)
assert(r.phase=="Revealing")
r:update(1);r:update(1);task.wait();r:update(1)
assert(r.phase=="Loading")
ready=true;r:update(3.9);assert(r.phase=="Loading","minimum duration")
r:update(4);assert(r.phase=="Preview" and starts==0)
r:update(6.69);assert(r.phase=="Preview")
r:update(6.7);assert(r.phase=="Starting" and starts==0)
r:update(9.71);assert(r.phase=="Playing" and starts==1)
r:update(9.8);assert(starts==1)
ready=false;r.loadingSince=10;r:set("Loading",14);r:update(14)
assert(r.phase=="Preview" and expired,"timeout proceeds")
e.prepare=function()error("expected test failure")end
r:set("Preparing",25);r:update(20);task.wait();r:update(20)
assert(r.phase=="LoadFailed","prepare exception")
r:update(21);r:update(21);assert(reset==1 and r.phase=="WaitingForPlayers")
e.prepare=function()task.wait(30);return true end
r:set("Preparing",30);r:update(25);task.wait();r:update(30)
assert(r.phase=="LoadFailed","prepare timeout")
return {passed=true,checks={"minimum duration","ready gate","preview duration","countdown","single start","ready timeout","prepare exception","prepare timeout","reset"}}
