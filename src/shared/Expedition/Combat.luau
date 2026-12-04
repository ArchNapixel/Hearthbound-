--!strict
-- Pure combat math (no Roblox APIs; tests/combat.test.luau runs it under the luau CLI).
-- Adventurers use Adv.derived stats (attack, defense, crit, dodge); monsters use Data/Monsters.
-- rng: () -> [0, 1).

local Combat = {}

Combat.CRIT_MULT = 1.75
Combat.ARMOR = 50 -- damage x ARMOR / (ARMOR + defense): 50 DEF halves a hit, never fully blocks
Combat.PAWN_INTERVAL = 1.6 -- seconds between an adventurer's attacks at 0 AGI
Combat.MELEE_RANGE = 6
Combat.BLEED_OUT = 30 -- seconds a downed adventurer lasts before being knocked out
Combat.REVIVE_TIME = 5 -- seconds an ally channels to revive (restarts when the reviver is hit)
Combat.REVIVE_HP = 0.3 -- fraction of max HP after a revive
Combat.INJURY_SECONDS = 600 -- recovery time after a knockout (while in the party lineup)
Combat.BENCH_RECOVERY = 1.5 -- benched adventurers recover this much faster
Combat.LOST_PACK_SHARE = 0.3 -- share of the bag left behind by a full party wipe
Combat.LOST_PACK_SECONDS = 300
Combat.COMBAT_LINGER = 30 -- leaving within this many seconds of combat keeps the party out this long

-- HP fraction at or below which an adventurer flees, by stance (the trait "flee" mod adds to it).
Combat.FLEE_AT = { Aggressive = 0.1, Defensive = 0.25, Evasive = 0.5 }
-- Share of the remaining recovery a restorative dish removes, by grade.
Combat.TREAT_CUT = { S = 0.6, A = 0.5, B = 0.4, C = 0.3, D = 0.2, F = 0.1 }

export type Rng = () -> number
export type Attacker = { attack: number, crit: number }
export type Defender = { defense: number, dodge: number }
export type Hit = { dodged: boolean, crit: boolean, damage: number }

function Combat.mitigate(raw: number, defense: number): number
	return raw * Combat.ARMOR / (Combat.ARMOR + math.max(0, defense))
end

-- One attack: AGI dodge first, then a crit roll, ±15% spread, armor. A landed hit does at least 1.
function Combat.roll(rng: Rng, a: Attacker, d: Defender): Hit
	if rng() < d.dodge then
		return { dodged = true, crit = false, damage = 0 }
	end
	local crit = rng() < a.crit
	local raw = a.attack * (0.85 + rng() * 0.3) * (if crit then Combat.CRIT_MULT else 1)
	return { dodged = false, crit = crit, damage = math.max(1, math.floor(Combat.mitigate(raw, d.defense) + 0.5)) }
end

-- Seconds between an adventurer's attacks (AGI speeds it up, never below 0.8 s).
function Combat.attackInterval(agi: number): number
	return math.max(0.8, Combat.PAWN_INTERVAL / (1 + math.max(0, agi) * 0.01))
end

function Combat.fleeThreshold(stance: string, fleeMod: number): number
	return math.clamp((Combat.FLEE_AT[stance] or Combat.FLEE_AT.Defensive) + fleeMod, 0, 0.9)
end

-- Evasive adventurers run from anything that attacks them; others run once HP is low.
function Combat.shouldFlee(hp: number, maxHp: number, stance: string, fleeMod: number): boolean
	if stance == "Evasive" then
		return true
	end
	return hp > 0 and hp / math.max(1, maxHp) <= Combat.fleeThreshold(stance, fleeMod)
end

-- Whether an adventurer starts a fight. attacked: a monster is hitting it (or, for Defensive,
-- a nearby ally). Evasive never fights; only Aggressive non-cowards go looking for monsters.
function Combat.engages(stance: string, attacked: boolean, fleeMod: number): boolean
	if stance == "Evasive" then
		return false
	end
	if attacked then
		return true
	end
	return stance == "Aggressive" and fleeMod <= 0
end

-- Splits a bag so `share` of the total item count (rounded) is dropped. Each stack drops
-- floor(n * share); the rest of the target goes to the stacks with the largest remainders
-- (earlier stacks win ties). Returns new (kept, dropped) lists; input stacks are not modified.
function Combat.splitBag<T>(bag: { T }, share: number): ({ T }, { T })
	local total = 0
	for _, s in bag :: { any } do
		total += s.n
	end
	local target = math.floor(total * share + 0.5)
	local drops: { number } = {}
	local rest: { { i: number, f: number } } = {}
	local assigned = 0
	for i, s in bag :: { any } do
		local exact = s.n * share
		drops[i] = math.floor(exact)
		assigned += drops[i]
		table.insert(rest, { i = i, f = exact - drops[i] })
	end
	table.sort(rest, function(a, b)
		if a.f ~= b.f then
			return a.f > b.f
		end
		return a.i < b.i
	end)
	for _, r in rest do
		if assigned >= target then
			break
		end
		if drops[r.i] < (bag[r.i] :: any).n then
			drops[r.i] += 1
			assigned += 1
		end
	end
	local kept, dropped = {}, {}
	for i, s in bag :: { any } do
		if s.n - drops[i] > 0 then
			local k = table.clone(s)
			k.n = s.n - drops[i]
			table.insert(kept, k)
		end
		if drops[i] > 0 then
			local d = table.clone(s)
			d.n = drops[i]
			table.insert(dropped, d)
		end
	end
	return kept :: any, dropped :: any
end

-- Injury recovery is a timestamp. Moving an adventurer between the party (rate 1) and the bench
-- (rate BENCH_RECOVERY) rescales the remaining time, so it is never ticked.
function Combat.rebaseInjury(untilT: number, now: number, fromRate: number, toRate: number): number
	if untilT <= now then
		return untilT
	end
	return now + (untilT - now) * fromRate / toRate
end

-- A restorative dish removes a grade-based share of the remaining recovery.
function Combat.treat(untilT: number, now: number, grade: string): number
	if untilT <= now then
		return untilT
	end
	local cut = Combat.TREAT_CUT[grade] or Combat.TREAT_CUT.F
	return now + math.floor((untilT - now) * (1 - cut))
end

-- Rolls a monster's drop list: { { kind, id, n } }.
function Combat.rollDrops(rng: Rng, drops: { { kind: string, id: string, chance: number, min: number, max: number } }): { { kind: string, id: string, n: number } }
	local out = {}
	for _, d in drops do
		if rng() < d.chance then
			table.insert(out, { kind = d.kind, id = d.id, n = d.min + math.floor(rng() * (d.max - d.min + 1)) })
		end
	end
	return out
end

return Combat
