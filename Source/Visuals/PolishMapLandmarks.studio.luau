-- Edit-only dressing for one existing off-course landmark in each map.
assert(not game:GetService("RunService"):IsRunning(), "Edit mode required")
local V = Vector3.new
local function accent(anchor, name, size, offset, color, material, shape, rotation)
	local part = anchor:FindFirstChild(name) or Instance.new(shape == "Wedge" and "WedgePart" or "Part")
	part.Name = name
	if shape == "Ball" then part.Shape = Enum.PartType.Ball end
	part.Size = size
	part.CFrame = anchor.CFrame * CFrame.new(offset) * (rotation or CFrame.identity)
	part.Color = Color3.fromHex(color)
	part.Material = Enum.Material[material]
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = anchor
end

local themes = {
	TropicalIsland = {"PalmTrunk", function(p)
		for i, x in {-2, 1, 3} do
			accent(p, "Coconut" .. i, V(3,3.4,3), V(x,8+i%2,2-i%2*3), "78502D", "Wood", "Ball")
		end
	end},
	RapidCanyon = {"MesaCap", function(p)
		accent(p, "WeatheredPillar", V(10,15,15), V(-9,8,-12), "A95D3C", "Sandstone")
		accent(p, "PillarCap", V(15,4,20), V(-9,17,-12), "DEAB6A", "Sandstone")
	end},
	FrozenOcean = {"GlacierPeak", function(p)
		accent(p, "CrystalShard", V(8,24,12), V(-12,24,15), "85DFF8", "Glacier", "Wedge", CFrame.Angles(0,.2,-.22))
		accent(p, "CrystalTwin", V(6,16,8), V(-5,23,14), "D4FBFF", "Ice", "Wedge", CFrame.Angles(0,-.2,.26))
	end},
	FloodedCity = {"Roof", function(p)
		accent(p, "PumpHouse", V(14,8,18), V(-7,6,8), "596C76", "Metal")
		accent(p, "PumpAwning", V(17,1.6,21), V(-7,10,8), "83A2A6", "Metal")
	end},
	StormySea = {"SeaStack", function(p)
		accent(p, "BrokenSpire", V(10,21,13), V(-5,20,23), "495969", "Slate", "Wedge")
		accent(p, "MineralCrown", V(9,8,11), V(-5,28,25), "8B9BA5", "Rock", "Wedge")
	end},
	VolcanicIsland = {"Volcano", function(p)
		accent(p, "BasaltVent", V(13,10,10), V(13,34,20), "382D37", "Basalt")
		accent(p, "EmberMouth", V(8,.7,6), V(13,39.3,20), "FB8B38", "Neon")
	end},
	PirateBay = {"Mast", function(p)
		accent(p, "LookoutPlatform", V(14,2,12), V(0,17,0), "754831", "WoodPlanks")
		accent(p, "LookoutRim", V(14,3,1.2), V(0,19,5.4), "BB8957", "Wood")
	end},
	WildRiver = {"FallsCliff", function(p)
		accent(p, "OverhangingShelf", V(18,5,25), V(8,33,14), "647578", "Rock", "Wedge")
		accent(p, "MossShelf", V(16,1.5,10), V(8,35,21), "699362", "Grass")
	end},
	Sewer = {"TreatmentTank", function(p)
		accent(p, "BreatherHousing", V(7,9,7), V(0,31,0), "85948F", "CorrodedMetal")
		accent(p, "BreatherCap", V(12,2.5,12), V(0,36,0), "536468", "Metal")
	end},
	EgyptianOasis = {"SphinxHead", function(p)
		accent(p, "RoyalHeadband", V(27,3,25), V(0,8,0), "37838D", "SmoothPlastic")
		accent(p, "HeadbandTrim", V(27.3,.9,25.3), V(0,10,0), "EABC67", "Metal")
	end},
	HauntedMansion = {"ManorTower", function(p)
		for i, x in {-14,14} do
			accent(p, "TowerFinial" .. i, V(4,14,5), V(x,54,24), "423A51", "Slate", "Wedge")
		end
	end},
	LostOcean = {"Beacon", function(p)
		for i, x in {-9,9} do
			accent(p, "LanternMullion" .. i, V(1.2,14,1.2), V(x,0,9.7), "3D535B", "Metal")
		end
	end},
}

local horizontal = V(1, 0, 1)
local function distanceFromRoute(position, nodes)
	local closest = math.huge
	for i = 2, #nodes do
		local a, b = nodes[i-1].Position * horizontal, nodes[i].Position * horizontal
		local span = b-a
		local delta = position * horizontal-a
		local along = math.clamp(delta:Dot(span) / math.max(.001, span:Dot(span)), 0, 1)
		closest = math.min(closest, (delta - span*along).Magnitude)
	end
	return closest
end
local dressed = {}
for name, theme in themes do
	local map = game.ServerStorage.Maps[name]
	local nodes = map.RouteNodes:GetChildren()
	assert(#nodes >= 2, name .. " has no route")
	table.sort(nodes, function(a,b) return a.Name < b.Name end)
	local selected, best = nil, 0
	for _, p in map.Scenery:GetChildren() do
		if p:IsA("BasePart") and p.Name == theme[1] then
			local distance = distanceFromRoute(p.Position, nodes)
			if p:GetAttribute("DressedLandmark") and distance >= 80 then
				selected, best = p, distance
				break
			end
			if distance > best then selected, best = p, distance end
		end
	end
	assert(selected and best >= 80, name .. " needs a safe off-course landmark")
	theme[2](selected)
	selected:SetAttribute("DressedLandmark", true)
	dressed[name] = selected.Name
end
return dressed
