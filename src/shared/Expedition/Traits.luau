--!strict
-- Monster traits and boss scripts as data: pure numbers and timers, no Roblox APIs
-- (tests/traits.test.luau runs it under the luau CLI). MonsterService feeds it the world
-- (allies near, summons alive) and carries out the events it returns.
--
-- A monster's rules = the rules of each named trait (TRAITS below) + def.script. A rule is a table:
--   t = "passive"  numbers that change the monster all the time:
--        warband=x    +x attack per other orc within 20 studs (max +15%)      packBond=x  same, per same-kind monster (max +20%)
--        drain=x      heals x of the damage it deals                           spectral=x  ignores x of the target's defence
--        thorns=x, thornsCap=n   reflects x of damage taken (at most n)
--        regen=x      heals x of max HP per second (needs="kind": only while that kind of add is alive;
--                     breakDmg=x, breakFor=s: stops for s seconds after taking x of max HP within 3 s)
--        ward=x, wardKind, wardMin   takes x times the damage while wardMin adds of that kind are alive
--   t = "start"    first attack of a fight: mult=x damage, free=n extra attacks, fx={status, secs} on the target
--   t = "hit"      on each landed hit: p=chance or n=every nth hit; fx={status, secs}; mult=x damage on those hits
--   t = "every"    each s seconds: act = ...
--   t = "hp"       once, when HP falls to at (fraction): act = ...
--   t = "death"    on lethal damage: act = "reassemble" (rises once after delay at hp fraction) or "puff"
-- Acts: summon{kind,n,cap}  pulse{dmg,r,fx}  hex{n,fx}  bomb{mult}  strike{mult,fx}  buff{who,atk,dur,r}
--       healAlly{frac,r}  blast{mult,r}  puff{r,fx}  enrage{atk,int}  harden{def,dur,heal}  untarget{dur,heal,nextMult}
-- Statuses (fx = { name, seconds }): slow, stagger, poison, bleed.
-- ponytail: the trait numbers are Claude's own (the original trait sheet isn't in the repo); tune here.

local Traits = {}

export type Rule = { [string]: any }

local TRAITS: { [string]: { Rule } } = {
	Rabble = {}, -- spawns in groups (Monsters.group)
	Warband = { { t = "passive", warband = 0.05 } },
	Ranged = { { t = "start", free = 2 } },
	["Dirty Trick"] = { { t = "hit", p = 0.25, fx = { "slow", 3 } } },
	["Death Puff"] = { { t = "death", act = "puff", r = 6, fx = { "slow", 3 } } },
	Web = { { t = "start", fx = { "slow", 6 } } },
	Drain = { { t = "passive", drain = 0.3 } },
	Blast = { { t = "hp", at = 0.3, act = "blast", r = 6, mult = 1.5 } },
	Hex = { { t = "every", s = 8, act = "hex", n = 1, fx = { "slow", 4 } } },
	["Mend Ally"] = { { t = "every", s = 6, act = "healAlly", frac = 0.12, r = 12 } },
	Reassemble = { { t = "death", act = "reassemble", delay = 4, hp = 0.3 } },
	Spectral = { { t = "passive", spectral = 0.5 } },
	["War Cry"] = { { t = "every", s = 10, act = "buff", who = "orc_", atk = 0.15, dur = 6, r = 20 } },
	Dust = { { t = "hit", p = 0.25, fx = { "slow", 3 } } },
	Sting = { { t = "hit", p = 0.35, fx = { "poison", 5 } } },
	Pounce = { { t = "start", mult = 1.8 } },
	["Pack Bond"] = { { t = "passive", packBond = 0.1 } },
	Bite = { { t = "hit", p = 0.3, fx = { "bleed", 4 } } },
	Charge = { { t = "start", mult = 1.6 } },
	Ambush = { { t = "start", mult = 2 } },
	["Water Dash"] = { { t = "start", mult = 1.5 } },
	Maul = { { t = "hit", n = 3, mult = 1.5 } },
	Enrage = { { t = "hp", at = 0.3, act = "enrage", atk = 0.3, int = 0.8 } },
	Thorns = { { t = "passive", thorns = 0.1, thornsCap = 10 } },
	Mend = { { t = "passive", regen = 0.008 } },
	Harden = { { t = "hp", at = 0.6, act = "harden", def = 0.5, dur = 8 } },
	Daze = { { t = "hit", p = 0.2, fx = { "stagger", 2 } } },
	["Spore Cloud"] = { { t = "every", s = 8, act = "pulse", dmg = 0.3, r = 8, fx = { "poison", 4 } } },
}
Traits.TRAITS = TRAITS

