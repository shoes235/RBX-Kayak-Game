-- Stable product IDs in row-major order in the published four-column atlas.
local art = {}
local function atlas(image, columns, tile, ids)
	for index, id in ids do
		assert(not art[id], "Duplicate product image: " .. id)
		local cell = index - 1
		art[id] = {
			Image = "rbxassetid://" .. image,
			Offset = Vector2.new(cell % columns, math.floor(cell / columns)) * tile,
			Size = Vector2.new(tile, tile),
		}
	end
end
atlas("138157075605614", 4, 256, {
	"KAYAK_BANANA", "KAYAK_BATHTUB", "KAYAK_HOTDOG", "KAYAK_TOILET",
	"KAYAK_CARDBOARD", "KAYAK_CROCODILE", "KAYAK_WATERMELON", "KAYAK_COFFIN",
	"KAYAK_SUSHI", "KAYAK_SLIPPER", "KAYAK_SHOPPING_CART", "KAYAK_BREAD",
	"KAYAK_BANANA_GOLD", "KAYAK_UFO",
})
atlas("88065896323654", 4, 256, {
	"kayak_classic", "kayak_racing", "kayak_log", "kayak_duck",
	"kayak_ghost", "kayak_pirate", "paddle_default", "paddle_glow",
	"paddle_gold", "paddle_banana",
})
atlas("92763214770091", 4, 256, {
	"PA_001", "PA_002", "PA_003", "PA_004",
	"PA_005", "PA_006", "PA_007", "PA_008",
	"PA_009", "PA_010", "victory_cheer",
})
atlas("131032751527295", 2, 256, {
	"trail_blue", "trail_rainbow", "aura_mint", "aura_gold",
})
atlas("95626243386986", 4, 256, {
	"effect_bubbles", "effect_rainbow", "effect_ghost",
})
atlas("77812441788489", 1, 256, {"title_conqueror"})
atlas("83589636422357", 4, 256, {
	"VE_001", "VE_002", "VE_003", "VE_004",
	"VE_005", "VE_006", "VE_007", "VE_008",
	"VE_009", "VE_010", "VE_011", "VE_012",
	"VE_013", "VE_014", "VE_015", "VE_016",
})
atlas("70901473628792", 4, 256, {
	"VE_017", "VE_018", "VE_019", "VE_020",
	"VE_021", "VE_022", "VE_023", "VE_024",
	"VE_025", "VE_026", "VE_027", "VE_028",
	"VE_D001", "VE_D002", "VE_D003", "VE_D004",
})
atlas("86482421746726", 4, 256, {"VE_D005", "VE_D006", "VE_D007", "VE_D008"})
atlas("77607795108927", 4, 256, {"victory_trophy", "victory_confetti"})
atlas("97550711346113", 4, 256, {"kayak_toaster", "paddle_spatula"})
return art
