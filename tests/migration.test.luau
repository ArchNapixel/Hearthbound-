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
assert(Migrations.run(v1, uid) == 1, "one step from v1")
assert(v1.version == Migrations.CURRENT)
assert(v1.pantry[1].uid == "u1", "missing uid assigned")
assert(v1.pantry[2].uid == "keep-me", "existing uid preserved")
assert(v1.dishes[1].platedAt == 5000 and v1.dishes[1].servedTemp == 22, "dish fields backfilled")

-- Re-running is a no-op.
assert(Migrations.run(v1, uid) == 0)

-- A brand-new (v0) profile with no tables still migrates.
local fresh = {}
Migrations.run(fresh, uid)
assert(fresh.version == Migrations.CURRENT)
print("migration tests passed")
