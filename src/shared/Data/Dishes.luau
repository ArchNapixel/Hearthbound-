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
	tender: boolean?,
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
	garnish: string?,
	basePrice: number,
	hints: { string },
	restorative: boolean?, -- soups and stews: feeding one to an injured adventurer shortens recovery (grade-based)
}

local list: { Dish } = {
	-- ================= Tier 1 =================
	{
		id = "seared_rabbit", name = "Seared Rabbit Loin", tier = 1, rusticName = "Pan-Burnt Rabbit",
		components = { { ingredient = "rabbit_loin", method = "Sear", doneness = "Medium", crust = 0.8 } },
		flavor = { salty = 4, umami = 5, fat = 3, aroma = 3 }, serveTemp = 60, garnish = "Herb", basePrice = 30,
		hints = { "Rabbit loin loves a screaming hot pan.", "Pull it while the middle is still blushing pink.", "A sprig of something green on top, and butter to finish." },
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
		hints = { "Two kinds of root and an onion, gently bubbling.", "Never a hard boil - a lazy simmer.", "Salt the water early; roots drink it in." },
	},
	{
		id = "fried_egg", name = "Sunny Fried Egg", tier = 1, rusticName = "Rubbery Egg",
		components = { { category = "Egg", method = "Saute", doneness = "Medium" } },
		flavor = { salty = 3, fat = 5, umami = 3 }, serveTemp = 60, basePrice = 14,
		hints = { "An egg in a buttered pan - not too hot.", "Take it off when the yolk still trembles.", "A pinch of salt and pepper." },
	},
	{
		id = "herb_potatoes", name = "Buttered Herb Potatoes", tier = 1, rusticName = "Plain Boiled Potatoes",
		components = {
			{ ingredient = "potato", method = "Boil", doneness = "Done" },
			{ category = "Herb", method = "Raw" },
		},
		flavor = { salty = 4, fat = 4, aroma = 4, umami = 1, sweet = 1 }, serveTemp = 65, garnish = "Herb", basePrice = 20,
		hints = { "Potatoes in a rolling, salted boil.", "Diced small they cook evenly.", "Butter and fresh herbs, added after cooking." },
	},
	{
		id = "rabbit_stew", name = "Rabbit & Root Stew", tier = 1, rusticName = "Chewy Rabbit Stew",
		restorative = true,
		components = {
			{ ingredient = "rabbit_leg", method = "Simmer", doneness = "Done", tender = true },
			{ category = "Root", method = "Simmer", doneness = "Done" },
			{ category = "Allium", method = "Simmer", doneness = "Done" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 5, umami = 6, fat = 2.5, aroma = 3, sweet = 2 }, serveTemp = 70, basePrice = 40,
		hints = { "Legs are tough - they need a long, gentle simmer.", "Chunks, not mince.", "Thyme in the pot, salt in the water." },
	},
	{
		id = "garlic_rabbit", name = "Garlic Rabbit Saute", tier = 1, rusticName = "Bitter Garlic Rabbit",
		components = {
			{ ingredient = "rabbit_loin", method = "Saute", doneness = "Done" },
			{ ingredient = "wild_garlic", method = "Saute", doneness = "Done" },
		},
		flavor = { salty = 4, umami = 5, aroma = 6, fat = 3, heat = 1.5 }, serveTemp = 60, basePrice = 34,
		hints = { "Sliced rabbit and wild garlic in one pan.", "Garlic burns in moments - add it late.", "Pepper wakes it up." },
	},
	{
		id = "bramble_compote", name = "Bramble Compote", tier = 1, rusticName = "Sour Berry Mash",
		components = {
			{ ingredient = "bramble_berry", method = "Simmer", doneness = "Done" },
			{ category = "Fruit", method = "Simmer", optional = true },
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
		hints = { "Apples and flour in the oven.", "Golden on top, soft underneath.", "Butter and sugar make the crumb." },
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
			{ ingredient = "rabbit_leg", method = "Fry", doneness = "Done", crust = 0.9 },
			{ category = "Grain", method = "Fry" },
		},
		flavor = { salty = 4, fat = 6, umami = 4, aroma = 2 }, serveTemp = 60, basePrice = 38,
		hints = { "Floured rabbit in deep oil.", "Hot oil - don't crowd the fryer.", "Salt the moment it comes out." },
	},
	-- ================= Tier 2 =================
	{
		id = "butter_mushrooms", name = "Butter-Fried Chanterelles", tier = 2, rusticName = "Soggy Mushrooms",
		components = { { ingredient = "chanterelle", method = "Saute", doneness = "Done", crust = 0.6 } },
		flavor = { salty = 4, umami = 7, fat = 5, aroma = 4 }, serveTemp = 60, garnish = "Herb", basePrice = 34,
		hints = { "Mushrooms want room in the pan to brown.", "Butter, not oil.", "Finish with a fresh herb." },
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
		flavor = { salty = 4, umami = 7, fat = 3, aroma = 3, heat = 1 }, serveTemp = 58, garnish = "Herb", basePrice = 60,
		hints = { "Venison is lean - cook it rare.", "Deep crust, cool center. Rest it.", "Pepper and a little butter." },
	},
	{
		id = "venison_braise", name = "Braised Venison Shank", tier = 2, rusticName = "Tough Venison Stew",
		restorative = true,
		components = {
			{ ingredient = "venison_shank", method = "Simmer", doneness = "Done", tender = true },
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
			{ ingredient = "honey", method = "Roast" },
		},
		flavor = { sweet = 5, umami = 6, salty = 3, aroma = 3, fat = 2 }, serveTemp = 60, basePrice = 70,
		hints = { "Venison in the oven with something sweet from the hive.", "Medium, not well done.", "Honey burns - watch the crust." },
	},
	{
		id = "pan_trout", name = "Pan-Fried Trout", tier = 2, rusticName = "Flaky Trout Mess",
		components = { { ingredient = "trout", method = "Saute", doneness = "Done", crust = 0.6 } },
		flavor = { salty = 4, umami = 5, fat = 5, sour = 2.5, aroma = 3 }, serveTemp = 60, garnish = "Herb", basePrice = 46,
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
			{ ingredient = "apple", method = "Roast", doneness = "Done" },
		},
		flavor = { salty = 4, umami = 7, fat = 5, sweet = 2.5, aroma = 3 }, serveTemp = 62, garnish = "Herb", basePrice = 140,
		hints = { "Boar and apples share the oven.", "Done through, but juicy - not dry.", "A green garnish to cut the richness." },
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
			{ ingredient = "boar_belly", method = "Simmer", doneness = "Done", tender = true },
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
}

local byId: { [string]: Dish } = {}
for _, d in list do
	assert(not byId[d.id], "duplicate dish " .. d.id)
	byId[d.id] = d
end

return { list = list, byId = byId }