export type State = {
	hits: number,
	started: boolean,
	fired: { [number]: boolean },
	nextEvery: { [number]: number },
	atkPerm: number,
	intMult: number,
	atkBuff: number,
	atkBuffUntil: number,
	defBuff: number,
	defUntil: number,
	invulnUntil: number,
	nextMult: number?,
	deadUntil: number?,
	reviveHp: number,
	reassembled: boolean,
	dmgLog: { { number } },
	regenBreakUntil: number,
	allies: number, -- set by MonsterService: other orcs / same-kind monsters near
	kin: number,
	owned: { [string]: number }, -- live adds this monster called, by kind
}

function Traits.newState(): State
	return {
		hits = 0, started = false, fired = {}, nextEvery = {}, atkPerm = 0, intMult = 1, atkBuff = 0, atkBuffUntil = 0, defBuff = 0, defUntil = 0,
		invulnUntil = 0, nextMult = nil, deadUntil = nil, reviveHp = 0.3, reassembled = false, dmgLog = {}, regenBreakUntil = 0, allies = 0, kin = 0, owned = {},
	}
end

local cache: { [string]: { Rule } } = {}
-- All rules for a monster def: its traits first, then its own script.
function Traits.rules(def: any): { Rule }
	local c = cache[def.id]
	if c then
		return c
	end
	local out: { Rule } = {}
	for _, name in def.traits or {} do
		local t = TRAITS[name]
		assert(t, "unknown trait " .. tostring(name))
		for _, r in t do
			table.insert(out, r)
		end
	end
	for _, r in def.script or {} do
		table.insert(out, r)
	end
	cache[def.id] = out
	return out
end

local function passive(m: any, key: string): any
	for _, r in Traits.rules(m.def) do
		if r.t == "passive" and r[key] ~= nil then
			return r
		end
	end
	return nil
end

-- A monster that is dead-and-waiting-to-rise or inside an untargetable window can't be hit.
function Traits.untargetable(m: any, now: number): boolean
	return now < m.st.invulnUntil or m.st.deadUntil ~= nil
end

-- Effective (attack, interval, defence) right now.
function Traits.mods(m: any, now: number): (number, number, number)
	local st: State = m.st
	local def = m.def
	local bonus = st.atkPerm + (if now < st.atkBuffUntil then st.atkBuff else 0)
	local wb = passive(m, "warband")
	if wb then
		bonus += math.min(0.15, wb.warband * st.allies)
	end
	local pb = passive(m, "packBond")
	if pb then
		bonus += math.min(0.2, pb.packBond * st.kin)
	end
	local defense = def.defense * (1 + (if now < st.defUntil then st.defBuff else 0))
	return def.attack * (1 + bonus), def.interval * st.intMult, defense
end

-- Fraction of the target's defence this monster ignores.
function Traits.spectral(m: any): number
	local r = passive(m, "spectral")
	return if r then r.spectral else 0
end

-- Called when the monster is about to attack. Returns (damage multiplier, free extra attacks, statuses for the target).
function Traits.beforeAttack(m: any): (number, number, { any })
	local st: State = m.st
	local mult, free, fx = 1, 0, {}
	if not st.started then
		st.started = true
		for _, r in Traits.rules(m.def) do
			if r.t == "start" then
				mult *= r.mult or 1
				free += r.free or 0
				if r.fx then
					table.insert(fx, r.fx)
				end
			end
		end
	end
	if st.nextMult then
		mult *= st.nextMult
		st.nextMult = nil
	end
	st.hits += 1
	for _, r in Traits.rules(m.def) do
		if r.t == "hit" and r.n and st.hits % r.n == 0 then
			mult *= r.mult or 1
		end
	end
	return mult, free, fx
end

-- Called after an attack landed for `damage`. Returns (statuses to apply, HP to heal).
function Traits.afterHit(m: any, rng: () -> number, damage: number): ({ any }, number)
	local st: State = m.st
	local fx, heal = {}, 0
	for _, r in Traits.rules(m.def) do
		if r.t == "hit" and r.fx then
			if (r.p and rng() < r.p) or (r.n and st.hits % r.n == 0) then
				table.insert(fx, r.fx)
			end
		elseif r.t == "passive" and r.drain then
			heal += damage * r.drain
		end
	end
	return fx, heal
