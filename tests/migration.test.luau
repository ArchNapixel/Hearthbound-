-- Run: luau tests/migration.test.luau
local Migrations = require("../src/server/Data/Migrations")

local n = 0
local function uid()
	n += 1
	return "u" .. n
end

-- A v1 profile as it was saved before stack ids existed.
local v1 = {
	version = 1,
	pantry = {
		{ id = "potato", q = 2, t = 1000, n = 3, s = "Pantry" },
		{ id = "salt", q = 3, t = 1000, n = 1, s = "Pantry", uid = "keep-me" },
	},
	dishes = { { uid = "d1", dish = "root_stew", cookedAt = 5000, value = 26 } },
}
assert(Migrations.run(v1, uid) == 4, "four steps from v1")
assert(v1.version == Migrations.CURRENT)
assert(v1.pantry[1].uid == "u1", "missing uid assigned")
assert(v1.pantry[2].uid == "keep-me", "existing uid preserved")
assert(v1.dishes[1].platedAt == 5000 and v1.dishes[1].servedTemp == 22, "dish fields backfilled")

-- v2 -> v3: wage days move to the tavern-day counter.
local v2 = { version = 2, pantry = {}, dishes = {}, roster = { { id = "a1", lastPaidDay = 2450000 } } }
assert(Migrations.run(v2, uid) == 3, "three steps from v2")
assert(v2.roster[1].lastPaidDay == 0, "old wall-clock wage day reset")

-- v3 -> v4: decay removed; stacks lose t/s, Icebox/Cellar refunded once.
local v3 = {
	version = 3,
	gold = 100,
	pantry = { { uid = "a", id = "potato", q = 2, t = 1000, n = 3, s = "Icebox", p = { "Salted" } } },
	expedition = { bag = { { uid = "", id = "trout", q = 3, t = 2000, n = 1, s = "Pantry" } } },
	tavern = { upgrades = { icebox = true, cellar = true, oven = true } },
}
assert(Migrations.run(v3, uid) == 2, "two steps from v3")
local ps = v3.pantry[1]
assert(ps.t == nil and ps.s == nil and ps.n == 3 and ps.p[1] == "Salted", "pantry stack stripped, rest kept")
assert(v3.expedition.bag[1].t == nil and v3.expedition.bag[1].s == nil, "bag stack stripped")
assert(v3.gold == 100 + 500 + 450, "icebox and cellar refunded")
assert(not v3.tavern.upgrades.icebox and not v3.tavern.upgrades.cellar and v3.tavern.upgrades.oven, "only storage upgrades removed")
assert(Migrations.run(v3, uid) == 0 and v3.gold == 1050, "refund happens once")
assert(v1.pantry[1].t == nil, "v1 stacks stripped too")

-- Re-running is a no-op.
assert(Migrations.run(v1, uid) == 0)

-- A brand-new (v0) profile with no tables still migrates.
local fresh = {}
Migrations.run(fresh, uid)
assert(fresh.version == Migrations.CURRENT)
-- v4 -> v5: trophies table added.
local v4 = { version = 4, pantry = {}, dishes = {} }
assert(Migrations.run(v4, uid) == 1 and type(v4.trophies) == "table", "trophies added")
print("migration tests passed")
