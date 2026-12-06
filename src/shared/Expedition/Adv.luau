--!strict
-- Pure adventurer math: stats, derived stats, XP curves, perks, gathering rolls, recruit and gear
-- generation. No Roblox APIs: content tables and an rng function (() -> [0,1)) are passed in,
-- so tests/adv.test.luau runs it under the plain luau CLI.

local Adv = {}

Adv.STATS = { "STR", "AGI", "END", "PER", "FIN" }
Adv.SKILLS = { "Hunting", "Foraging", "Fishing", "Woodcutting" }
Adv.SLOTS = { "Weapon", "OffHand", "Head", "Body", "Legs", "Boots", "Accessory1", "Accessory2", "Tool" }
Adv.MAX_LEVEL = 30
Adv.MAX_SKILL = 20
Adv.FOCUS_SKILL = { Hunt = "Hunting", Forage = "Foraging", Fish = "Fishing", Chop = "Woodcutting", Lair = "Hunting" }
Adv.STAT_MODS = { STR = true, AGI = true, END = true, PER = true, FIN = true }

-- points: total starting stat points; traits: trait count range; fee/wage in gold (wage per tavern day).
Adv.RARITY = {
	Common = { w = 60, points = { 18, 22 }, traits = { 1, 1 }, fee = 40, wage = 5 },
	Uncommon = { w = 28, points = { 22, 26 }, traits = { 1, 2 }, fee = 90, wage = 12 },
	Rare = { w = 10, points = { 26, 30 }, traits = { 2, 2 }, fee = 200, wage = 25 },
	Epic = { w = 2, points = { 30, 34 }, traits = { 2, 3 }, fee = 450, wage = 50 },
}
Adv.RARITY_ORDER = { "Common", "Uncommon", "Rare", "Epic" }

export type Rng = () -> number
export type Defs = {
	classes: { [string]: any },
	traits: { [string]: any },
	traitList: { any },
	perks: { [string]: any },
	generalPerks: { string },
	gear: { [string]: any },
	rarities: { [string]: any },
	names: { first: { string }, last: { string } },
}
export type Derived = {
	hp: number,
	attack: number,
	defense: number,
	crit: number,
	dodge: number,
	moveSpeed: number,
	carry: number,
	gatherPower: { [string]: number },
	gatherSpeed: { [string]: number },
	staminaUse: number,
	hungerRate: number,
	moraleDecay: number,
	rationMorale: number,
	quality: { [string]: number },
	yield: { [string]: number },
}

function Adv.int(rng: Rng, a: number, b: number): number
	return a + math.floor(rng() * (b - a + 1))
end

