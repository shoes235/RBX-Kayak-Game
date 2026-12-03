assert(not game:GetService("RunService"):IsRunning(), "Stop Play first")
local scriptObject = game.StarterPlayer.StarterPlayerScripts.UIVisualMotion
local src = scriptObject.Source
local binding = 'local SoundService=game:GetService("SoundService")'
local use = 'local buttonClickSound=SoundService:FindFirstChild("ButtonClickSound")'
local first,last = src:find(use,1,true)
assert(first and not src:find(use,last+1,true), "Unexpected button click lookup")
if not src:sub(1,first-1):find(binding,1,true) then
 scriptObject.Source = src:sub(1,first-1)..binding.."\n"..src:sub(first)
end
return "UIVisualMotion click sound service bound"
