--!strict
-- What a gathering node yields. skill: gathering skill used; time: base seconds per gather;
-- xp: skill XP per gather (character XP is half); entries: weighted ingredient rolls.
export type Entry = { id: string, w: number, min: number, max: number }
export type Table = { skill: string, time: number, xp: number, entries: { Entry } }

local tables: { [string]: Table } = {
	meadow_herbs = { skill = "Foraging", time = 4, xp = 6, entries = {
		{ id = "thyme", w = 5, min = 1, max = 2 },
		{ id = "wild_garlic", w = 3, min = 1, max = 2 },
		{ id = "bramble_berry", w = 4, min = 2, max = 4 },
	} },
	meadow_warren = { skill = "Hunting", time = 6, xp = 10, entries = { { id = "rabbit", w = 1, min = 1, max = 1 } } },
	apple_tree = { skill = "Woodcutting", time = 6, xp = 8, entries = {
		{ id = "apple_wood", w = 3, min = 1, max = 2 },
		{ id = "apple", w = 2, min = 1, max = 3 },
	} },
	mushrooms = { skill = "Foraging", time = 5, xp = 12, entries = { { id = "chanterelle", w = 1, min = 1, max = 3 } } },
	beehive = { skill = "Foraging", time = 7, xp = 14, entries = { { id = "honey", w = 1, min = 1, max = 1 } } },
	deer_trail = { skill = "Hunting", time = 10, xp = 22, entries = { { id = "deer", w = 1, min = 1, max = 1 } } },
	oak_tree = { skill = "Woodcutting", time = 7, xp = 12, entries = { { id = "oak_wood", w = 1, min = 1, max = 2 } } },
	fishing_spot = { skill = "Fishing", time = 8, xp = 16, entries = {
		{ id = "trout", w = 5, min = 1, max = 1 },
		{ id = "crayfish", w = 4, min = 1, max = 3 },
	} },
	watercress_bed = { skill = "Foraging", time = 4, xp = 10, entries = { { id = "watercress", w = 1, min = 1, max = 3 } } },
}
return tables