end

-- Damage that actually lands (ward and untargetable windows).
function Traits.incoming(m: any, damage: number, now: number): number
	if Traits.untargetable(m, now) then
		return 0
	end
	local w = passive(m, "ward")
	if w and (m.st.owned[w.wardKind] or 0) >= w.wardMin then
		return damage * w.ward
	end
	return damage
end

local function frac(m: any): number
	return m.hp / m.def.hp
end

-- Applies self-only acts and returns the acts MonsterService must carry out.
local function fire(m: any, r: Rule, now: number, out: { any })
	local st: State = m.st
	local a = r.act
	if a == "enrage" then
		st.atkPerm += r.atk or 0
		st.intMult *= r.int or 1
	elseif a == "harden" then
		st.defBuff, st.defUntil = r.def or 0.5, now + (r.dur or 6)
		m.hp = math.min(m.def.hp, m.hp + m.def.hp * (r.heal or 0))
	elseif a == "untarget" then
		st.invulnUntil = now + (r.dur or 3)
		st.nextMult = r.nextMult
		m.hp = math.min(m.def.hp, m.hp + m.def.hp * (r.heal or 0))
	else
		table.insert(out, r)
	end
end

-- After the monster took `damage`: returns (damage reflected at the attacker, acts to carry out).
function Traits.afterDamaged(m: any, damage: number, now: number): (number, { any })
	local st: State = m.st
	local out: { any } = {}
	local reflect = 0
	local th = passive(m, "thorns")
	if th then
		reflect = math.min(th.thornsCap or math.huge, damage * th.thorns)
	end
	local rg = passive(m, "regen")
	if rg and rg.breakDmg then
		table.insert(st.dmgLog, { now, damage })
		local sum, keep = 0, {}
		for _, e in st.dmgLog do
			if now - e[1] <= 3 then
				sum += e[2]
				table.insert(keep, e)
			end
		end
		st.dmgLog = keep
		if sum >= rg.breakDmg * m.def.hp then
			st.regenBreakUntil = now + (rg.breakFor or 6)
		end
	end
	for i, r in Traits.rules(m.def) do
		if r.t == "hp" and not st.fired[i] and frac(m) <= r.at and m.hp > 0 then
			st.fired[i] = true
			fire(m, r, now, out)
		end
	end
	return reflect, out
end

-- Lethal damage. Returns (rises again?, acts to carry out). A reassembling monster stays as an inert corpse until it rises.
function Traits.onDeath(m: any, now: number): (boolean, { any })
	local st: State = m.st
	local out: { any } = {}
	for _, r in Traits.rules(m.def) do
		if r.t == "death" then
			if r.act == "reassemble" and not st.reassembled then
				st.reassembled = true
				st.deadUntil = now + (r.delay or 4)
				st.reviveHp = r.hp or 0.3
				return true, {}
			elseif r.act ~= "reassemble" then
				table.insert(out, r)
			end
		end
	end
	return false, out
end

-- Periodic work: regeneration, rising again, and `every` rules. Returns acts to carry out.
function Traits.tick(m: any, now: number, dt: number): { any }
	local st: State = m.st
	local out: { any } = {}
	if st.deadUntil and now >= st.deadUntil then
		st.deadUntil = nil
		m.hp = m.def.hp * st.reviveHp
		return out
	end
	if st.deadUntil then
		return out
	end
	local rg = passive(m, "regen")
	if rg and now >= st.regenBreakUntil and (not rg.needs or (st.owned[rg.needs] or 0) > 0) then
		m.hp = math.min(m.def.hp, m.hp + m.def.hp * rg.regen * dt)
	end
	for i, r in Traits.rules(m.def) do
		if r.t == "every" then
			local nx = st.nextEvery[i] or (now + r.s)
			st.nextEvery[i] = nx
			if now >= nx then
				st.nextEvery[i] = now + r.s
				if r.act == "summon" and r.cap and (st.owned[r.kind] or 0) >= r.cap then
					continue
				end
				fire(m, r, now, out)
			end
		elseif r.t == "hp" and not st.fired[i] and frac(m) <= r.at then
			st.fired[i] = true
			fire(m, r, now, out)
		end
	end
	return out
end

return Traits
