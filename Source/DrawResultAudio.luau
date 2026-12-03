-- One result phrase per newly displayed award. All channels follow lobby race-effect volume.
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local bank = "rbxassetid://73564587774488"

-- Chime segments from the project's RaceItemCues.wav bank (seconds, length, pitch).
local phrases = {
 Common = {start=15, length=.24, pitch=.86},
 Uncommon = {start=15, length=.38, pitch=1.08},
 Rare = {start=16, length=.56, pitch=1.03},
 Epic = {start=20, length=.70, pitch=1.12},
 Legendary = {start=29, length=.54, pitch=1.20},
}
local legendaryAccent = {start=20, length=.72, pitch=1.34}
local DrawResultAudio = {}
DrawResultAudio.__index = DrawResultAudio

local function channel(group,name,id,volume)
 local sound=Instance.new("Sound")
 sound.Name=name
 sound.SoundId=id
 sound.Volume=volume
 sound.SoundGroup=group
 sound.Parent=group
 return sound
end

local function note(sound,phrase)
 sound.PlaybackRegionsEnabled=true
 sound.PlaybackRegion=NumberRange.new(phrase.start,phrase.start+phrase.length)
 sound.PlaybackSpeed=phrase.pitch
 sound.TimePosition=phrase.start
 sound:Play()
end

function DrawResultAudio.new()
 local group=SoundService:WaitForChild("RaceEffects")
 local source=SoundService:WaitForChild("ButtonClickSound")
 local self=setmetatable({
  source=source,
  click=channel(group,"DrawConfirm",source.SoundId,source.Volume),
  reward=channel(group,"DrawAcquired",bank,.35),
  accent=channel(group,"DrawLegendaryAccent",bank,.24),
 },DrawResultAudio)
 task.spawn(function() ContentProvider:PreloadAsync({self.click,self.reward}) end)
 return self
end

function DrawResultAudio:confirm()
 self.click:Stop()
 self.click.Volume=self.source.Volume
 self.click.PlaybackSpeed=self.source.PlaybackSpeed
 self.click:Play()
end

function DrawResultAudio:stop()
 if self.pending then
  task.cancel(self.pending)
  self.pending=nil
 end
 self.click:Stop()
 self.reward:Stop()
 self.accent:Stop()
end

function DrawResultAudio:play(rarity)
 self:stop()
 local phrase=phrases[rarity]
 if not phrase then return end
 note(self.reward,phrase)
 if rarity=="Legendary" then
  self.pending=task.delay(.29,function()
   self.pending=nil
   note(self.accent,legendaryAccent)
  end)
 end
end

function DrawResultAudio:destroy()
 self:stop()
 self.click:Destroy()
 self.reward:Destroy()
 self.accent:Destroy()
end

return DrawResultAudio
