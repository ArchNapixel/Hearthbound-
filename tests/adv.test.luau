-- Run: luau tests/adv.test.luau   (adventurer math; no Studio needed)
local Adv = require("../src/shared/Expedition/Adv")
local Classes = require("../src/shared/Data/Classes")
local Traits = require("../src/shared/Data/Traits")
local Perks = require("../src/shared/Data/Perks")
local Gear = require("../src/shared/Data/Gear")
local Loot = require("../src/shared/Data/LootTables")
local Names = require("../src/shared/Data/Names")

-- Deterministic LCG rng for tests.
local seed = 12345
local function rng()
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end

local defs = {
	classes = Classes.byId, traits = Traits.byId, traitList = Traits.list, perks = Perks.byId,
	generalPerks = Perks.general, gear = Gear.byId, rarities = Gear.rarities, names = Names,
}
local classIds = { "Hunter", "Forager", "Angler", "Warden" }

-- Recruits: valid class, stats within rarity budget, 1-3 distinct traits.
local counts = {}
for i = 1, 400 do
	local a = Adv.generate(rng, "r" .. i, defs, classIds)
	counts[a.rarity] = (counts[a.rarity] or 0) + 1
	local sum = 0
	for _, s in Adv.STATS do sum += a.stats[s] end
	local rd = Adv.RARITY[a.rarity]
	assert(sum >= math.min(rd.points[1], 20) and sum <= rd.points[2] + 1, "stat budget " .. sum .. " " .. a.rarity)
	assert(#a.traits >= 1 and #a.traits <= 3, "trait count")
	assert(Adv.hireFee(a) >= rd.fee)
end
assert(counts.Common > counts.Uncommon and counts.Uncommon > (counts.Rare or 0), "rarity weights")

-- Levelling: +3 points per level, perk flag at 5, growth applied, capped at 30.
local a = Adv.generate(rng, "x", defs, { "Warden" })
local str0 = a.stats.STR
local need = 0
for l = 1, 4 do need += Adv.xpToNext(l) end
local gained = Adv.addXp(a, need, defs) -- exactly enough for Lv5 (xp mods may add more)
assert(a.level >= 5 and gained == a.level - 1, "levels gained " .. a.level)
assert(a.statPoints == 3 * (a.level - 1))
assert(a.pendingPerk == true, "perk at level 5")
assert(a.stats.STR > str0, "class growth")
Adv.addXp(a, 1e9, defs)
assert(a.level == 30 and a.xp == 0, "level cap")
local opts = Adv.perkOptions(a, defs)
assert(#opts == 3, "three perk options")

-- Skills.
local s = Adv.addSkillXp(a, "Fishing", 20, defs)
assert(s >= 1 and a.skills.Fishing.level >= 2)

-- Derived stats: tool boosts the matching gather power; carry grows with STR.
local equipped = { uid1 = { id = "fishing_rod", rolls = {} } }
local b = Adv.generate(rng, "y", defs, { "Angler" })
local before = Adv.derived(b, defs, function() return nil end).gatherPower.Fishing
b.equipment.Tool = "uid1"
local after = Adv.derived(b, defs, function(uid) return equipped[uid] end).gatherPower.Fishing
assert(after > before, "tool raises gather power")

-- Gathering: tier-2 node with low power yields mostly 2-3 stars; high power trends up.
local function avgQ(power)
	local t = 0
	for _ = 1, 300 do t += Adv.rollGather(rng, Loot.fishing_spot, power, 2, 0, 0).q end
	return t / 300
end
local lo, hi = avgQ(6), avgQ(40)
assert(lo >= 2 and lo <= 3.6 and hi > lo + 0.8, ("quality curve %.2f -> %.2f"):format(lo, hi))
local g = Adv.rollGather(rng, Loot.meadow_herbs, 10, 1, 0, 0.25)
assert(g.n >= 1 and g.q >= 1 and g.q <= 5)

-- Gear rolls follow rarity.
local rolls = Adv.rollGear(rng, "Epic", defs)
local total = 0
for _, v in rolls do total += v end
assert(total >= 9 and total <= 12, "epic rolls " .. total)
print("adv tests passed")
