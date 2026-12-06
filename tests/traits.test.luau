-- Run: luau tests/traits.test.luau   (monster traits and boss scripts; pure math)
local Traits = require("../src/shared/Expedition/Traits")

local function mon(def)
	def.id = def.id or "t" .. tostring(math.random(1e9))
	def.attack, def.interval, def.defense = def.attack or 10, def.interval or 2, def.defense or 10
	def.hp = def.hp or 100
	return { def = def, hp = def.hp, st = Traits.newState() }
end
local always, never = function() return 0 end, function() return 0.99 end

-- Every trait named in the data exists and every dish... (rules expand without error)
local Monsters = { { id = "a", traits = { "Rabble", "Warband", "Ranged", "Pounce", "Maul", "Harden" } } }
assert(#Traits.rules(Monsters[1]) == 5)
for name in Traits.TRAITS do
	Traits.rules({ id = "x_" .. name, traits = { name } })
end

-- Opener multiplies only the first attack; Maul every 3rd hit; Ranged gives free attacks.
do
	local m = mon({ traits = { "Pounce", "Maul", "Ranged" } })
	local mult, free = Traits.beforeAttack(m)
	assert(mult == 1.8 and free == 2, "opener")
	assert(select(1, Traits.beforeAttack(m)) == 1)
	assert(select(1, Traits.beforeAttack(m)) == 1.5, "3rd hit mauls")
end

-- Chance statuses: Sting poisons on a good roll only; Drain heals.
do
	local m = mon({ traits = { "Sting", "Drain" } })
	local fx, heal = Traits.afterHit(m, always, 20)
	assert(fx[1][1] == "poison" and heal == 6)
	assert(#(Traits.afterHit(m, never, 20)) == 0)
end

-- Warband and Pack Bond scale with nearby allies and cap out.
do
	local m = mon({ traits = { "Warband" }, attack = 100 })
	m.st.allies = 2
	assert(math.abs(select(1, Traits.mods(m, 0)) - 110) < 1e-6)
	m.st.allies = 9
	assert(math.abs(select(1, Traits.mods(m, 0)) - 115) < 1e-6, "capped at +15%")
end

-- Enrage fires once at 30% HP: more attack, faster attacks.
do
	local m = mon({ traits = { "Enrage" }, attack = 100, interval = 2 })
	m.hp = 25
	Traits.afterDamaged(m, 5, 0)
	local atk, itv = Traits.mods(m, 0)
	assert(math.abs(atk - 130) < 1e-6 and math.abs(itv - 1.6) < 1e-6)
	Traits.afterDamaged(m, 1, 0)
	assert(select(1, Traits.mods(m, 0)) == atk, "only once")
end

-- Harden raises defence for a while; Thorns reflects with a cap.
do
	local m = mon({ traits = { "Harden", "Thorns" }, defense = 10 })
	m.hp = 50
	local reflect = Traits.afterDamaged(m, 40, 0)
	assert(reflect == 4, "10% of 40")
	assert(select(3, Traits.mods(m, 1)) == 15 and select(3, Traits.mods(m, 20)) == 10)
	assert(select(1, Traits.afterDamaged(m, 500, 0)) == 10, "thorns cap")
end

-- Reassemble: the first death is a pause, the second is real. Untargetable meanwhile.
do
	local m = mon({ traits = { "Reassemble" }, hp = 200 })
	m.hp = 0
	local rises = Traits.onDeath(m, 10)
	assert(rises and Traits.untargetable(m, 11) and Traits.incoming(m, 50, 11) == 0)
	Traits.tick(m, 14.5, 0.25)
	assert(not Traits.untargetable(m, 14.5) and m.hp == 60)
	m.hp = 0
	assert(not (Traits.onDeath(m, 20)), "second death sticks")
end

-- Boss rules: summon at an HP threshold (once), every-N-seconds summon respects its cap.
do
	local m = mon({ hp = 100, script = {
		{ t = "hp", at = 0.5, act = "summon", kind = "x", n = 2 },
		{ t = "every", s = 20, act = "summon", kind = "y", n = 1, cap = 1 },
	} })
	m.hp = 40
	local _, acts = Traits.afterDamaged(m, 10, 0)
	assert(#acts == 1 and acts[1].kind == "x")
	assert(#select(2, Traits.afterDamaged(m, 1, 0)) == 0, "threshold fires once")
	assert(#Traits.tick(m, 0, 0.25) == 0)
	assert(#Traits.tick(m, 20, 0.25) == 1, "timer summon")
	m.st.owned.y = 1
	assert(#Traits.tick(m, 40, 0.25) == 0, "cap reached")
end

-- Untargetable window with a follow-up multiplier; Ward cuts damage while adds live.
do
	local m = mon({ hp = 100, script = { { t = "hp", at = 0.5, act = "untarget", dur = 3, nextMult = 1.8, heal = 0.1 } } })
	m.hp = 45
	Traits.afterDamaged(m, 5, 0)
	assert(Traits.untargetable(m, 1) and not Traits.untargetable(m, 3.1) and m.hp == 55)
	assert(select(1, Traits.beforeAttack(m)) == 1.8)
	local w = mon({ script = { { t = "passive", ward = 0.6, wardKind = "s", wardMin = 3 } } })
	assert(Traits.incoming(w, 100, 0) == 100)
	w.st.owned.s = 3
	assert(Traits.incoming(w, 100, 0) == 60)
end

-- Regen stops for a few seconds after a burst.
do
	local m = mon({ hp = 1000, script = { { t = "passive", regen = 0.01, breakDmg = 0.15, breakFor = 6 } } })
	m.hp = 500
	Traits.tick(m, 0, 1)
	assert(m.hp == 510)
	Traits.afterDamaged(m, 200, 1)
	m.hp = 500
	Traits.tick(m, 2, 1)
	assert(m.hp == 500, "burst stops regen")
	Traits.tick(m, 8, 1)
	assert(m.hp == 510)
end
print("traits tests passed")
