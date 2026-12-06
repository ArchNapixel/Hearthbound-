-- Run: luau tests/cook.test.luau   (pure cooking math; no Studio needed)
local Cook = require("../src/shared/Cooking/Cook")
local Ing = require("../src/shared/Data/Ingredients").byId
local Dishes = require("../src/shared/Data/Dishes").list

local PAN = { id = "Pan1", kind = "Pan", maxTemp = 290, tau = 28, contactK = 0.09, foodDrop = 18, capacity = 4 }
local POT = { id = "Pot1", kind = "Pot", maxTemp = 160, tau = 45, contactK = 0.06, foodDrop = 6, capacity = 6 }

local function plated(c, small)
	local d = Ing[c.ing]
	return {
		ing = c.ing, name = d.name, category = d.category, method = Cook.dominantMethod(c), stage = Cook.stage(c, d),
		browning = c.browning, toughness = d.toughness, consistency = c.consistency, cut = c.cut,
		q = c.q, washed = c.washed, gutted = c.gutted, stuck = c.stuck, oilAbs = c.oilAbs, dry = c.dry,
		temp = 0.3 * c.Ts + 0.7 * c.Tc, flavor = Cook.compFlavor(c, d), weight = if small then 0.5 else 1, value = d.value,
	}
end

local function run(v, comps, secs)
	for _ = 1, secs * 4 do
		Cook.stepVessel(v, 0.25)
		for _, c in comps do
			Cook.stepComp(c, Ing[c.ing], v, 0.25)
		end
	end
end
local function rest(comps, secs)
	for _ = 1, secs * 4 do
		for _, c in comps do
			Cook.stepComp(c, Ing[c.ing], nil, 0.25)
		end
	end
end

-- 1) Seared rabbit loin: preheat pan, oil, sear ~60s, rest, season. A raw herb on the side is an extra.
do
	local pan = Cook.newVessel(PAN)
	pan.knob = 0.75
	pan.fat = "oil"; pan.fatSmokePoint = 205
	run(pan, {}, 60)
	assert(pan.temp > 180, "pan preheats in a minute: " .. pan.temp)
	local loin = Cook.newComp("a", Ing.rabbit_loin, 4)
	Cook.onAdd(pan, loin, Ing.rabbit_loin)
	assert(not loin.stuck, "hot oiled pan does not stick")
	local t = 0
	while Cook.stage(loin, Ing.rabbit_loin) == "Raw" or Cook.stage(loin, Ing.rabbit_loin) == "Rare" do
		run(pan, { loin }, 1); t += 1
		assert(t < 400, "loin never cooked")
	end
	rest({ loin }, 30)
	loin.season.salty = 3; loin.season.fat = 2.5; loin.season.heat = 1
	local thyme = Cook.newComp("b", Ing.thyme, 4); thyme.washed = true
	print(("seared loin: %ds to medium, browning %.2f, stage %s, core %.0f"):format(t, loin.browning, Cook.stage(loin, Ing.rabbit_loin), loin.Tc))
	local r = Cook.evaluate(Dishes, { plated(loin) })
	print("  ->", r.kind, r.name, r.grade, r.score, r.value, r.hint); local s="" for k,v in r.parts do s ..= k.."="..string.format("%.2f ",v) end print("    ",s)
	assert(r.dishId == "seared_rabbit" and r.kind == "Dish", "should discover seared rabbit")
	assert(r.parts.plating == nil, "no plating score")
	local mixed = Cook.mixFlavor({ Cook.compFlavor(loin, Ing.rabbit_loin) }, { 1 })
	local alone = Cook.match(Dishes[1], { plated(loin) }, mixed)
	local withHerb = Cook.match(Dishes[1], { plated(loin), plated(thyme, true) }, mixed)
	assert(math.abs(alone.structure - withHerb.structure - 0.12) < 1e-9, "a raw herb counts as an extra")
	assert(t > 20 and t < 180, "sear time plausible")
end

-- 2) Root stew: salted simmering water, diced potato + carrot + onion.
do
	local pot = Cook.newVessel(POT)
	pot.liquid = { id = "water", category = "Liquid", vol = 2, amount = { salty = 5 } }
	pot.knob = 0.52
	run(pot, {}, 90)
	local comps = {}
	for i, id in { "potato", "carrot", "onion" } do
		local c = Cook.newComp(tostring(i), Ing[id], 3); c.washed = true; c.cut = "Dice"; c.consistency = 0.85
		Cook.onAdd(pot, c, Ing[id]); table.insert(comps, c)
	end
	local t = 0
	while Cook.stage(comps[1], Ing.potato) ~= "Done" do
		run(pot, comps, 1); t += 1
		assert(t < 900, "potato never done")
	end
	print(("root stew: %ds to done, pot %.0fC boiling=%s"):format(t, pot.temp, tostring(pot.boiling)))
	local plates = {}
	for _, c in comps do table.insert(plates, plated(c)) end
	local broth = { ing = "water", name = "Broth", category = "Liquid", method = "Simmer", stage = "Done", browning = 0, toughness = 0, consistency = 1, cut = "Whole", q = 3, washed = true, gutted = true, stuck = false, oilAbs = 0, dry = 0, temp = pot.temp, value = 0, weight = 1, flavor = {} }
	for _, f in Cook.FLAVORS do broth.flavor[f] = (pot.liquid.amount[f] or 0) / pot.liquid.vol end
	table.insert(plates, broth)
	local r = Cook.evaluate(Dishes, plates)
	print("  ->", r.kind, r.name, r.grade, r.score, r.value, r.hint); local s="" for k,v in r.parts do s ..= k.."="..string.format("%.2f ",v) end print("    ",s)
	assert(r.dishId == "root_stew", "should be root stew")
