--!strict
-- Thornwood Vale monsters (P5). Data only: MonsterService spawns them near parties (per-zone caps
-- in Data/Zones `monsters`), combat math lives in Expedition/Combat.luau.
--   hp/attack/defense/crit/dodge: same meaning as adventurer derived stats
--   speed: studs/s · aggro: radius at which it notices an adventurer · leash: max distance from its
--   spawn point before it gives up and walks home (healing fully) · interval: seconds between attacks
--   xp: character XP for every adventurer still standing in the party that kills it
--   drops: each rolled independently. kind "Ingredient" -> party bag (counts toward carry weight),
--          "Material" -> exp.materials (crafting, P9), "Consumable" -> profile.consumables
--   asset: Data/Assets name (AnimationController-ready model); greybox: stand-in when it has no id

export type Drop = { kind: string, id: string, chance: number, min: number, max: number }
export type Def = {
	id: string,
	name: string,
	asset: string,
	level: number,
	hp: number,
	attack: number,
	defense: number,
	crit: number,
	dodge: number,
	speed: number,
	aggro: number,
	leash: number,
	interval: number,
	xp: number,
	drops: { Drop },
	greybox: { size: Vector3, color: Color3, shape: string }, -- shape: "Ball" | "Block"
}

local list: { Def } = {
	{
		id = "slime", name = "Meadow Slime", asset = "Monsters.Slime", level = 2,
		hp = 36, attack = 7, defense = 2, crit = 0.03, dodge = 0.02, speed = 7, aggro = 22, leash = 70, interval = 2.2, xp = 10,
		drops = {
			{ kind = "Ingredient", id = "slime_gel", chance = 0.8, min = 1, max = 2 },
			{ kind = "Material", id = "slime_core", chance = 0.25, min = 1, max = 1 },
			{ kind = "Consumable", id = "recipe_scrap", chance = 0.08, min = 1, max = 1 },
		},
		greybox = { size = Vector3.new(4, 3, 4), color = Color3.fromRGB(120, 210, 110), shape = "Ball" },
	},
	{
		id = "wolf", name = "Grey Wolf", asset = "Monsters.Wolf", level = 10,
		hp = 110, attack = 18, defense = 8, crit = 0.1, dodge = 0.08, speed = 15, aggro = 34, leash = 110, interval = 1.6, xp = 40,
		drops = {
			{ kind = "Material", id = "wolf_pelt", chance = 0.6, min = 1, max = 1 },
			{ kind = "Material", id = "wolf_fang", chance = 0.35, min = 1, max = 2 },
			{ kind = "Consumable", id = "recipe_scrap", chance = 0.12, min = 1, max = 1 },
		},
		greybox = { size = Vector3.new(2.5, 3, 6), color = Color3.fromRGB(120, 120, 125), shape = "Block" },
	},
	{
		id = "giant_wasp", name = "Giant Wasp", asset = "Monsters.GiantWasp", level = 9,
		hp = 70, attack = 15, defense = 4, crit = 0.15, dodge = 0.2, speed = 13, aggro = 28, leash = 90, interval = 1.8, xp = 34,
		drops = {
			{ kind = "Material", id = "wasp_stinger", chance = 0.5, min = 1, max = 1 },
			{ kind = "Ingredient", id = "honey", chance = 0.35, min = 1, max = 1 },
			{ kind = "Consumable", id = "recipe_scrap", chance = 0.12, min = 1, max = 1 },
		},
		greybox = { size = Vector3.new(3, 2.5, 3), color = Color3.fromRGB(230, 190, 40), shape = "Ball" },
	},
	{
		id = "river_crab", name = "River Crab", asset = "Monsters.RiverCrab", level = 11,
		hp = 130, attack = 14, defense = 14, crit = 0.05, dodge = 0.03, speed = 8, aggro = 20, leash = 70, interval = 2.0, xp = 38,
		drops = {
			{ kind = "Ingredient", id = "river_crab", chance = 0.9, min = 1, max = 2 },
			{ kind = "Material", id = "crab_shell", chance = 0.5, min = 1, max = 1 },
			{ kind = "Consumable", id = "recipe_scrap", chance = 0.1, min = 1, max = 1 },
		},
		greybox = { size = Vector3.new(5, 2, 4), color = Color3.fromRGB(200, 80, 60), shape = "Block" },
	},
	-- Old Grove (T3). Curve: hp ~ 11*level + 15, attack ~ 1.3*level + 4.
	{
		id = "grove_wisp", name = "Grove Wisp", asset = "Monsters.GroveWisp", level = 20,
		hp = 190, attack = 30, defense = 8, crit = 0.12, dodge = 0.28, speed = 17, aggro = 30, leash = 100, interval = 1.5, xp = 80,
		drops = {
			{ kind = "Ingredient", id = "wisp_nectar", chance = 0.7, min = 1, max = 1 },
			{ kind = "Material", id = "wisp_dust", chance = 0.4, min = 1, max = 1 },
			{ kind = "Consumable", id = "recipe_scrap", chance = 0.12, min = 1, max = 1 },
		},
		greybox = { size = Vector3.new(2.5, 2.5, 2.5), color = Color3.fromRGB(170, 230, 255), shape = "Ball" },
	},
	{
		id = "mossback_bear", name = "Mossback Bear", asset = "Monsters.MossbackBear", level = 26,
		hp = 360, attack = 38, defense = 24, crit = 0.06, dodge = 0.02, speed = 9, aggro = 24, leash = 90, interval = 2.4, xp = 110,
		drops = {
			{ kind = "Ingredient", id = "bear_haunch", chance = 0.85, min = 1, max = 2 },
			{ kind = "Material", id = "bear_pelt", chance = 0.5, min = 1, max = 1 },
			{ kind = "Consumable", id = "recipe_scrap", chance = 0.1, min = 1, max = 1 },
		},
		greybox = { size = Vector3.new(5, 5, 8), color = Color3.fromRGB(70, 100, 60), shape = "Block" },
	},
}

-- Display names for crafting materials (stored in profile.materials; the Blacksmith uses them in P9).
local materials: { [string]: string } = {
	slime_core = "Slime Core",
	wolf_pelt = "Wolf Pelt",
	wolf_fang = "Wolf Fang",
	wasp_stinger = "Wasp Stinger",
	crab_shell = "Crab Shell",
	wisp_dust = "Wisp Dust",
	bear_pelt = "Mossback Pelt",
}

local byId: { [string]: Def } = {}
for _, m in list do
	byId[m.id] = m
end
return { list = list, byId = byId, materials = materials }
