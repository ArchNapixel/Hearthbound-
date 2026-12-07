--!strict
-- Hidden dish archetypes. A plate is matched against these by structure (components +
-- cooking methods), doneness and flavor. Nothing here is shown to players until discovered.
-- component.category OR component.ingredient must match; method is the dominant cooking method.
-- Pot dishes count the pot liquid as a component (category of the liquid: "Liquid" or "Dairy").

export type Req = {
	category: string?,
	ingredient: string?,
	method: string,
	doneness: string?,
	crust: number?,
	optional: boolean?,
}

export type Dish = {
	id: string,
	name: string,
	tier: number,
	rusticName: string,
	components: { Req },
	flavor: { [string]: number },
	serveTemp: number,
	basePrice: number,
	hints: { string },
	restorative: boolean?, -- soups and stews: feeding one to an injured adventurer shortens recovery (grade-based)
}

local list: { Dish } = {
	-- ================= Tier 1 =================
	{
		id = "seared_rabbit", name = "Seared Rabbit Loin", tier = 1, rusticName = "Pan-Burnt Rabbit",
		components = { { ingredient = "rabbit_loin", method = "Sear", doneness = "Medium", crust = 0.8 } },
		flavor = { salty = 4, umami = 5, fat = 3, aroma = 3 }, serveTemp = 60, basePrice = 30,
		hints = { "Rabbit loin loves a screaming hot pan.", "Pull it while the middle is still blushing pink.", "Butter to finish." },
	},
	{
		id = "root_stew", name = "Hearty Root Stew", tier = 1, rusticName = "Watery Root Soup",
		restorative = true,
		components = {
			{ category = "Root", method = "Simmer", doneness = "Done" },
			{ category = "Root", method = "Simmer", doneness = "Done" },
			{ category = "Allium", method = "Simmer", doneness = "Done" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 5, umami = 3, sweet = 3, aroma = 3, fat = 1.5 }, serveTemp = 70, basePrice = 26,
		hints = { "Two kinds of root and an onion, gently bubbling.", "Never a hard boil - a lazy simmer.", "Give the roots plenty of time." },
	},
	{
		id = "fried_egg", name = "Sunny Fried Egg", tier = 1, rusticName = "Rubbery Egg",
		components = { { category = "Egg", method = "Saute", doneness = "Medium" } },
		flavor = { salty = 3, fat = 5, umami = 3 }, serveTemp = 60, basePrice = 14,
		hints = { "An egg in a buttered pan - not too hot.", "Take it off when the yolk still trembles.", "One egg is all it takes." },
	},
	{
		id = "herb_potatoes", name = "Buttered Herb Potatoes", tier = 1, rusticName = "Plain Boiled Potatoes",
		components = {
			{ ingredient = "potato", method = "Boil", doneness = "Done" },
			{ category = "Herb", method = "Raw" },
			{ category = "Liquid", method = "Boil" },
		},
		flavor = { salty = 4, fat = 4, aroma = 4, umami = 1, sweet = 1 }, serveTemp = 65, basePrice = 20,
		hints = { "Potatoes in a rolling boil.", "Diced small they cook evenly.", "Butter and fresh herbs, stirred in after cooking." },
	},
	{
		id = "rabbit_stew", name = "Rabbit & Root Stew", tier = 1, rusticName = "Chewy Rabbit Stew",
		restorative = true,
		components = {
			{ ingredient = "rabbit_leg", method = "Simmer", doneness = "Done" },
			{ category = "Root", method = "Simmer", doneness = "Done" },
			{ category = "Allium", method = "Simmer", doneness = "Done" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 5, umami = 6, fat = 2.5, aroma = 3, sweet = 2 }, serveTemp = 70, basePrice = 40,
		hints = { "Legs are tough - they need a long, gentle simmer.", "Chunks, not mince.", "Thyme in the pot." },
	},
	{
		id = "garlic_rabbit", name = "Garlic Rabbit Saute", tier = 1, rusticName = "Bitter Garlic Rabbit",
		components = {
			{ ingredient = "rabbit_loin", method = "Saute", doneness = "Done" },
			{ ingredient = "wild_garlic", method = "Saute", doneness = "Done" },
		},
		flavor = { salty = 4, umami = 5, aroma = 6, fat = 3, heat = 1.5 }, serveTemp = 60, basePrice = 34,
		hints = { "Sliced rabbit and wild garlic in one pan.", "Garlic burns in moments - add it late.", "Slice it so it cooks fast." },
	},
	{
		id = "bramble_compote", name = "Bramble Compote", tier = 1, rusticName = "Sour Berry Mash",
		components = {
			{ ingredient = "bramble_berry", method = "Simmer", doneness = "Done" },
			{ category = "Fruit", method = "Simmer", optional = true },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { sweet = 7, sour = 4, aroma = 3 }, serveTemp = 45, basePrice = 22,
		hints = { "Berries softened in a pot.", "It needs a good deal of sweetness.", "An apple makes it rounder." },
	},
	{
		id = "apple_crumble", name = "Apple Crumble", tier = 1, rusticName = "Stewed Apple Bake",
		components = {
			{ ingredient = "apple", method = "Bake", doneness = "Done" },
			{ category = "Grain", method = "Bake", doneness = "Done", crust = 0.6 },
		},
		flavor = { sweet = 6, sour = 2, fat = 4, aroma = 3 }, serveTemp = 55, basePrice = 30,
		hints = { "Apples and flour in the oven.", "Golden on top, soft underneath.", "Butter makes the crumb." },
	},
	{
		id = "meadow_salad", name = "Meadow Salad", tier = 1, rusticName = "Bowl of Leaves",
		components = {
			{ category = "Herb", method = "Raw" },
			{ category = "Fruit", method = "Raw" },
			{ category = "Allium", method = "Raw", optional = true },
		},
		flavor = { sour = 4, salty = 2, aroma = 5, sweet = 3, fat = 2 }, serveTemp = 12, basePrice = 18,
		hints = { "Nothing here touches the heat.", "Fresh herbs and fruit, cut neatly.", "A splash of something sharp and a little oil." },
	},
	{
		id = "fried_rabbit", name = "Crisp Fried Rabbit", tier = 1, rusticName = "Greasy Fried Rabbit",
		components = {
			{ ingredient = "rabbit_loin", method = "Fry", doneness = "Done", crust = 0.9 },
			{ category = "Grain", method = "Fry" },
		},
		flavor = { salty = 4, fat = 6, umami = 4, aroma = 2 }, serveTemp = 60, basePrice = 38,
		hints = { "Floured rabbit in deep oil.", "Hot oil - don't crowd the fryer.", "Lift it out once the coating is golden." },
	},
	-- ================= Tier 2 =================
	{
		id = "butter_mushrooms", name = "Butter-Fried Chanterelles", tier = 2, rusticName = "Soggy Mushrooms",
		components = { { ingredient = "chanterelle", method = "Saute", doneness = "Done", crust = 0.6 } },
		flavor = { salty = 4, umami = 7, fat = 5, aroma = 4 }, serveTemp = 60, basePrice = 34,
		hints = { "Mushrooms want room in the pan to brown.", "Butter, not oil.", "Salt them only once they've browned." },
	},
	{
		id = "mushroom_soup", name = "Creamy Mushroom Soup", tier = 2, rusticName = "Thin Mushroom Broth",
		restorative = true,
		components = {
			{ category = "Fungi", method = "Simmer", doneness = "Done" },
			{ category = "Allium", method = "Simmer", doneness = "Done" },
			{ category = "Dairy", method = "Simmer" },
		},
		flavor = { salty = 4, umami = 6, fat = 4, aroma = 3, sweet = 1.5 }, serveTemp = 70, basePrice = 42,
		hints = { "Mushrooms and onion, simmered in milk.", "Keep it below a rolling boil.", "Salt brings out the earthiness." },
	},
	{
		id = "venison_steak", name = "Venison Steak", tier = 2, rusticName = "Grey Venison",
		components = { { ingredient = "venison_loin", method = "Sear", doneness = "Rare", crust = 0.9 } },
		flavor = { salty = 4, umami = 7, fat = 3, aroma = 3, heat = 1 }, serveTemp = 58, basePrice = 60,
		hints = { "Venison is lean - cook it rare.", "Deep crust, cool center. Rest it.", "Pepper and a little butter." },
	},
	{
		id = "venison_braise", name = "Braised Venison Shank", tier = 2, rusticName = "Tough Venison Stew",
		restorative = true,
		components = {
			{ ingredient = "venison_shank", method = "Simmer", doneness = "Done" },
			{ category = "Root", method = "Simmer", doneness = "Done" },
			{ category = "Allium", method = "Simmer", doneness = "Done" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 5, umami = 7, fat = 3, sweet = 2, aroma = 3 }, serveTemp = 70, basePrice = 64,
		hints = { "Shanks need hours of patience - or at least many minutes.", "Roots and onion keep it company.", "A splash of vinegar at the very end." },
	},
	{
		id = "honey_venison", name = "Honey-Glazed Venison", tier = 2, rusticName = "Sticky Venison",
		components = {
			{ ingredient = "venison_loin", method = "Roast", doneness = "Medium", crust = 0.7 },
			{ ingredient = "honey", method = "Bake" },
		},
		flavor = { sweet = 5, umami = 6, salty = 3, aroma = 3, fat = 2 }, serveTemp = 60, basePrice = 70,
		hints = { "Venison in the oven with something sweet from the hive.", "Medium, not well done.", "Honey burns - watch the crust." },
	},
	{
		id = "pan_trout", name = "Pan-Fried Trout", tier = 2, rusticName = "Flaky Trout Mess",
		components = { { ingredient = "trout", method = "Saute", doneness = "Done", crust = 0.6 } },
		flavor = { salty = 4, umami = 5, fat = 5, sour = 2.5, aroma = 3 }, serveTemp = 60, basePrice = 46,
		hints = { "Gut and fillet the trout first.", "Butter in the pan; skin side gets golden.", "Something sharp at the end brightens fish." },
	},
	{
		id = "crayfish_boil", name = "Riverbend Crayfish Boil", tier = 2, rusticName = "Plain Boiled Crayfish",
		components = {
			{ ingredient = "crayfish", method = "Boil", doneness = "Done" },
			{ ingredient = "potato", method = "Boil", doneness = "Done" },
			{ category = "Allium", method = "Boil", optional = true },
			{ category = "Liquid", method = "Boil" },
		},
		flavor = { salty = 6, umami = 5, heat = 3, aroma = 3, sweet = 1 }, serveTemp = 65, basePrice = 48,
		hints = { "Everything into one big rolling pot.", "Potatoes go in long before the crayfish.", "Very salty water and plenty of pepper." },
	},
	{
		id = "smoked_trout", name = "Applewood Smoked Trout", tier = 2, rusticName = "Ashy Trout",
		components = { { ingredient = "trout", method = "Smoke", doneness = "Done" } },
		flavor = { salty = 5, umami = 5, aroma = 6, sweet = 1, fat = 3 }, serveTemp = 40, basePrice = 52,
		hints = { "Low heat and fruitwood smoke.", "Salt the fish first.", "Patience - smoke is slow." },
	},
	{
		id = "watercress_soup", name = "Watercress Soup", tier = 2, rusticName = "Grey-Green Soup",
		restorative = true,
		components = {
			{ ingredient = "watercress", method = "Simmer", doneness = "Medium" },
			{ ingredient = "potato", method = "Simmer", doneness = "Done" },
			{ category = "Dairy", method = "Simmer" },
		},
		flavor = { salty = 4, fat = 3, aroma = 4, umami = 2, bitter = 1, heat = 1 }, serveTemp = 68, basePrice = 36,
		hints = { "Potato in milk first.", "The cress goes in at the end, barely wilted.", "Salt carefully." },
	},
	{
		id = "honey_cake", name = "Honey Cake", tier = 2, rusticName = "Dense Honey Bread",
		components = {
			{ category = "Grain", method = "Bake", doneness = "Done", crust = 0.5 },
			{ category = "Egg", method = "Bake", doneness = "Done" },
			{ ingredient = "honey", method = "Bake" },
		},
		flavor = { sweet = 7, fat = 3, aroma = 3, umami = 1 }, serveTemp = 35, basePrice = 44,
		hints = { "Flour, egg and honey in the oven.", "Pale is underdone; dark is bitter.", "Butter makes it tender." },
	},
	{
		id = "crab_cakes", name = "River Crab Cakes", tier = 2, rusticName = "Crumbly Crab Fritters",
		components = {
			{ ingredient = "river_crab", method = "Fry", doneness = "Done" },
			{ category = "Grain", method = "Fry" },
			{ category = "Egg", method = "Fry" },
		},
		flavor = { salty = 4, umami = 6, fat = 5, aroma = 2, sour = 1 }, serveTemp = 60, basePrice = 54,
		hints = { "Crab, flour and egg, bound and fried.", "Minced fine holds together.", "Hot oil, small batches." },
	},
	-- ================= Tier 3 =================
	{
		id = "truffle_eggs", name = "Truffled Eggs", tier = 3, rusticName = "Muddy Truffle Eggs",
		components = {
			{ category = "Egg", method = "Saute", doneness = "Medium" },
			{ ingredient = "truffle", method = "Raw" },
		},
		flavor = { umami = 8, fat = 5, salty = 3, aroma = 7 }, serveTemp = 60, basePrice = 110,
		hints = { "Soft eggs, low heat, butter.", "Truffle is shaved raw over the top.", "Heat kills truffle's perfume." },
	},
	{
		id = "roast_boar", name = "Roast Golden Boar", tier = 3, rusticName = "Dry Roast Boar",
		components = {
			{ ingredient = "boar_chop", method = "Roast", doneness = "Done", crust = 0.9 },
			{ ingredient = "apple", method = "Bake", doneness = "Done" },
		},
		flavor = { salty = 4, umami = 7, fat = 5, sweet = 2.5, aroma = 3 }, serveTemp = 62, basePrice = 140,
		hints = { "Boar and apples share the oven.", "Done through, but juicy - not dry.", "Salt the crackling well." },
	},
	{
		id = "smoked_eel", name = "Smoked Lake Eel", tier = 3, rusticName = "Bitter Smoked Eel",
		components = {
			{ ingredient = "lake_eel", method = "Smoke", doneness = "Done" },
		},
		flavor = { salty = 4, umami = 6, fat = 5, sweet = 3, aroma = 6 }, serveTemp = 45, basePrice = 130,
		hints = { "Eel takes to smoke like nothing else.", "Gut it, salt it, smoke it low.", "A sweet glaze balances the fat." },
	},
	{
		id = "grove_stew", name = "Old Grove Feast Stew", tier = 3, rusticName = "Muddled Forest Stew",
		restorative = true,
		components = {
			{ ingredient = "boar_belly", method = "Simmer", doneness = "Done" },
			{ category = "Fungi", method = "Simmer", doneness = "Done" },
			{ category = "Root", method = "Simmer", doneness = "Done" },
			{ ingredient = "moonleaf", method = "Simmer" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 5, umami = 8, fat = 5, aroma = 5, sweet = 2 }, serveTemp = 72, basePrice = 160,
		hints = { "The grove's richest meat, long simmered.", "Mushrooms and roots for depth.", "Moonleaf goes in near the end." },
	},
	{
		id = "venison_rare_truffle", name = "Venison with Truffle", tier = 3, rusticName = "Overdressed Venison",
		components = {
			{ ingredient = "venison_loin", method = "Sear", doneness = "Rare", crust = 0.9 },
			{ ingredient = "truffle", method = "Raw" },
		},
		flavor = { salty = 4, umami = 8, fat = 4, aroma = 7, heat = 1 }, serveTemp = 58, basePrice = 150,
		hints = { "The best steak in the vale, crowned with truffle.", "Rare, with a dark crust.", "Shave the truffle at the end." },
	},
	-- ===== BEGIN GENERATED (tools/gen_dishes.py) =====
	-- 03_Thornwood_Vale.md
	{
		id = "seared_pigeon", name = "Seared Wood Pigeon", tier = 1, rusticName = "Leathery Pigeon",
		components = {
			{ ingredient = "wood_pigeon", method = "Sear", doneness = "Rare", crust = 0.8 },
		},
		flavor = { salty = 3.5, sweet = 1, bitter = 0.5, umami = 8, fat = 3, heat = 0.5, aroma = 2 }, serveTemp = 58, basePrice = 28,
		hints = { "Wood pigeon breast seared.", "Keep the wood pigeon breast rare.", "Pigeon is lean and dark - treat it like a tiny steak." },
	},
	{
		id = "pigeon_bramble", name = "Pigeon with Bramble Glaze", tier = 1, rusticName = "Sticky Pigeon",
		components = {
			{ ingredient = "wood_pigeon", method = "Sear", doneness = "Medium", crust = 0.7 },
			{ ingredient = "bramble_berry", method = "Saute", doneness = "Done" },
		},
		flavor = { salty = 3, sweet = 3, sour = 2.5, umami = 4, fat = 2, aroma = 2.5 }, serveTemp = 58, basePrice = 40,
		hints = { "Wood pigeon breast seared; bramble berry sautéed.", "Take the wood pigeon breast off while the middle is still pink.", "The berries go into the same pan once the bird is resting." },
	},
	{
		id = "honey_parsnips", name = "Honey-Roasted Parsnips", tier = 2, rusticName = "Charred Parsnips",
		components = {
			{ ingredient = "wild_parsnip", method = "Bake", doneness = "Done", crust = 0.6 },
			{ ingredient = "honey", method = "Bake" },
		},
		flavor = { salty = 2, sweet = 6, umami = 1.5, fat = 2, aroma = 3.5 }, serveTemp = 65, basePrice = 50,
		hints = { "Wild parsnip and wild honey baked.", "Cooked through, but not a moment longer.", "Honey goes on late or it burns black." },
	},
	{
		id = "parsnip_veloute", name = "Parsnip & Thyme Velouté", tier = 1, rusticName = "Thin Parsnip Soup",
		restorative = true,
		components = {
			{ ingredient = "wild_parsnip", method = "Simmer", doneness = "Done" },
			{ ingredient = "thyme", method = "Simmer" },
			{ category = "Dairy", method = "Simmer" },
		},
		flavor = { salty = 3.5, sweet = 2.5, bitter = 0.5, umami = 0.5, fat = 3, aroma = 2 }, serveTemp = 70, basePrice = 34,
		hints = { "Wild parsnip and meadow thyme simmered, in milk.", "Cooked through, but not a moment longer.", "Dice the parsnip small and let the milk barely tremble." },
	},
	{
		id = "toasted_hazelnuts", name = "Honey-Toasted Hazelnuts", tier = 2, rusticName = "Scorched Nuts",
		components = {
			{ ingredient = "hazelnut", method = "Saute", doneness = "Done", crust = 0.6 },
			{ ingredient = "honey", method = "Saute" },
		},
		flavor = { salty = 1, sweet = 5, umami = 2, fat = 2.5, aroma = 3 }, serveTemp = 40, basePrice = 54,
		hints = { "Hazelnut and wild honey sautéed.", "Cooked through, but not a moment longer.", "A dry, medium pan; keep them moving." },
	},
	{
		id = "elderflower_fritters", name = "Elderflower Fritters", tier = 1, rusticName = "Soggy Flower Fritters",
		components = {
			{ ingredient = "elderflower", method = "Fry" },
			{ category = "Grain", method = "Fry" },
			{ category = "Egg", method = "Fry" },
		},
		flavor = { sweet = 4, umami = 2.5, fat = 1, aroma = 1.5 }, serveTemp = 50, basePrice = 42,
		hints = { "Elderflower, flour and an egg fried.", "Cooked through, but not a moment longer.", "A light batter and very hot oil, a few at a time." },
	},
	{
		id = "elderflower_posset", name = "Elderflower Posset", tier = 2, rusticName = "Curdled Posset",
		restorative = true,
		components = {
			{ category = "Dairy", method = "Simmer" },
			{ ingredient = "elderflower", method = "Simmer" },
			{ ingredient = "honey", method = "Simmer" },
		},
		flavor = { sweet = 5, fat = 1, aroma = 2 }, serveTemp = 30, basePrice = 54,
		hints = { "Elderflower and wild honey simmered, in milk.", "Cooked through, but not a moment longer.", "Never let it boil, or the cream splits." },
	},
	{
		id = "bramble_apple_crumble", name = "Bramble & Apple Crumble", tier = 1, rusticName = "Purple Mush Bake",
		components = {
			{ ingredient = "bramble_berry", method = "Bake", doneness = "Done" },
			{ ingredient = "apple", method = "Bake", doneness = "Done" },
			{ category = "Grain", method = "Bake", doneness = "Done", crust = 0.6 },
		},
		flavor = { sweet = 7, sour = 2.5, umami = 1.5, fat = 2.5, aroma = 3 }, serveTemp = 55, basePrice = 38,
		hints = { "Bramble berry, red apple and flour baked.", "Cooked through, but not a moment longer.", "The berries bleed into the apple. That's the point." },
	},
	{
		id = "honey_baked_apples", name = "Baked Honey Apples with Hazelnuts", tier = 2, rusticName = "Collapsed Apples",
		components = {
			{ ingredient = "apple", method = "Bake", doneness = "Done" },
			{ ingredient = "honey", method = "Bake" },
			{ ingredient = "hazelnut", method = "Bake" },
		},
		flavor = { sweet = 5, sour = 1, umami = 1.5, fat = 3, aroma = 3 }, serveTemp = 50, basePrice = 64,
		hints = { "Red apple, wild honey and hazelnut baked.", "Cooked through, but not a moment longer.", "Whole apples, the nuts and honey stuffed inside." },
	},
	{
		id = "thyme_rabbit_roast", name = "Roast Rabbit Loin with Thyme", tier = 1, rusticName = "Dry Roast Rabbit",
		components = {
			{ ingredient = "rabbit_loin", method = "Roast", doneness = "Medium", crust = 0.6 },
			{ ingredient = "thyme", method = "Raw" },
		},
		flavor = { salty = 3.5, sweet = 1, bitter = 0.5, umami = 4.5, fat = 2.5, aroma = 3 }, serveTemp = 60, basePrice = 38,
		hints = { "Rabbit loin roasted; meadow thyme raw.", "Take the rabbit loin off while the middle is still pink.", "Roast, don't sear - then fresh thyme over the top." },
	},
	{
		id = "rabbit_pie", name = "Meadow Rabbit Pie", tier = 1, rusticName = "Soggy-Bottom Rabbit Pie",
		restorative = true,
		components = {
			{ ingredient = "rabbit_leg", method = "Simmer", doneness = "Done" },
			{ ingredient = "carrot", method = "Simmer", doneness = "Done" },
			{ category = "Grain", method = "Bake", doneness = "Done", crust = 0.6 },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 4.5, sweet = 1.5, umami = 2, fat = 0.5, heat = 0.5, aroma = 1 }, serveTemp = 68, basePrice = 38,
		hints = { "Rabbit leg and carrot simmered; flour baked, in water.", "The rabbit leg is tough - it needs a long, gentle cook in liquid.", "Stew the filling first; the pastry only needs the oven." },
	},
	{
		id = "meadow_jelly", name = "Meadow Slime Jelly with Berries", tier = 1, rusticName = "Wobbly Goo",
		restorative = true,
		components = {
			{ ingredient = "slime_gel", method = "Simmer", doneness = "Done" },
			{ ingredient = "bramble_berry", method = "Raw" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { sweet = 4.5, sour = 2, aroma = 1 }, serveTemp = 15, basePrice = 30,
		hints = { "Slime gel simmered; bramble berry raw, in water.", "The bramble berry never touches the heat.", "Serve it cold - the berries go on fresh." },
	},
	{
		id = "sorrel_soup", name = "Sorrel & Potato Soup", tier = 1, rusticName = "Sour Potato Water",
		restorative = true,
		components = {
			{ ingredient = "sorrel", method = "Simmer" },
			{ ingredient = "potato", method = "Simmer", doneness = "Done" },
			{ ingredient = "onion", method = "Simmer", doneness = "Done" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 3.5, sweet = 1.5, sour = 0.5, umami = 0.5, fat = 1.5, heat = 0.5, aroma = 1.5 }, serveTemp = 68, basePrice = 42,
		hints = { "Sheep sorrel, potato and onion simmered, in water.", "Cooked through, but not a moment longer.", "Sorrel turns olive-green in seconds - add it last." },
	},
	{
		id = "hazel_trout", name = "Hazel-Crusted Trout", tier = 2, rusticName = "Crumbled Trout",
		components = {
			{ ingredient = "trout", method = "Roast", doneness = "Done", crust = 0.6 },
			{ ingredient = "hazelnut", method = "Bake", crust = 0.5 },
		},
		flavor = { salty = 4, sweet = 1.5, umami = 4.5, fat = 5.5, aroma = 2 }, serveTemp = 60, basePrice = 56,
		hints = { "River trout roasted; hazelnut baked.", "Cooked through, but not a moment longer.", "Crush the nuts fine and press them onto the fish." },
	},
	{
		id = "sorrel_trout", name = "Trout with Sorrel", tier = 2, rusticName = "Sour Trout",
		components = {
			{ ingredient = "trout", method = "Saute", doneness = "Done", crust = 0.4 },
			{ ingredient = "sorrel", method = "Raw" },
		},
		flavor = { salty = 4, sweet = 0.5, sour = 1, umami = 4, fat = 5, aroma = 2 }, serveTemp = 60, basePrice = 54,
		hints = { "River trout sautéed; sheep sorrel raw.", "The sheep sorrel never touches the heat.", "Sorrel's sourness does what lemon would." },
	},
	{
		id = "roast_pheasant", name = "Roast Pheasant with Apples", tier = 2, rusticName = "Dry Pheasant",
		components = {
			{ ingredient = "pheasant_breast", method = "Roast", doneness = "Done", crust = 0.8 },
			{ ingredient = "apple", method = "Bake", doneness = "Done" },
		},
		flavor = { salty = 3.5, sweet = 3.5, sour = 1.5, umami = 4.5, fat = 3, aroma = 2.5 }, serveTemp = 62, basePrice = 48,
		hints = { "Pheasant breast roasted; red apple baked.", "Give the pheasant breast a deep, dark crust.", "Apples share the oven tray with the bird." },
	},
	{
		id = "pheasant_casserole", name = "Pheasant Leg Casserole", tier = 2, rusticName = "Stringy Pheasant Stew",
		restorative = true,
		components = {
			{ ingredient = "pheasant_leg", method = "Simmer", doneness = "Done" },
			{ ingredient = "cep", method = "Simmer", doneness = "Done" },
			{ category = "Allium", method = "Simmer", doneness = "Done" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 4.5, sweet = 1, umami = 4, fat = 1, heat = 1, aroma = 2.5 }, serveTemp = 70, basePrice = 68,
		hints = { "Pheasant leg, cep mushroom and an onion of some kind simmered, in water.", "The pheasant leg is tough - it needs a long, gentle cook in liquid.", "Ceps give the broth its colour." },
	},
	{
		id = "pheasant_omelette", name = "Pheasant Egg & Thyme Omelette", tier = 2, rusticName = "Rubbery Omelette",
		components = {
			{ ingredient = "pheasant_egg", method = "Saute", doneness = "Done" },
			{ ingredient = "thyme", method = "Saute" },
		},
		flavor = { salty = 3, sweet = 0.5, bitter = 0.5, umami = 2.5, fat = 4.5, aroma = 2 }, serveTemp = 60, basePrice = 40,
		hints = { "Pheasant egg and meadow thyme sautéed.", "Cooked through, but not a moment longer.", "Thyme goes into the eggs, not on top." },
	},
	{
		id = "cep_tart", name = "Cep & Onion Tart", tier = 2, rusticName = "Sunken Mushroom Tart",
		components = {
			{ ingredient = "cep", method = "Bake", doneness = "Done" },
			{ ingredient = "onion", method = "Bake", doneness = "Done" },
			{ category = "Grain", method = "Bake", doneness = "Done", crust = 0.6 },
			{ category = "Egg", method = "Bake" },
		},
		flavor = { salty = 3.5, sweet = 1.5, umami = 3.5, fat = 4, aroma = 3 }, serveTemp = 55, basePrice = 68,
		hints = { "Cep mushroom, onion, flour and an egg baked.", "Cooked through, but not a moment longer.", "Egg binds the filling; the pastry wants colour." },
	},
	{
		id = "seared_ceps", name = "Seared Ceps with Wild Garlic", tier = 2, rusticName = "Squeaky Ceps",
		components = {
			{ ingredient = "cep", method = "Sear", doneness = "Done", crust = 0.7 },
			{ ingredient = "wild_garlic", method = "Raw" },
		},
		flavor = { salty = 3, sweet = 1, umami = 5, fat = 3, heat = 1, aroma = 6.5 }, serveTemp = 60, basePrice = 54,
		hints = { "Cep mushroom seared; wild garlic raw.", "The wild garlic never touches the heat.", "The garlic is raw, sliced fine over the hot mushrooms." },
	},
	{
		id = "venison_sloe", name = "Venison with Sloe Sauce", tier = 2, rusticName = "Grey Venison in Sour Sauce",
		components = {
			{ ingredient = "venison_loin", method = "Sear", doneness = "Medium", crust = 0.8 },
			{ ingredient = "sloe", method = "Saute", doneness = "Done" },
		},
		flavor = { salty = 3.5, sweet = 2.5, sour = 3, bitter = 1, umami = 4.5, fat = 2.5, aroma = 2 }, serveTemp = 58, basePrice = 66,
		hints = { "Venison loin seared; sloe berry sautéed.", "Take the venison loin off while the middle is still pink.", "Sloes are harsh alone - a little sugar tames them." },
	},
	{
		id = "smoked_venison", name = "Oak-Smoked Venison Loin", tier = 2, rusticName = "Ashy Venison",
		components = {
			{ ingredient = "venison_loin", method = "Smoke", doneness = "Medium" },
		},
		flavor = { salty = 3.5, bitter = 1, umami = 8, fat = 1.5, aroma = 3 }, serveTemp = 50, basePrice = 50,
		hints = { "Venison loin smoked.", "Take the venison loin off while the middle is still pink.", "Oak, not apple - venison wants the stronger smoke." },
	},
	{
		id = "venison_cep_saute", name = "Venison & Cep Sauté", tier = 2, rusticName = "Grey Venison Hash",
		components = {
			{ ingredient = "venison_loin", method = "Saute", doneness = "Done" },
			{ ingredient = "cep", method = "Saute", doneness = "Done" },
			{ ingredient = "onion", method = "Saute", doneness = "Done" },
		},
		flavor = { salty = 3.5, sweet = 1.5, umami = 5, fat = 2, heat = 1, aroma = 3.5 }, serveTemp = 60, basePrice = 88,
		hints = { "Venison loin, cep mushroom and onion sautéed.", "Cooked through, but not a moment longer.", "Slice everything thin so it cooks in the same time." },
	},
	{
		id = "foresters_pie", name = "Forester's Venison Pie", tier = 2, rusticName = "Chewy Venison Pie",
		restorative = true,
		components = {
			{ ingredient = "venison_shank", method = "Simmer", doneness = "Done" },
			{ ingredient = "cep", method = "Simmer", doneness = "Done" },
			{ category = "Grain", method = "Bake", doneness = "Done", crust = 0.6 },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 4.5, sweet = 0.5, umami = 4.5, fat = 0.5, heat = 0.5, aroma = 2 }, serveTemp = 68, basePrice = 72,
		hints = { "Venison shank and cep mushroom simmered; flour baked, in water.", "The venison shank is tough - it needs a long, gentle cook in liquid.", "A long simmer before it ever sees pastry." },
	},
	{
		id = "fried_perch", name = "Riverbend Fried Perch", tier = 2, rusticName = "Greasy Perch",
		components = {
			{ ingredient = "river_perch", method = "Fry", doneness = "Done", crust = 0.7 },
			{ category = "Grain", method = "Fry" },
		},
		flavor = { salty = 4, sweet = 1, umami = 4.5, fat = 1, aroma = 1 }, serveTemp = 60, basePrice = 42,
		hints = { "River perch and flour fried.", "Cooked through, but not a moment longer.", "Fillet, flour, fry - salt it the moment it's out." },
	},
	{
		id = "perch_mint", name = "Perch with Mint Butter", tier = 2, rusticName = "Minty Mess",
		components = {
			{ ingredient = "river_perch", method = "Saute", doneness = "Done", crust = 0.4 },
			{ ingredient = "wild_mint", method = "Raw" },
		},
		flavor = { salty = 3.5, sweet = 1, sour = 1, umami = 4, fat = 4.5, aroma = 4 }, serveTemp = 60, basePrice = 50,
		hints = { "River perch sautéed; water mint raw.", "The water mint never touches the heat.", "Mint and fish - stranger things have worked." },
	},
	{
		id = "crayfish_bisque", name = "Crayfish Bisque", tier = 2, rusticName = "Pink Dishwater",
		restorative = true,
		components = {
			{ ingredient = "crayfish", method = "Simmer", doneness = "Done" },
			{ ingredient = "carrot", method = "Simmer", doneness = "Done" },
			{ category = "Dairy", method = "Simmer" },
		},
		flavor = { salty = 4, sweet = 3, umami = 2.5, fat = 1, heat = 0.5, aroma = 1 }, serveTemp = 70, basePrice = 48,
		hints = { "Crayfish and carrot simmered, in milk.", "Cooked through, but not a moment longer.", "Mince the shells' meat fine and let the milk take it in." },
	},
	{
		id = "crab_cress_salad", name = "River Crab & Watercress Salad", tier = 2, rusticName = "Soggy Crab Salad",
		restorative = true,
		components = {
			{ ingredient = "river_crab", method = "Boil", doneness = "Done" },
			{ ingredient = "watercress", method = "Raw" },
			{ category = "Liquid", method = "Boil" },
		},
		flavor = { salty = 4.5, sweet = 1.5, sour = 2, bitter = 0.5, umami = 3.5, heat = 0.5, aroma = 1 }, serveTemp = 25, basePrice = 58,
		hints = { "River crab boiled; watercress raw, in water.", "The watercress never touches the heat.", "Boil the crab, let it cool, then dress it sharp." },
	},
	{
		id = "trout_chowder", name = "Riverbend Trout Chowder", tier = 2, rusticName = "Fishy Milk Soup",
		restorative = true,
		components = {
			{ ingredient = "trout", method = "Simmer", doneness = "Done" },
			{ ingredient = "potato", method = "Simmer", doneness = "Done" },
			{ ingredient = "onion", method = "Simmer", doneness = "Done" },
			{ category = "Dairy", method = "Simmer" },
		},
		flavor = { salty = 4.5, sweet = 1.5, umami = 2, fat = 1.5, heat = 1, aroma = 1 }, serveTemp = 70, basePrice = 62,
		hints = { "River trout, potato and onion simmered, in milk.", "Cooked through, but not a moment longer.", "Potatoes first; the trout only needs a few minutes." },
	},
	{
		id = "moonlit_trout", name = "Moonlit Smoked Trout", tier = 3, rusticName = "Ashy Moonleaf Trout",
		components = {
			{ ingredient = "trout", method = "Smoke", doneness = "Done" },
			{ ingredient = "moonleaf", method = "Raw" },
		},
		flavor = { salty = 4, sweet = 1.5, umami = 3.5, fat = 2, aroma = 4.5 }, serveTemp = 40, basePrice = 130,
		hints = { "River trout smoked; moonleaf raw.", "Low heat and patience - smoke is slow.", "Smoked trout, crowned with a raw leaf from the Old Grove." },
	},
	{
		id = "riverbank_salad", name = "Riverbank Salad", tier = 2, rusticName = "Wilted Cress",
		restorative = true,
		components = {
			{ ingredient = "watercress", method = "Raw" },
			{ ingredient = "pheasant_egg", method = "Boil", doneness = "Done" },
			{ category = "Liquid", method = "Boil" },
		},
		flavor = { salty = 2, sour = 2, bitter = 0.5, umami = 1.5, fat = 3, heat = 0.5, aroma = 1 }, serveTemp = 20, basePrice = 42,
		hints = { "Watercress raw; pheasant egg boiled, in water.", "The watercress never touches the heat.", "Hard-boil the egg; the cress stays raw and peppery." },
	},
	{
		id = "honey_lacquered_eel", name = "Honey-Lacquered Eel", tier = 3, rusticName = "Burnt Sticky Eel",
		components = {
			{ ingredient = "lake_eel", method = "Roast", doneness = "Done", crust = 0.7 },
			{ ingredient = "honey", method = "Bake" },
		},
		flavor = { salty = 2, sweet = 4.5, umami = 5, fat = 3, aroma = 2 }, serveTemp = 60, basePrice = 140,
		hints = { "Black lake eel roasted; wild honey baked.", "Cooked through, but not a moment longer.", "Gut it first. The honey glaze goes on halfway." },
	},
	{
		id = "eel_stew", name = "Black Lake Eel Stew", tier = 3, rusticName = "Oily Eel Stew",
		restorative = true,
		components = {
			{ ingredient = "lake_eel", method = "Simmer", doneness = "Done" },
			{ category = "Root", method = "Simmer", doneness = "Done" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 3.5, sweet = 2, sour = 1, umami = 3, fat = 2.5, aroma = 0.5 }, serveTemp = 70, basePrice = 122,
		hints = { "Black lake eel and a root vegetable simmered, in water.", "Cooked through, but not a moment longer.", "A dash of vinegar cuts the eel's richness." },
	},
	{
		id = "wisp_cake", name = "Wisp-Nectar Cake", tier = 3, rusticName = "Heavy Glowcake",
		components = {
			{ category = "Grain", method = "Bake", doneness = "Done", crust = 0.5 },
			{ category = "Egg", method = "Bake", doneness = "Done" },
			{ ingredient = "wisp_nectar", method = "Bake" },
		},
		flavor = { sweet = 2.5, umami = 2, fat = 3, aroma = 2.5 }, serveTemp = 35, basePrice = 102,
		hints = { "Flour, an egg and wisp nectar baked.", "Cooked through, but not a moment longer.", "Like honey cake, but with something stolen from a wisp." },
	},
	{
		id = "truffle_mash", name = "Truffled Potato Mash", tier = 3, rusticName = "Gluey Truffle Mash",
		restorative = true,
		components = {
			{ ingredient = "potato", method = "Boil", doneness = "Done" },
			{ ingredient = "truffle", method = "Raw" },
			{ category = "Liquid", method = "Boil" },
		},
		flavor = { salty = 3.5, sweet = 1, umami = 3, fat = 5, aroma = 4 }, serveTemp = 65, basePrice = 146,
		hints = { "Potato boiled; black truffle raw, in water.", "The black truffle never touches the heat.", "Shave the truffle over the mash at the table." },
	},
	{
		id = "truffle_pheasant", name = "Pheasant Breast with Truffle", tier = 3, rusticName = "Dry Truffled Pheasant",
		components = {
			{ ingredient = "pheasant_breast", method = "Sear", doneness = "Medium", crust = 0.8 },
			{ ingredient = "truffle", method = "Raw" },
		},
		flavor = { salty = 3.5, sweet = 1, umami = 7.5, fat = 2.5, aroma = 5 }, serveTemp = 60, basePrice = 164,
		hints = { "Pheasant breast seared; black truffle raw.", "Take the pheasant breast off while the middle is still pink.", "Game and truffle - the Old Grove on a plate." },
	},
	{
		id = "wisp_glazed_boar", name = "Wisp-Glazed Golden Boar Chop", tier = 3, rusticName = "Sticky Boar Chop",
		components = {
			{ ingredient = "boar_chop", method = "Sear", doneness = "Done", crust = 0.8 },
			{ ingredient = "wisp_nectar", method = "Saute" },
		},
		flavor = { salty = 3.5, sweet = 3.5, umami = 4.5, fat = 2, aroma = 3 }, serveTemp = 62, basePrice = 172,
		hints = { "Golden boar chop seared; wisp nectar sautéed.", "Give the golden boar chop a deep, dark crust.", "The nectar is the glaze - add it to the pan at the very end." },
	},
	{
		id = "boar_belly_apple", name = "Golden Boar Belly with Apple", tier = 3, rusticName = "Fatty Boar Soup",
		restorative = true,
		components = {
			{ ingredient = "boar_belly", method = "Simmer", doneness = "Done" },
			{ ingredient = "apple", method = "Simmer", doneness = "Done" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 4.5, sweet = 2.5, sour = 1, umami = 2.5, fat = 2.5, aroma = 1 }, serveTemp = 70, basePrice = 98,
		hints = { "Golden boar belly and red apple simmered, in water.", "The golden boar belly is tough - it needs a long, gentle cook in liquid.", "Belly needs hours in the pot; apples cut the fat." },
	},
	{
		id = "mossback_braise", name = "Mossback Bear Pot Roast", tier = 3, rusticName = "Tough Bear Stew",
		restorative = true,
		components = {
			{ ingredient = "bear_haunch", method = "Simmer", doneness = "Done" },
			{ category = "Root", method = "Simmer", doneness = "Done" },
			{ category = "Allium", method = "Simmer", doneness = "Done" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 4.5, sweet = 2, umami = 2.5, fat = 1, heat = 1, aroma = 1.5 }, serveTemp = 72, basePrice = 116,
		hints = { "Mossback haunch, a root vegetable and an onion of some kind simmered, in water.", "The mossback haunch is tough - it needs a long, gentle cook in liquid.", "Bear is the toughest meat in the vale. Give it all day." },
	},
	{
		id = "mossback_pie", name = "Mossback Haunch Pie", tier = 3, rusticName = "Jawbreaker Pie",
		restorative = true,
		components = {
			{ ingredient = "bear_haunch", method = "Simmer", doneness = "Done" },
			{ category = "Grain", method = "Bake", doneness = "Done", crust = 0.6 },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 4.5, sweet = 0.5, umami = 4, fat = 2, heat = 0.5, aroma = 0.5 }, serveTemp = 68, basePrice = 100,
		hints = { "Mossback haunch simmered; flour baked, in water.", "The mossback haunch is tough - it needs a long, gentle cook in liquid.", "Braise first, bake after." },
	},
	-- ===== END GENERATED =====
}

local byId: { [string]: Dish } = {}
for _, d in list do
	assert(not byId[d.id], "duplicate dish " .. d.id)
	byId[d.id] = d
end

-- Alpha: only tier 1 can be cooked, hinted or requested. byId keeps every dish so old saves still resolve.
local alpha: { Dish } = {}
for _, d in list do
	if d.tier <= 1 then
		table.insert(alpha, d)
	end
end

return { list = alpha, byId = byId, all = list }