function Adv.pick<T>(rng: Rng, list: { T }): T
	return list[Adv.int(rng, 1, #list)]
end

-- Character XP needed for the next level: 50 * L^1.6 (Lv1->2: 50, Lv10: ~1990, Lv29: ~11,000).
function Adv.xpToNext(level: number): number
	return math.floor(50 * level ^ 1.6)
end

-- Gathering skill XP for the next skill level: 20 * S^1.5 (S1: 20, S10: ~632, S19: ~1656).
function Adv.skillXpToNext(level: number): number
	return math.floor(20 * level ^ 1.5)
end

-- Sum of trait and perk modifiers.
function Adv.mods(a: any, defs: Defs): { [string]: number }
	local m: { [string]: number } = {}
	local function add(src: { [string]: number })
		for k, v in src do
			m[k] = (m[k] or 0) + v
		end
	end
	for _, t in a.traits do
		local d = defs.traits[t]
		if d then
			add(d.mods)
		end
	end
	for _, p in a.perks do
		local d = defs.perks[p]
		if d then
			add(d.mods)
		end
	end
	return m
end

-- Base stats + gear stats/rolls + trait/perk stat mods. gearOf resolves an equipped gear uid.
function Adv.totals(a: any, defs: Defs, gearOf: (string) -> any?): ({ [string]: number }, { [string]: number }, { attack: number, defense: number, tools: { [string]: number } })
	local stats: { [string]: number } = {}
	for _, s in Adv.STATS do
		stats[s] = a.stats[s] or 0
	end
	local g = { attack = 0, defense = 0, tools = {} :: { [string]: number } }
	for _, uid in a.equipment do
		local item = gearOf(uid)
		local def = item and defs.gear[item.id]
		if item and def then
			for k, v in def.stats do
				stats[k] = (stats[k] or 0) + v
			end
			for k, v in item.rolls do
				stats[k] = (stats[k] or 0) + v
			end
			g.attack += def.attack or 0
			g.defense += def.defense or 0
			if def.tool then
				g.tools[def.tool.skill] = math.max(g.tools[def.tool.skill] or 0, def.tool.power)
			end
		end
	end
	local m = Adv.mods(a, defs)
	for k, v in m do
		if Adv.STAT_MODS[k] then
			stats[k] += v
		end
	end
	return stats, m, g
end

function Adv.derived(a: any, defs: Defs, gearOf: (string) -> any?): Derived
	local s, m, g = Adv.totals(a, defs, gearOf)
	local class = defs.classes[a.class]
	local gp: { [string]: number } = {}
	local gs: { [string]: number } = {}
	local q: { [string]: number } = {}
	local y: { [string]: number } = {}
	for _, skill in Adv.SKILLS do
		local lvl = (a.skills[skill] and a.skills[skill].level) or 1
		local affinity = (class and class.skills[skill]) or 1
		-- Power: perception finds the good stuff, finesse extracts it, skill and tools multiply both.
		gp[skill] = (s.PER * 0.5 + s.FIN * 0.5 + lvl * 2 + (g.tools[skill] or 0)) * affinity
		gs[skill] = (1 + s.AGI * 0.01 + s.FIN * 0.01 + lvl * 0.03) * math.max(0.2, 1 + (m.gatherSpeed or 0))
		q[skill] = (m.quality or 0) + (m["quality_" .. skill] or 0)
		y[skill] = m["yield_" .. skill] or 0
	end
	return {
		hp = 50 + s.END * 8 + a.level * 4,
		attack = 5 + s.STR * 2 + g.attack,
		defense = s.END * 1.5 + g.defense,
		crit = math.min(0.5, 0.05 + s.FIN * 0.004),
		dodge = math.min(0.4, s.AGI * 0.004),
		moveSpeed = math.min(24, (12 + s.AGI * 0.15) * (1 + (m.moveSpeed or 0))),
		carry = (15 + s.STR * 1.5) * (1 + (m.carry or 0)),
		gatherPower = gp,
		gatherSpeed = gs,
		staminaUse = math.max(0.2, 1 + (m.staminaUse or 0)),
		hungerRate = math.max(0.2, 1 + (m.hungerRate or 0)),
		moraleDecay = math.max(0, 1 + (m.moraleDecay or 0)),
		rationMorale = 1 + (m.rationMorale or 0),
		quality = q,
		yield = y,
	}
end

-- Adds character XP; applies class auto-growth, +3 free points per level and a perk flag every 5.
function Adv.addXp(a: any, xp: number, defs: Defs): number
	local m = Adv.mods(a, defs)
	a.xp += xp * (1 + (m.xp or 0))
	local gained = 0
	local class = defs.classes[a.class]
	while a.level < Adv.MAX_LEVEL and a.xp >= Adv.xpToNext(a.level) do
		a.xp -= Adv.xpToNext(a.level)
		a.level += 1
		a.statPoints += 3
		if class then
			for k, v in class.growth do
				a.stats[k] = (a.stats[k] or 0) + v
			end
		end
		if a.level % 5 == 0 then
			a.pendingPerk = true
		end
		gained += 1
	end
	if a.level >= Adv.MAX_LEVEL then
		a.xp = 0
	end
	return gained
end

function Adv.addSkillXp(a: any, skill: string, xp: number, defs: Defs): number
	local m = Adv.mods(a, defs)
	local sp = a.skills[skill]
	if not sp then
		sp = { level = 1, xp = 0 }
		a.skills[skill] = sp
	end
	sp.xp += xp * (1 + (m.xp or 0))
	local gained = 0
	while sp.level < Adv.MAX_SKILL and sp.xp >= Adv.skillXpToNext(sp.level) do
		sp.xp -= Adv.skillXpToNext(sp.level)
		sp.level += 1
		gained += 1
	end
	if sp.level >= Adv.MAX_SKILL then
		sp.xp = 0
	end
	return gained
end

-- Three perk choices: two from the class pool and one general, excluding owned perks.
-- Deterministic per level so re-opening the picker shows the same options.
function Adv.perkOptions(a: any, defs: Defs): { string }
	local class = defs.classes[a.class]
	local owned: { [string]: boolean } = {}
	for _, p in a.perks do
		owned[p] = true
	end
	local out = {}
	local pool = {}
	for _, p in (class and class.perks or {}) :: { string } do
		if not owned[p] then
			table.insert(pool, p)
		end
	end
	local start = (a.level // 5) % math.max(1, #pool)
	for i = 0, 1 do
		local p = pool[((start + i) % math.max(1, #pool)) + 1]
		if p and not table.find(out, p) then
			table.insert(out, p)
		end
	end
	for i = 0, #defs.generalPerks - 1 do
		local p = defs.generalPerks[((a.level // 5 + i) % #defs.generalPerks) + 1]
		if not owned[p] then
			table.insert(out, p)
			break
		end
	end
	return out
end

-- One gather: weighted pick from the loot table, yield scaled by power and yield mods,
-- quality = tier baseline + power above the tier's expectation (6 per tier) + mods + noise.
function Adv.rollGather(rng: Rng, lt: any, power: number, tier: number, qualityMod: number, yieldMod: number): { id: string, q: number, n: number }
	local total = 0
	for _, e in lt.entries do
		total += e.w
	end
	local r = rng() * total
	local pick = lt.entries[1]
	for _, e in lt.entries do
		r -= e.w
		if r <= 0 then
			pick = e
			break
		end
	end
	local base = Adv.int(rng, pick.min, pick.max)
	local n = math.max(1, math.floor(base * (1 + power / 40) * (1 + yieldMod) + rng()))
	local qRaw = 1.5 + tier + (power - 6 * tier) / 15 + qualityMod + (rng() - 0.5) * 1.2
	local q = math.clamp(math.floor(qRaw + 0.5), 1, 5)
	return { id = pick.id, q = q, n = n }
end

-- Rarity bonus rolls on random stats.
function Adv.rollGear(rng: Rng, rarity: string, defs: Defs): { [string]: number }
	local r = defs.rarities[rarity] or defs.rarities.Common
	local rolls: { [string]: number } = {}
	for _ = 1, r.rolls do
		local stat = Adv.pick(rng, Adv.STATS)
		rolls[stat] = (rolls[stat] or 0) + Adv.int(rng, r.min, r.max)
	end
	return rolls
end

local function weightedRarity(rng: Rng): string
	local total = 0
	for _, k in Adv.RARITY_ORDER do
		total += Adv.RARITY[k].w
	end
	local r = rng() * total
	for _, k in Adv.RARITY_ORDER do
		r -= Adv.RARITY[k].w
		if r <= 0 then
			return k
		end
	end
	return "Common"
end

function Adv.hireFee(a: any): number
	local sum = 0
	for _, s in Adv.STATS do
		sum += a.stats[s] or 0
	end
	return Adv.RARITY[a.rarity].fee + math.floor(sum * 2)
end

-- Generates a level-1 recruit. Stats start at the class base; the rarity's remaining points are
-- spread with probability proportional to the class growth profile.
function Adv.generate(rng: Rng, id: string, defs: Defs, classList: { string }): any
	local rarity = weightedRarity(rng)
	local rd = Adv.RARITY[rarity]
	local classId = Adv.pick(rng, classList)
	local class = defs.classes[classId]
	local stats: { [string]: number } = {}
	local used = 0
	for _, s in Adv.STATS do
		stats[s] = class.base[s]
		used += class.base[s]
	end
	local budget = Adv.int(rng, rd.points[1], rd.points[2]) - used
	local gsum = 0
	for _, s in Adv.STATS do
		gsum += class.growth[s]
	end
	for _ = 1, math.max(0, budget) do
		local r = rng() * gsum
		for _, s in Adv.STATS do
			r -= class.growth[s]
			if r <= 0 then
				stats[s] += 1
				break
			end
		end
	end
	local traits: { string } = {}
	local count = Adv.int(rng, rd.traits[1], rd.traits[2])
	local guard = 0
	while #traits < count and guard < 50 do
		guard += 1
		local t = Adv.pick(rng, defs.traitList)
		-- Higher rarities mostly re-roll negative traits.
		local reroll = not t.good and ((rarity == "Epic" and rng() < 0.8) or (rarity == "Rare" and rng() < 0.5))
		if not reroll and not table.find(traits, t.id) then
			table.insert(traits, t.id)
		end
	end
	local skills = {}
	for _, s in Adv.SKILLS do
		skills[s] = { level = 1, xp = 0 }
	end
	return {
		id = id,
		name = Adv.pick(rng, defs.names.first) .. " " .. Adv.pick(rng, defs.names.last),
		class = classId,
		rarity = rarity,
		level = 1,
		xp = 0,
		statPoints = 0,
		stats = stats,
		skills = skills,
		traits = traits,
		perks = {},
		pendingPerk = false,
		equipment = {},
		stamina = 100,
		morale = 80,
		hunger = 0,
		injuredUntil = 0,
		wage = rd.wage,
		lastPaidDay = 0,
	}
end

return Adv
