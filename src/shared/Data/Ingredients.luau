--!strict
-- Every ingredient in the game. Adding one here needs no code changes.
-- flavor: 0..10 intensities. thickness: relative size of a whole piece (core heat-up scales with thickness^2).
-- cookModel "Temp": doneness follows the max core temperature reached (proteins: denaturation is irreversible).
-- cookModel "Dose": doneness follows thermal dose (degree-seconds above 70C / 10) - plants soften over time.
-- pinchesPerUnit: buying one unit gives this many pinches (seasonings, fats, milk); they never sit in the pantry.

export type Def = {
	id: string,
	name: string,
	category: string,
	tier: number,
	value: number,
	weight: number,
	flavor: { [string]: number },
	moisture: number,
	toughness: number,
	protein: boolean,
	needsWash: boolean,
	needsGut: boolean?,
	thickness: number,
	cookModel: string, -- "Temp" | "Dose"
	doneness: { rare: number, medium: number, done: number, over: number },
	burnRate: number?,
	pinchesPerUnit: number?,
	pinchFlavor: { [string]: number }?,
	fat: boolean?,
	smokePoint: number?,
	liquid: boolean?,
	volatile: boolean?,
	smokeFlavor: { [string]: number }?,
	butcherInto: { { id: string, count: number } }?,
	marketPrice: number?,
	cart: boolean?,
}

local MEAT = { rare = 52, medium = 60, done = 70, over = 80 }
local GAME = { rare = 55, medium = 63, done = 72, over = 82 }
local FISH = { rare = 45, medium = 52, done = 60, over = 70 }
local EGG = { rare = 60, medium = 65, done = 72, over = 85 }
local PLANT = { rare = 60, medium = 160, done = 300, over = 650 }
local LEAF = { rare = 10, medium = 30, done = 70, over = 200 }
local NONE = { rare = 1e9, medium = 1e9, done = 1e9, over = 1e9 }

