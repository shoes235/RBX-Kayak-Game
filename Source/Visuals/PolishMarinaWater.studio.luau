-- Run once in Studio Edit mode on the twelve-map place.
local maps = game.ServerStorage.Maps
-- Wave size, wave speed and reflectance. Water color stays with the authored theme.
local waterProfiles = {
    TropicalIsland = {0.14, 8, 0.21}, RapidCanyon = {0.23, 13, 0.14},
    FrozenOcean = {0.06, 5, 0.25}, FloodedCity = {0.09, 7, 0.19},
    PirateBay = {0.18, 10, 0.18}, StormySea = {0.36, 17, 0.12},
    VolcanicIsland = {0.17, 9, 0.13}, WildRiver = {0.21, 12, 0.15},
    Sewer = {0.045, 5, 0.10}, HauntedMansion = {0.055, 4, 0.16},
    EgyptianOasis = {0.08, 6, 0.20}, LostOcean = {0.30, 14, 0.20},
}
for name in waterProfiles do
    assert(maps:FindFirstChild(name) and maps[name]:FindFirstChild("WaterSettings"), name)
end
for name, profile in waterProfiles do
    local water = maps[name].WaterSettings
    water:SetAttribute("WaterWaveSize", profile[1])
    water:SetAttribute("WaterWaveSpeed", profile[2])
    water:SetAttribute("WaterReflectance", profile[3])
end

local marina = workspace.PaddleLobby:FindFirstChild("MarinaVisuals")
if not marina then return end
for _, part in marina:GetChildren() do
    if part.Name == "Flag" or part.Name == "ShadeSail" or part.Name == "ShopRoof" then
        part.Material = Enum.Material.Fabric
    elseif part.Name == "FlagPole" or part.Name == "ShopPost" then
        part.Material = Enum.Material.Metal
    elseif part.Name == "HarborWater" then
        part.Color = Color3.fromRGB(35, 151, 169)
        part.Reflectance = 0.08
    end
end