end

-- 3) Cold pan sticks; garlic burns fast; taste feedback.
do
	local pan = Cook.newVessel(PAN)
	local loin = Cook.newComp("x", Ing.rabbit_loin, 3)
	Cook.onAdd(pan, loin, Ing.rabbit_loin)
	assert(loin.stuck, "cold dry pan sticks")
	pan.knob = 1; pan.temp = 240; pan.fat = "oil"
	local g = Cook.newComp("g", Ing.wild_garlic, 3); g.cut = "Mince"
	local t = 0
	while Cook.stage(g, Ing.wild_garlic) ~= "Burnt" do run(pan, { g }, 1); t += 1; assert(t < 200) end
	print("garlic burns in", t, "s")
	assert(t < 60, "garlic should burn fast")
	assert(Cook.tasteText({ salty = 1 }, { salty = 5 }):find("season") ~= nil)
	assert(Cook.tasteText({ salty = 5 }, { salty = 5 }) == "Balanced. It tastes right.")
end

-- 4) Rhythm consistency is latency-invariant.
do
	local perfect = Cook.cutConsistency({ 10, 10.5, 11, 11.5, 12, 12.5 }, 0.5, 6)
	local lagged = Cook.cutConsistency({ 10.3, 10.8, 11.3, 11.8, 12.3, 12.8 }, 0.5, 6)
	assert(perfect == 1 and lagged == 1)
	assert(Cook.cutConsistency({ 1, 1.1, 1.9, 2.2 }, 0.5, 6) < 0.5)
end

-- 5) Grading weights sum to 1; quality is q/5 with the wash/gut penalties.
do
	local sum = 0
	for _, w in Cook.WEIGHTS do sum += w end
	assert(math.abs(sum - 1) < 1e-9 and Cook.WEIGHTS.doneness == 0.30 and Cook.WEIGHTS.flavor == 0.30, "weights")
	local function q(c) return Cook.evaluate(Dishes, { plated(c) }).parts.quality end
	local a = Cook.newComp("q", Ing.potato, 4); a.washed = true
	assert(math.abs(q(a) - 0.8) < 1e-9, "quality = q/5")
	a.washed = false
	assert(math.abs(q(a) - 0.6) < 1e-9, "unwashed x0.75")
	local fish = Cook.newComp("f", Ing.trout, 5); fish.washed = true
	assert(fish.gutted == false and math.abs(q(fish) - 0.5) < 1e-9, "ungutted x0.5")
end
do -- tough cuts stall at Medium until tender; the bar position follows
	local leg = Cook.newComp("l", Ing.rabbit_leg, 3)
	leg.idx = Ing.rabbit_leg.doneness.done + 1 -- core is hot enough for Done
	assert(Cook.stage(leg, Ing.rabbit_leg) == "Medium", "untenderised leg stalls at Medium")
	local p1 = Cook.donenessPos(leg, Ing.rabbit_leg)
	assert(p1 > 2 / 6 and p1 < 3 / 6, "bar stays inside the Medium segment")
	leg.tender = 1
	assert(Cook.stage(leg, Ing.rabbit_leg) == "Done", "tender leg reaches Done")
	assert(Cook.donenessPos(leg, Ing.rabbit_leg) >= 3 / 6, "bar moves on to Done")
	local loin = Cook.newComp("n", Ing.rabbit_loin, 3)
	loin.idx = Ing.rabbit_loin.doneness.done + 1
	assert(Cook.stage(loin, Ing.rabbit_loin) == "Done", "lean cut is not capped")
end
do -- a plate without a dish's main ingredient is never named after that dish
	local function fake(id, method)
		local d = Ing[id]
		return { ing = id, name = d.name, category = d.category, method = method, stage = "Done", browning = 0, toughness = d.toughness,
			consistency = 1, cut = "Whole", q = 3, washed = true, gutted = true, stuck = false, oilAbs = 0, dry = 0, temp = 65,
			flavor = d.flavor, weight = 1, value = d.value }
	end
	local broth = fake("water", "Boil")
	local r = Cook.evaluate(Dishes, { fake("rabbit_loin", "Boil"), fake("potato", "Boil"), fake("onion", "Boil"), broth })
	assert(r.name ~= "Plain Boiled Crayfish" and r.dishId ~= "crayfish_boil", "no crayfish on the plate: " .. r.name)
end
print("cook tests passed")