local list: { Def } = {
	-- ===== Market staples (pinch resources) =====
	{ id = "salt", name = "Salt", category = "Seasoning", tier = 0, value = 2, weight = 0.1, flavor = {}, moisture = 0, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 20, pinchFlavor = { salty = 4 }, marketPrice = 4 },
	{ id = "sugar", name = "Sugar", category = "Sweetener", tier = 0, value = 2, weight = 0.1, flavor = {}, moisture = 0, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 20, pinchFlavor = { sweet = 4 }, marketPrice = 5 },
	{ id = "vinegar", name = "Vinegar", category = "Acid", tier = 0, value = 2, weight = 0.2, flavor = {}, moisture = 1, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 15, pinchFlavor = { sour = 4, aroma = 0.5 }, volatile = true, marketPrice = 5 },
	{ id = "pepper", name = "Black Pepper", category = "Seasoning", tier = 0, value = 3, weight = 0.1, flavor = {}, moisture = 0, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 20, pinchFlavor = { heat = 2.5, aroma = 1.5 }, marketPrice = 6 },
	{ id = "oil", name = "Cooking Oil", category = "Fat", tier = 0, value = 3, weight = 0.5, flavor = {}, moisture = 0, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 10, pinchFlavor = { fat = 2.5 }, fat = true, smokePoint = 205, marketPrice = 6 },
	{ id = "butter", name = "Butter", category = "Fat", tier = 0, value = 4, weight = 0.25, flavor = {}, moisture = 0, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 8, pinchFlavor = { fat = 3.5, sweet = 0.5, aroma = 1 }, fat = true, smokePoint = 150, marketPrice = 8 },
	{ id = "milk", name = "Milk", category = "Dairy", tier = 0, value = 3, weight = 1, flavor = { sweet = 1.5, fat = 3, umami = 0.5 }, moisture = 1, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 2, liquid = true, marketPrice = 6 },
	{ id = "water", name = "Water", category = "Liquid", tier = 0, value = 0, weight = 1, flavor = {}, moisture = 1, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE, liquid = true },
	-- Pantry staples
	{ id = "flour", name = "Flour", category = "Grain", tier = 0, value = 2, weight = 0.5, flavor = { sweet = 0.5 }, moisture = 0.1, toughness = 0, protein = false, needsWash = false, thickness = 0.2, cookModel = "Dose", doneness = PLANT, marketPrice = 4 },
	{ id = "egg", name = "Egg", category = "Egg", tier = 0, value = 3, weight = 0.06, flavor = { umami = 2.5, fat = 3, salty = 0.5 }, moisture = 0.75, toughness = 0, protein = true, needsWash = false, thickness = 0.25, cookModel = "Temp", doneness = EGG, marketPrice = 5 },
	-- Farmer's cart (convenient but pricier than foraging)
	{ id = "onion", name = "Onion", category = "Allium", tier = 1, value = 3, weight = 0.15, flavor = { sweet = 3, aroma = 3, heat = 1, umami = 1 }, moisture = 0.85, toughness = 0.1, protein = false, needsWash = true, thickness = 0.4, cookModel = "Dose", doneness = PLANT, marketPrice = 6, cart = true },
	{ id = "carrot", name = "Carrot", category = "Root", tier = 1, value = 3, weight = 0.12, flavor = { sweet = 4, aroma = 1, umami = 0.5 }, moisture = 0.85, toughness = 0.2, protein = false, needsWash = true, thickness = 0.35, cookModel = "Dose", doneness = PLANT, marketPrice = 6, cart = true },
	{ id = "potato", name = "Potato", category = "Root", tier = 1, value = 3, weight = 0.2, flavor = { sweet = 1, umami = 1, fat = 0.5 }, moisture = 0.8, toughness = 0.2, protein = false, needsWash = true, thickness = 0.5, cookModel = "Dose", doneness = PLANT, marketPrice = 6, cart = true },
	{ id = "apple", name = "Red Apple", category = "Fruit", tier = 1, value = 3, weight = 0.15, flavor = { sweet = 5, sour = 3, aroma = 2 }, moisture = 0.85, toughness = 0.1, protein = false, needsWash = true, thickness = 0.4, cookModel = "Dose", doneness = PLANT, marketPrice = 6, cart = true },
	-- ===== Meadow Edge (T1) =====
	{ id = "thyme", name = "Meadow Thyme", category = "Herb", tier = 1, value = 4, weight = 0.02, flavor = { aroma = 7, bitter = 1 }, moisture = 0.6, toughness = 0, protein = false, needsWash = true, thickness = 0.05, cookModel = "Dose", doneness = LEAF, volatile = true },
	{ id = "wild_garlic", name = "Wild Garlic", category = "Allium", tier = 1, value = 5, weight = 0.03, flavor = { aroma = 7, heat = 2, umami = 2, sweet = 1 }, moisture = 0.7, toughness = 0, protein = false, needsWash = true, thickness = 0.1, cookModel = "Dose", doneness = LEAF, burnRate = 3.5 },
	{ id = "bramble_berry", name = "Bramble Berry", category = "Fruit", tier = 1, value = 4, weight = 0.05, flavor = { sweet = 5, sour = 5, aroma = 3 }, moisture = 0.9, toughness = 0, protein = false, needsWash = true, thickness = 0.1, cookModel = "Dose", doneness = LEAF },
	{ id = "rabbit", name = "Whole Rabbit", category = "Carcass", tier = 1, value = 10, weight = 1.5, flavor = { umami = 4, fat = 1 }, moisture = 0.7, toughness = 0.4, protein = true, needsWash = false, thickness = 1, cookModel = "Temp", doneness = GAME, butcherInto = { { id = "rabbit_loin", count = 2 }, { id = "rabbit_leg", count = 2 } }, marketPrice = 22, cart = true },
	{ id = "rabbit_loin", name = "Rabbit Loin", category = "Meat", tier = 1, value = 6, weight = 0.25, flavor = { umami = 5, fat = 1.5, sweet = 0.5 }, moisture = 0.72, toughness = 0.15, protein = true, needsWash = false, thickness = 0.45, cookModel = "Temp", doneness = GAME },
	{ id = "rabbit_leg", name = "Rabbit Leg", category = "Meat", tier = 1, value = 4, weight = 0.3, flavor = { umami = 5, fat = 2 }, moisture = 0.7, toughness = 0.65, protein = true, needsWash = false, thickness = 0.55, cookModel = "Temp", doneness = GAME },
	{ id = "apple_wood", name = "Apple Wood", category = "Wood", tier = 1, value = 2, weight = 1, flavor = {}, moisture = 0.2, toughness = 1, protein = false, needsWash = false, thickness = 1, cookModel = "Dose", doneness = NONE, smokeFlavor = { sweet = 0.6, aroma = 1.2 } },
	{ id = "slime_gel", name = "Slime Gel", category = "Sweetener", tier = 1, value = 3, weight = 0.1, flavor = { sweet = 4, sour = 1 }, moisture = 0.95, toughness = 0, protein = false, needsWash = true, thickness = 0.1, cookModel = "Dose", doneness = LEAF },
	{ id = "sorrel", name = "Sheep Sorrel", category = "Herb", tier = 1, value = 4, weight = 0.02, flavor = { sour = 4, aroma = 3, bitter = 0.5 }, moisture = 0.7, toughness = 0, protein = false, needsWash = true, thickness = 0.05, cookModel = "Dose", doneness = LEAF, volatile = true },
	{ id = "elderflower", name = "Elderflower", category = "Herb", tier = 1, value = 5, weight = 0.02, flavor = { sweet = 2, aroma = 6 }, moisture = 0.6, toughness = 0, protein = false, needsWash = true, thickness = 0.05, cookModel = "Dose", doneness = LEAF, volatile = true },
	{ id = "wild_parsnip", name = "Wild Parsnip", category = "Root", tier = 1, value = 4, weight = 0.15, flavor = { sweet = 3.5, aroma = 1.5, umami = 0.5 }, moisture = 0.8, toughness = 0.25, protein = false, needsWash = true, thickness = 0.4, cookModel = "Dose", doneness = PLANT },
	{ id = "hazelnut", name = "Hazelnut", category = "Nut", tier = 1, value = 5, weight = 0.03, flavor = { fat = 5, sweet = 1.5, umami = 1.5, aroma = 2 }, moisture = 0.05, toughness = 0.1, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = LEAF },
	{ id = "wood_pigeon", name = "Wood Pigeon Breast", category = "Meat", tier = 1, value = 7, weight = 0.2, flavor = { umami = 6, fat = 1, bitter = 0.3 }, moisture = 0.72, toughness = 0.15, protein = true, needsWash = false, thickness = 0.4, cookModel = "Temp", doneness = GAME },
	-- ===== Whisperwood (T2) =====
	{ id = "chanterelle", name = "Chanterelle", category = "Fungi", tier = 2, value = 8, weight = 0.05, flavor = { umami = 6, aroma = 4, sweet = 0.5 }, moisture = 0.9, toughness = 0.1, protein = false, needsWash = true, thickness = 0.15, cookModel = "Dose", doneness = LEAF },
	{ id = "honey", name = "Wild Honey", category = "Sweetener", tier = 2, value = 9, weight = 0.3, flavor = { sweet = 8, aroma = 3 }, moisture = 0.2, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE, burnRate = 2 },
	{ id = "oak_wood", name = "Oak Wood", category = "Wood", tier = 2, value = 3, weight = 1, flavor = {}, moisture = 0.2, toughness = 1, protein = false, needsWash = false, thickness = 1, cookModel = "Dose", doneness = NONE, smokeFlavor = { aroma = 1.4, bitter = 0.3, umami = 0.4 } },
	{ id = "deer", name = "Whole Deer", category = "Carcass", tier = 2, value = 30, weight = 8, flavor = { umami = 6 }, moisture = 0.7, toughness = 0.5, protein = true, needsWash = false, thickness = 1, cookModel = "Temp", doneness = MEAT, butcherInto = { { id = "venison_loin", count = 2 }, { id = "venison_shank", count = 2 } } },
	{ id = "venison_loin", name = "Venison Loin", category = "Meat", tier = 2, value = 14, weight = 0.5, flavor = { umami = 7, fat = 1.5, bitter = 0.3 }, moisture = 0.72, toughness = 0.2, protein = true, needsWash = false, thickness = 0.5, cookModel = "Temp", doneness = MEAT },
	{ id = "venison_shank", name = "Venison Shank", category = "Meat", tier = 2, value = 9, weight = 0.6, flavor = { umami = 7, fat = 2 }, moisture = 0.7, toughness = 0.8, protein = true, needsWash = false, thickness = 0.6, cookModel = "Temp", doneness = MEAT },
	{ id = "pheasant", name = "Whole Pheasant", category = "Carcass", tier = 2, value = 18, weight = 1.2, flavor = { umami = 5, fat = 2 }, moisture = 0.7, toughness = 0.4, protein = true, needsWash = false, thickness = 1, cookModel = "Temp", doneness = GAME, butcherInto = { { id = "pheasant_breast", count = 2 }, { id = "pheasant_leg", count = 2 } } },
	{ id = "pheasant_breast", name = "Pheasant Breast", category = "Meat", tier = 2, value = 9, weight = 0.25, flavor = { umami = 6, fat = 1.5, sweet = 0.5 }, moisture = 0.72, toughness = 0.15, protein = true, needsWash = false, thickness = 0.45, cookModel = "Temp", doneness = GAME },
	{ id = "pheasant_leg", name = "Pheasant Leg", category = "Meat", tier = 2, value = 6, weight = 0.25, flavor = { umami = 6, fat = 2.5 }, moisture = 0.7, toughness = 0.6, protein = true, needsWash = false, thickness = 0.5, cookModel = "Temp", doneness = GAME },
	{ id = "pheasant_egg", name = "Pheasant Egg", category = "Egg", tier = 2, value = 5, weight = 0.04, flavor = { umami = 3, fat = 3.5, salty = 0.5 }, moisture = 0.75, toughness = 0, protein = true, needsWash = false, thickness = 0.2, cookModel = "Temp", doneness = EGG },
	{ id = "cep", name = "Cep Mushroom", category = "Fungi", tier = 2, value = 9, weight = 0.08, flavor = { umami = 7, aroma = 4, fat = 0.5 }, moisture = 0.88, toughness = 0.1, protein = false, needsWash = true, thickness = 0.2, cookModel = "Dose", doneness = LEAF },
	{ id = "sloe", name = "Sloe Berry", category = "Fruit", tier = 2, value = 5, weight = 0.05, flavor = { sour = 6, bitter = 1.5, sweet = 2, aroma = 2 }, moisture = 0.85, toughness = 0, protein = false, needsWash = true, thickness = 0.1, cookModel = "Dose", doneness = LEAF },
	-- ===== Riverbend (T2) =====
	{ id = "trout", name = "River Trout", category = "Fish", tier = 2, value = 10, weight = 0.5, flavor = { umami = 5, fat = 3, salty = 1 }, moisture = 0.78, toughness = 0.05, protein = true, needsWash = true, needsGut = true, thickness = 0.35, cookModel = "Temp", doneness = FISH },
	{ id = "crayfish", name = "Crayfish", category = "Shellfish", tier = 2, value = 9, weight = 0.1, flavor = { umami = 6, sweet = 2, salty = 1.5 }, moisture = 0.8, toughness = 0.1, protein = true, needsWash = true, thickness = 0.2, cookModel = "Temp", doneness = FISH },
	{ id = "watercress", name = "Watercress", category = "Herb", tier = 2, value = 5, weight = 0.05, flavor = { bitter = 2, heat = 2, aroma = 4 }, moisture = 0.93, toughness = 0, protein = false, needsWash = true, thickness = 0.05, cookModel = "Dose", doneness = LEAF, volatile = true },
	{ id = "river_crab", name = "River Crab", category = "Shellfish", tier = 2, value = 11, weight = 0.4, flavor = { umami = 6, sweet = 2.5, salty = 2 }, moisture = 0.8, toughness = 0.1, protein = true, needsWash = true, thickness = 0.3, cookModel = "Temp", doneness = FISH },
	{ id = "river_perch", name = "River Perch", category = "Fish", tier = 2, value = 8, weight = 0.4, flavor = { umami = 5, fat = 2, salty = 1, sweet = 0.5 }, moisture = 0.78, toughness = 0.05, protein = true, needsWash = true, needsGut = true, thickness = 0.3, cookModel = "Temp", doneness = FISH },
	{ id = "wild_mint", name = "Water Mint", category = "Herb", tier = 2, value = 5, weight = 0.02, flavor = { aroma = 8, sweet = 0.5 }, moisture = 0.7, toughness = 0, protein = false, needsWash = true, thickness = 0.05, cookModel = "Dose", doneness = LEAF, volatile = true },
	-- ===== Old Grove (T3) =====
	{ id = "truffle", name = "Black Truffle", category = "Fungi", tier = 3, value = 40, weight = 0.05, flavor = { umami = 8, aroma = 9, bitter = 0.5 }, moisture = 0.75, toughness = 0.1, protein = false, needsWash = true, thickness = 0.1, cookModel = "Dose", doneness = LEAF, volatile = true },
	{ id = "golden_boar", name = "Golden Boar", category = "Carcass", tier = 3, value = 80, weight = 12, flavor = { umami = 7, fat = 4 }, moisture = 0.68, toughness = 0.5, protein = true, needsWash = false, thickness = 1, cookModel = "Temp", doneness = MEAT, butcherInto = { { id = "boar_chop", count = 2 }, { id = "boar_belly", count = 2 } } },
	{ id = "boar_chop", name = "Golden Boar Chop", category = "Meat", tier = 3, value = 30, weight = 0.5, flavor = { umami = 7, fat = 4, sweet = 1 }, moisture = 0.68, toughness = 0.25, protein = true, needsWash = false, thickness = 0.5, cookModel = "Temp", doneness = MEAT },
	{ id = "boar_belly", name = "Golden Boar Belly", category = "Meat", tier = 3, value = 24, weight = 0.6, flavor = { umami = 6, fat = 7, sweet = 1 }, moisture = 0.6, toughness = 0.75, protein = true, needsWash = false, thickness = 0.6, cookModel = "Temp", doneness = MEAT },
	{ id = "lake_eel", name = "Black Lake Eel", category = "Fish", tier = 3, value = 32, weight = 0.8, flavor = { umami = 7, fat = 6, sweet = 1 }, moisture = 0.7, toughness = 0.3, protein = true, needsWash = true, needsGut = true, thickness = 0.4, cookModel = "Temp", doneness = FISH },
	{ id = "moonleaf", name = "Moonleaf", category = "Herb", tier = 3, value = 28, weight = 0.02, flavor = { aroma = 9, sweet = 1.5, bitter = 0.5 }, moisture = 0.6, toughness = 0, protein = false, needsWash = true, thickness = 0.05, cookModel = "Dose", doneness = LEAF, volatile = true },
	{ id = "ironbark", name = "Ironbark Wood", category = "Wood", tier = 3, value = 6, weight = 1, flavor = {}, moisture = 0.2, toughness = 1, protein = false, needsWash = false, thickness = 1, cookModel = "Dose", doneness = NONE, smokeFlavor = { aroma = 1.8, umami = 0.8, sweet = 0.3 } },
	{ id = "wisp_nectar", name = "Wisp Nectar", category = "Sweetener", tier = 3, value = 22, weight = 0.2, flavor = { sweet = 6, aroma = 5 }, moisture = 0.3, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE },
	{ id = "bear_haunch", name = "Mossback Haunch", category = "Meat", tier = 3, value = 26, weight = 1, flavor = { umami = 7, fat = 4 }, moisture = 0.68, toughness = 0.7, protein = true, needsWash = false, thickness = 0.7, cookModel = "Temp", doneness = MEAT },
	{ id = "thornback_haunch", name = "Thornback Haunch", category = "Meat", tier = 2, value = 14, weight = 0.6, flavor = { umami = 6, fat = 3, sweet = 0.5 }, moisture = 0.68, toughness = 0.6, protein = true, needsWash = false, thickness = 0.6, cookModel = "Temp", doneness = MEAT },
	{ id = "terrapin_egg", name = "Terrapin Egg", category = "Egg", tier = 2, value = 6, weight = 0.05, flavor = { umami = 4, fat = 3, salty = 1 }, moisture = 0.75, toughness = 0, protein = true, needsWash = false, thickness = 0.2, cookModel = "Temp", doneness = EGG },
	{ id = "royal_jelly", name = "Royal Jelly", category = "Sweetener", tier = 3, value = 30, weight = 0.2, flavor = { sweet = 7, fat = 2, aroma = 4, umami = 1 }, moisture = 0.3, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE, burnRate = 2 },
	{ id = "king_crab_claw", name = "King Crab Claw", category = "Shellfish", tier = 3, value = 34, weight = 0.5, flavor = { umami = 7, sweet = 3.5, salty = 2 }, moisture = 0.8, toughness = 0.1, protein = true, needsWash = true, thickness = 0.3, cookModel = "Temp", doneness = FISH },
	{ id = "pike_roe", name = "Razorfin Roe", category = "Egg", tier = 3, value = 28, weight = 0.05, flavor = { salty = 3, umami = 6, fat = 2 }, moisture = 0.75, toughness = 0, protein = true, needsWash = true, thickness = 0.1, cookModel = "Temp", doneness = EGG },
	{ id = "troll_haunch", name = "Troll Haunch", category = "Meat", tier = 3, value = 32, weight = 1, flavor = { umami = 7, fat = 3 }, moisture = 0.65, toughness = 0.85, protein = true, needsWash = false, thickness = 0.7, cookModel = "Temp", doneness = MEAT },
	{ id = "briar_syrup", name = "Briar Syrup", category = "Sweetener", tier = 3, value = 24, weight = 0.2, flavor = { sweet = 8, sour = 3, aroma = 4 }, moisture = 0.3, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE },
	{ id = "hollowhorn_loin", name = "Spirit Venison Loin", category = "Meat", tier = 3, value = 60, weight = 0.5, flavor = { umami = 8, fat = 2, aroma = 2 }, moisture = 0.72, toughness = 0.15, protein = true, needsWash = false, thickness = 0.5, cookModel = "Temp", doneness = MEAT },
	{ id = "snapjaw_meat", name = "Snapjaw Meat", category = "Meat", tier = 3, value = 55, weight = 0.8, flavor = { umami = 8, fat = 3 }, moisture = 0.68, toughness = 0.7, protein = true, needsWash = false, thickness = 0.6, cookModel = "Temp", doneness = MEAT },
	{ id = "titan_egg", name = "Titan Egg", category = "Egg", tier = 3, value = 45, weight = 0.3, flavor = { umami = 5, fat = 5, salty = 0.5 }, moisture = 0.75, toughness = 0, protein = true, needsWash = false, thickness = 0.4, cookModel = "Temp", doneness = EGG },
	{ id = "elder_sap", name = "Elder Sap", category = "Sweetener", tier = 3, value = 50, weight = 0.2, flavor = { sweet = 6, aroma = 6, umami = 1 }, moisture = 0.4, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE },
	{ id = "orc_grog", name = "Orc Grog", category = "Liquid", tier = 3, value = 30, weight = 1, flavor = { heat = 3, aroma = 4, sweet = 2, umami = 1 }, moisture = 1, toughness = 0, protein = false, needsWash = false, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 2, liquid = true },
}

local byId: { [string]: Def } = {}
for _, d in list do
	assert(not byId[d.id], "duplicate ingredient " .. d.id)
	byId[d.id] = d
end

return { list = list, byId = byId }
