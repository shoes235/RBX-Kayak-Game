# Print a Luau Edit-mode installer. Only exact, reviewed source fragments are replaced.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$baseline = '8e9a9c3'
function Read-Current($name) {
    return [IO.File]::ReadAllText((Join-Path $root "Source/$name.luau")).Replace("`r", '').Trim()
}
function Read-Baseline($name) {
    $lines = git -C $root show "${baseline}:Source/$name.luau"
    if ($LASTEXITCODE -ne 0) { throw "Missing handling baseline: $name" }
    return ($lines -join "`n").Trim()
}
function LuaString([string]$s) {
    if ($s.Contains(']====]')) { throw 'Unexpected Lua delimiter' }
    return '[====[' + $s + ']====]'
}
function StrokeSection([string]$s) {
    $a = $s.IndexOf('function Kayak:stroke(')
    $b = $s.IndexOf('function Kayak:update()', $a)
    if ($a -lt 0 -or $b -lt $a) { throw 'Stroke method missing' }
    return $s.Substring($a, $b - $a).TrimEnd()
}
$code = [Collections.Generic.List[string]]::new()
$code.Add(@'
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local shared = game.ReplicatedStorage.PaddlePanic
local server = game.ServerScriptService
local client = game.StarterPlayer.StarterPlayerScripts
local pending = {}
local function patch(object, old, new)
    local s = pending[object] or object.Source:gsub("\r","")
    if s:find(new, 1, true) then return end
    local a,b = s:find(old, 1, true)
    assert(a and not s:find(old, b+1, true), "Unrecognized handling revision: "..object:GetFullName())
    pending[object] = s:sub(1,a-1)..new..s:sub(b+1)
end
'@)
function Add-Patch($target, $old, $new) {
    $code.Add("patch($target, $(LuaString $old), $(LuaString $new))")
}
foreach ($name in 'KayakConfig','CoopConfig') {
    Add-Patch "shared.$name" (Read-Baseline $name) (Read-Current $name)
}
foreach ($field in 'RagdollDuration','RecoveryDistance','RecoveryDelay') {
    $pattern = '(?m)^ ' + $field + ' = [^\n]+'
    Add-Patch 'shared.PhysicsConfig' ([regex]::Match((Read-Baseline 'PhysicsConfig'), $pattern).Value) ([regex]::Match((Read-Current 'PhysicsConfig'), $pattern).Value)
}
$import = 'local Coop = require(script.Parent.PaddleCoop)'
Add-Patch 'server.PaddleServer' $import ($import + "`nlocal Drive = require(script.Parent.PaddleDrive)")
Add-Patch 'server.PaddleServer' (StrokeSection (Read-Baseline 'PaddleServer')) (StrokeSection (Read-Current 'PaddleServer'))
$oldCall = " physics:paddled(player)`n kayak:stroke(player,side,now)`nend)"
# Include the preceding route guard to distinguish the call from its own old substring.
$guard = ' if physics:occupied(kayak)==2 and ((slot==1 and side~="Left") or (slot==2 and side~="Right")) then return end'
Add-Patch 'server.PaddleServer' ($guard + "`n" + $oldCall) ($guard + "`n kayak:stroke(player,side,now)`nend)")
Add-Patch 'server.PaddlePhysics' ' if now()<r.recoverAt or r.humanoid.Health<=0 then return end' (" if r.humanoid.Health<=0 then return end`n if not immediate and r.recoverAt and now()<r.recoverAt then return end")
Add-Patch 'client.PaddleClient' '  pending[side] = os.clock() + config.PaddleChordWindow' '  pending[side] = pending[side] or os.clock() + config.PaddleChordWindow'
$code.Add('local source = ' + (LuaString (Read-Current 'PaddleDrive')))
$code.Add(@'
local drive = server:FindFirstChild("PaddleDrive")
if drive then
    assert(drive:IsA("ModuleScript") and drive.Source:gsub("\r","") == source, "Unexpected existing PaddleDrive")
else
    drive = Instance.new("ModuleScript")
    drive.Name, drive.Source, drive.Parent = "PaddleDrive", source, server
end
local changed = 0
for object, s in pending do object.Source = s; changed += 1 end
return {updated = changed, drive = drive:GetFullName()}
'@)
$code -join "`n"
