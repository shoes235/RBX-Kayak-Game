[CmdletBinding(DefaultParameterSetName='Map')]
param(
    [Parameter(Mandatory, ParameterSetName='Map')]
    [ValidateSet('WildRiver','RapidCanyon','TropicalIsland','PirateBay','FrozenOcean','LostOcean',
        'StormySea','FloodedCity','VolcanicIsland','Sewer','HauntedMansion','EgyptianOasis')]
    [string] $MapId,
    [Parameter(Mandatory, ParameterSetName='Runtime')]
    [switch] $RuntimeOnly
)

$ErrorActionPreference='Stop'
function Read-Tool([string] $Name) {
    [IO.File]::ReadAllText((Join-Path $PSScriptRoot ($Name+'.studio.luau')))
}
$chunks=[Collections.Generic.List[string]]::new()
$chunks.Add('assert(not game:GetService("RunService"):IsRunning(),"Edit mode required")')
if ($RuntimeOnly) {
    foreach ($name in 'InstallMapClientFog','InstallMapColorGrade','InstallMapWarningBinding','InstallMapIntroPhotos','InstallMapBackdropMask') {
        $chunks.Add("do local install=function()`n"+(Read-Tool $name)+"`nend; install() end")
    }
} else {
    $chunks.Add('local map=assert(game.ServerStorage.Maps:FindFirstChild("'+$MapId+'"))')
    foreach ($name in 'MapScenery','MapWaterArt','MapObstacleArt','MapCourseVistas','MapSkyline','MapHorizon','MapRouteSigns','MapAmbientEffects') {
        $chunks.Add("do local build=(function()`n"+(Read-Tool $name)+"`nend)(); build(map) end")
    }
    if ($MapId -eq 'LostOcean') {
        $obj=[IO.File]::ReadAllText((Join-Path $PSScriptRoot '../Assets/MapGeometry/SeaArch.obj'))
        $chunks.Add("do local build=(function()`n"+(Read-Tool 'InstallSeaArch')+"`nend)(); build(map,[====["+$obj+"]====]) end")
    }
}
$chunks -join [Environment]::NewLine
