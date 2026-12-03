local Definitions=require(script.Parent.PaddleAnimationData)
local Playback={}
Playback.__index=Playback

local function destroyPair(pair)
 for _,track in pair do track:Stop(0);track:Destroy() end
end

function Playback.new(animator,rigType,legacyAnimations,config)
 local self=setmetatable({animator=animator,rigType=rigType,config=config,default={},selected={},generation=0,strokeGeneration=0},Playback)
 local definition=Definitions.ById[Definitions.DefaultId]
 if Definitions.isReady(definition) and definition.RigType==rigType then
  self.default=self:loadPair(definition)
 elseif rigType=="R15" and legacyAnimations then
  -- Existing project assets are R15. Never treat a successful load as R6 compatibility.
  for _,side in {"Left","Right"} do
   local animation=legacyAnimations:FindFirstChild("Paddle"..side)
   if animation then self.default[side]=self:load(animation.AnimationId) end
  end
 end
 return self
end

function Playback:load(id)
 local animation=Instance.new("Animation");animation.AnimationId=id
 local ok,track=pcall(function() return self.animator:LoadAnimation(animation) end)
 animation:Destroy()
 if not ok then warn("Paddle animation load failed",id,track);return nil end
 track.Priority=Enum.AnimationPriority.Action2;track.Looped=true
 return track
end

function Playback:loadPair(item)
 return {Left=self:load(item.LeftPaddleAnimationId),Right=self:load(item.RightPaddleAnimationId)}
end

function Playback:setItem(id)
 if self.destroyed or self.itemId==id then return end
 self.itemId=id;self.generation+=1
 self:stop();destroyPair(self.selected);self.selected={};self.selectedId=nil
 local item=Definitions.resolve(id)
 if item.Default or item.RigType~=self.rigType or not Definitions.isReady(item) then return end
 local generation=self.generation
 -- Asset loading is independent of accepted paddle input and never gates physics.
 task.spawn(function()
  local pair=self:loadPair(item)
  if self.destroyed or self.generation~=generation then destroyPair(pair);return end
  self.selected=pair
  self.selectedId=item.Id
  task.delay(self.config.AnimationLoadTimeout or 5,function()
   if self.destroyed or self.generation~=generation then return end
   if not pair.Left or not pair.Right or pair.Left.Length<=0 or pair.Right.Length<=0 then
    warn("Paddle animation pair not ready; using default",id)
    self:stop();destroyPair(pair);self.selected={};self.selectedId=nil
   end
  end)
 end)
end

function Playback:stop()
 self.strokeGeneration+=1
 if self.active then self.active:Stop(self.config.AnimationBlend);self.active=nil end
end

function Playback:stroke(side)
 if self.destroyed or (side~="Left" and side~="Right") then return false end
 local pair=self.selected
 local id=self.selectedId
 if not pair.Left or not pair.Right or pair.Left.Length<=0 or pair.Right.Length<=0 then pair=self.default;id=Definitions.DefaultId end
 local track=pair[side]
 if not track or track.Length<=0 then self:stop();return false end
 local item=Definitions.ById[id]
 local authored=Definitions.isReady(item) and item.RigType==self.rigType
 -- Keep approved clip timing independent of the physics input interval.
 local duration=authored and track.Length or self.config.StrokeDuration
 local previous=self.active
 if previous~=track or not track.IsPlaying then
  local phase=previous and previous.IsPlaying and previous.Length>0 and previous.TimePosition/previous.Length or 0
  if previous and previous~=track then previous:Stop(self.config.AnimationBlend) end
  track:Play(self.config.AnimationBlend,authored and 1 or self.config.AnimationWeight,track.Length/duration)
  track.TimePosition=phase*track.Length
  self.active=track
 end
 -- Repeated input renews motion without rewinding or adding tracks.
 self.strokeGeneration+=1
 local generation=self.strokeGeneration
 task.delay(duration,function()
  if not self.destroyed and self.strokeGeneration==generation then self:stop() end
 end)
 return true,authored and id or nil,duration
end

function Playback:destroy()
 if self.destroyed then return end
 self.destroyed=true;self.generation+=1;self:stop()
 destroyPair(self.selected);destroyPair(self.default)
 self.selected={};self.default={}
end
return Playback
