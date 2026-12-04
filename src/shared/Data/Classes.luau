--!strict
-- Adventurer classes. base: starting stats; growth: automatic stat gain per level (fractions
-- accumulate); skills: gathering multiplier per skill; kit: starter gear by slot (Gear ids).

export type Class = {
	id: string,
	name: string,
	desc: string,
	base: { [string]: number },
	growth: { [string]: number },
	skills: { [string]: number },
	focus: string, -- default party focus this class shines at
	kit: { [string]: string },
	perks: { string }, -- class perk pool (Perks ids)
	color: { number }, -- RGB for the field pawn
}

local list: { Class } = {
	{
		id = "Hunter", name = "Hunter", desc = "Tracks game. Sharp eyes, quick feet.",
		base = { STR = 4, AGI = 5, END = 3, PER = 5, FIN = 3 },
		growth = { STR = 0.6, AGI = 0.8, END = 0.4, PER = 0.8, FIN = 0.4 },
		skills = { Hunting = 1.3, Foraging = 1.0, Fishing = 0.9, Woodcutting = 0.9 },
		focus = "Hunt",
		kit = { Weapon = "hunting_knife", Tool = "short_bow", Body = "leather_vest" },
		perks = { "keen_tracker", "clean_kill", "fleet_foot", "deadeye" },
		color = { 70, 120, 60 },
	},
	{
		id = "Forager", name = "Forager", desc = "Knows every herb, mushroom and hive.",
		base = { STR = 3, AGI = 4, END = 4, PER = 5, FIN = 5 },
		growth = { STR = 0.4, AGI = 0.6, END = 0.5, PER = 0.8, FIN = 0.8 },
		skills = { Hunting = 0.9, Foraging = 1.3, Fishing = 1.0, Woodcutting = 0.9 },
		focus = "Forage",
		kit = { Weapon = "quarterstaff", Tool = "sickle", Body = "padded_tunic" },
		perks = { "green_fingers", "gentle_hands", "herbalist", "pack_mule" },
		color = { 150, 120, 60 },
	},
	{
		id = "Angler", name = "Angler", desc = "Patient by the water, steady of hand.",
		base = { STR = 3, AGI = 3, END = 4, PER = 6, FIN = 5 },
		growth = { STR = 0.4, AGI = 0.4, END = 0.6, PER = 0.9, FIN = 0.7 },
		skills = { Hunting = 0.9, Foraging = 1.0, Fishing = 1.3, Woodcutting = 0.9 },
		focus = "Fish",
		kit = { Weapon = "hunting_knife", Tool = "fishing_rod", Body = "padded_tunic" },
		perks = { "river_reader", "steady_line", "net_caster", "early_riser" },
		color = { 60, 110, 170 },
	},
	{
		id = "Warden", name = "Warden", desc = "Shield of the party. Fells trees and carries the load.",
		base = { STR = 6, AGI = 2, END = 7, PER = 3, FIN = 2 },
		growth = { STR = 0.9, AGI = 0.3, END = 1.0, PER = 0.4, FIN = 0.2 },
		skills = { Hunting = 0.9, Foraging = 0.9, Fishing = 0.9, Woodcutting = 1.3 },
		focus = "Chop",
		kit = { Weapon = "rusty_sword", OffHand = "wooden_shield", Tool = "hatchet", Body = "padded_tunic" },
		perks = { "timber", "broad_back", "iron_hide", "rally" },
		color = { 140, 70, 60 },
	},
}

local byId: { [string]: Class } = {}
for _, c in list do
	byId[c.id] = c
end
return { list = list, byId = byId }
