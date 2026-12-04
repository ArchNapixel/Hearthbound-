-- Run: luau tests/combat.test.luau   (combat math + Lost Pack split; no Studio needed)
local Combat = require("../src/shared/Expedition/Combat")

local seed = 777
local function rng()
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end
local function const(v)
	return function()
		return v
	end
end

-- Dodge: rng below dodge chance always dodges, for 0 damage.
local h = Combat.roll(const(0.05), { attack = 20, crit = 0.5 }, { defense = 0, dodge = 0.1 })
assert(h.dodged and h.damage == 0, "dodge")

-- No dodge, no crit, mid spread (rng 0.5 -> x1.0): 20 attack vs 0 DEF = 20; vs 50 DEF = 10.
h = Combat.roll(const(0.5), { attack = 20, crit = 0 }, { defense = 0, dodge = 0 })
assert(not h.dodged and not h.crit and h.damage == 20, "plain hit " .. h.damage)
h = Combat.roll(const(0.5), { attack = 20, crit = 0 }, { defense = 50, dodge = 0 })
assert(h.damage == 10, "armor halves at 50 DEF " .. h.damage)

-- Crit multiplies: rng 0.5 < crit 0.9 -> 20 * 1.75 = 35.
h = Combat.roll(const(0.5), { attack = 20, crit = 0.9 }, { defense = 0, dodge = 0 })
assert(h.crit and h.damage == 35, "crit " .. h.damage)

-- A landed hit always does at least 1, even into huge defense.
h = Combat.roll(const(0.5), { attack = 1, crit = 0 }, { defense = 10000, dodge = 0 })
assert(h.damage == 1, "min damage")

-- Statistical: dodge rate and mean damage over many rolls.
local dodges, total, n = 0, 0, 20000
for _ = 1, n do
	local r = Combat.roll(rng, { attack = 20, crit = 0.1 }, { defense = 10, dodge = 0.2 })
	if r.dodged then
		dodges += 1
	else
		total += r.damage
	end
end
local rate = dodges / n
assert(math.abs(rate - 0.2) < 0.02, "dodge rate " .. rate)
local mean = total / (n - dodges)
-- expected: 20 * (1 + 0.1 * 0.75) * 50/60 ~= 17.9
assert(math.abs(mean - 17.9) < 0.6, "mean damage " .. mean)

-- Attack interval: faster with AGI, floored.
assert(Combat.attackInterval(0) == 1.6)
assert(Combat.attackInterval(100) == 0.8)
assert(Combat.attackInterval(1000) == 0.8)

-- Stances and the Coward trait (flee mod 0.3).
assert(Combat.shouldFlee(10, 100, "Evasive", 0), "evasive always flees when hit")
assert(not Combat.shouldFlee(30, 100, "Defensive", 0), "defensive holds at 30%")
assert(Combat.shouldFlee(25, 100, "Defensive", 0), "defensive flees at 25%")
assert(Combat.shouldFlee(50, 100, "Defensive", 0.3), "coward flees at 55%")
assert(not Combat.shouldFlee(15, 100, "Aggressive", 0), "aggressive holds at 15%")
assert(not Combat.shouldFlee(0, 100, "Aggressive", 0.3), "downed does not flee")
assert(Combat.engages("Aggressive", false, 0), "aggressive hunts")
assert(not Combat.engages("Aggressive", false, 0.3), "coward never starts a fight")
assert(Combat.engages("Aggressive", true, 0.3), "coward fights back")
assert(not Combat.engages("Defensive", false, 0) and Combat.engages("Defensive", true, 0), "defensive")
assert(not Combat.engages("Evasive", true, 0), "evasive never fights")

-- Lost Pack split: exactly round(30%) of the item count drops; nothing is created or lost.
local function count(list)
	local c = 0
	for _, s in list do
		c += s.n
	end
	return c
end
local bag = {
	{ id = "thyme", q = 3, n = 7 },
	{ id = "rabbit", q = 2, n = 1 },
	{ id = "apple", q = 4, n = 3 },
	{ id = "berry", q = 3, n = 2 },
}
local kept, dropped = Combat.splitBag(bag, 0.3)
assert(count(dropped) == 4, "drops round(13 * 0.3) = 4, got " .. count(dropped)) -- 3.9 -> 4
assert(count(kept) + count(dropped) == 13, "conserves items")
assert(bag[1].n == 7, "input untouched")
-- floors: thyme 2 (2.1), apple 0 (0.9), berry 0 (0.6), rabbit 0 (0.3) -> 2; remainder goes to apple then berry.
local byId = {}
for _, s in dropped do
	byId[s.id] = s.n
end
assert(byId.thyme == 2 and byId.apple == 1 and byId.berry == 1 and byId.rabbit == nil, "largest remainders")
for _, s in kept do
	assert(s.n > 0, "no empty stacks kept")
end
-- Single item: round(0.3) = 0 drops; 2 items: round(0.6) = 1.
kept, dropped = Combat.splitBag({ { id = "x", n = 1 } }, 0.3)
assert(count(dropped) == 0 and count(kept) == 1)
kept, dropped = Combat.splitBag({ { id = "x", n = 1 }, { id = "y", n = 1 } }, 0.3)
assert(count(dropped) == 1 and dropped[1].id == "x", "tie -> earlier stack")
kept, dropped = Combat.splitBag({}, 0.3)
assert(#kept == 0 and #dropped == 0)
-- Random bags: always exact and conserving.
for _ = 1, 500 do
	local b = {}
	for i = 1, 1 + math.floor(rng() * 8) do
		b[i] = { id = "i" .. i, n = 1 + math.floor(rng() * 20) }
	end
	local k, d = Combat.splitBag(b, 0.3)
	local t = count(b)
	assert(count(d) == math.floor(t * 0.3 + 0.5) and count(k) + count(d) == t, "random split")
end

-- Injury: bench rebase and restorative dishes.
local now = 1000
local untilT = now + 600
local benched = Combat.rebaseInjury(untilT, now, 1, Combat.BENCH_RECOVERY)
assert(benched == now + 400, "bench recovers 1.5x faster")
assert(Combat.rebaseInjury(benched, now, Combat.BENCH_RECOVERY, 1) == untilT, "round trip")
assert(Combat.rebaseInjury(500, now, 1, 1.5) == 500, "healed stays healed")
assert(Combat.treat(untilT, now, "S") == now + 240, "S dish cuts 60%")
assert(Combat.treat(untilT, now, "F") == now + 540, "F dish cuts 10%")

-- Drops: chance 1 always drops within min..max; chance 0 never.
for _ = 1, 100 do
	local d = Combat.rollDrops(rng, { { kind = "Material", id = "a", chance = 1, min = 1, max = 3 }, { kind = "Ingredient", id = "b", chance = 0, min = 1, max = 1 } })
	assert(#d == 1 and d[1].id == "a" and d[1].n >= 1 and d[1].n <= 3, "drops")
end

print("combat tests passed")
