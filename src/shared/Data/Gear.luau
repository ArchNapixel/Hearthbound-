--!strict
-- Gear definitions. stats: flat stat bonuses; attack/defense feed combat (P5); tool: boosts one
-- gathering skill's GatherPower. Rarity rolls are added per item (Expedition/Adv.rollGear).
-- Starter gear only (crafting arrives in P9). price: Guild Quartermaster price (0 = not sold).

export type GearDef = {
	id: string,
	name: string,
	slot: string, -- Weapon | OffHand | Head | Body | Legs | Boots | Accessory | Tool
	level: number,
	stats: { [string]: number },
	attack: number?,
	defense: number?,
	tool: { skill: string, power: number }?,
	price: number,
}

local list: { GearDef } = {
	{ id = "short_bow", name = "Short Bow", slot = "Tool", level = 1, stats = { PER = 1 }, tool = { skill = "Hunting", power = 4 }, price = 60 },
	{ id = "sickle", name = "Forager's Sickle", slot = "Tool", level = 1, stats = { FIN = 1 }, tool = { skill = "Foraging", power = 4 }, price = 50 },
	{ id = "fishing_rod", name = "Fishing Rod", slot = "Tool", level = 1, stats = { PER = 1 }, tool = { skill = "Fishing", power = 4 }, price = 55 },
	{ id = "hatchet", name = "Hatchet", slot = "Tool", level = 1, stats = { STR = 1 }, tool = { skill = "Woodcutting", power = 4 }, price = 50 },
	{ id = "hunting_knife", name = "Hunting Knife", slot = "Weapon", level = 1, stats = { AGI = 1 }, attack = 3, price = 40 },
	{ id = "rusty_sword", name = "Rusty Sword", slot = "Weapon", level = 1, stats = { STR = 1 }, attack = 5, price = 60 },
	{ id = "quarterstaff", name = "Quarterstaff", slot = "Weapon", level = 1, stats = { END = 1 }, attack = 4, price = 45 },
	{ id = "wooden_shield", name = "Wooden Shield", slot = "OffHand", level = 1, stats = {}, defense = 3, price = 45 },
	{ id = "lantern", name = "Lantern", slot = "OffHand", level = 1, stats = { PER = 2 }, price = 40 },
	{ id = "leather_cap", name = "Leather Cap", slot = "Head", level = 1, stats = {}, defense = 1, price = 25 },
	{ id = "leather_vest", name = "Leather Vest", slot = "Body", level = 1, stats = { AGI = 1 }, defense = 2, price = 45 },
	{ id = "padded_tunic", name = "Padded Tunic", slot = "Body", level = 1, stats = { END = 1 }, defense = 3, price = 50 },
	{ id = "cloth_trousers", name = "Cloth Trousers", slot = "Legs", level = 1, stats = {}, defense = 1, price = 25 },
	{ id = "worn_boots", name = "Worn Boots", slot = "Boots", level = 1, stats = { AGI = 1 }, price = 30 },
	{ id = "copper_ring", name = "Copper Ring", slot = "Accessory", level = 1, stats = { FIN = 1 }, price = 35 },
	{ id = "lucky_charm", name = "Lucky Charm", slot = "Accessory", level = 1, stats = { PER = 1 }, price = 35 },
}

-- Rarity: number of bonus rolls and their size.
local rarities = {
	Common = { rolls = 0, min = 0, max = 0, color = { 200, 200, 200 } },
	Uncommon = { rolls = 1, min = 1, max = 2, color = { 120, 200, 110 } },
	Rare = { rolls = 2, min = 2, max = 3, color = { 110, 160, 240 } },
	Epic = { rolls = 3, min = 3, max = 4, color = { 190, 110, 230 } },
}

local byId: { [string]: GearDef } = {}
for _, g in list do
	byId[g.id] = g
end
return { list = list, byId = byId, rarities = rarities }
