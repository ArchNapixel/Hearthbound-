-- Run: luau tests/tavern.test.luau   (tavern day, dish cooling, pricing, satisfaction, requests; no Studio needed)
local Tavern = require("../src/shared/Tavern/Tavern")
local Cook = require("../src/shared/Cooking/Cook")
local Customers = require("../src/shared/Data/Customers")
local Dishes = require("../src/shared/Data/Dishes")
local Ing = require("../src/shared/Data/Ingredients").byId

local function near(a, b, eps)
	return math.abs(a - b) <= (eps or 1e-6)
end
local function catOf(id)
	local d = Ing[id]
	return d and d.category
end

-- ===== Day clock =====
assert(Tavern.DAY == 720 and Tavern.OPEN == 480 and Tavern.PREP == 240, "12-minute day: 4 prep + 8 open")
local ph, left = Tavern.phase(0)
assert(ph == "Prep" and left == 240, "day starts in prep")
ph, left = Tavern.phase(239.5)
assert(ph == "Prep" and near(left, 0.5), "still prep")
ph, left = Tavern.phase(240)
assert(ph == "Open" and left == 480, "doors open after prep")
ph, left = Tavern.phase(700)
assert(ph == "Open" and left == 20, "open countdown")

-- ===== Dish cooling =====
assert(near(Tavern.dishTemp(70, 1000, 1000), 70), "no cooling at plating")
assert(near(Tavern.dishTemp(70, 1000, 1000 - 50), 70), "clock skew never warms a dish")
local tau = Tavern.COOL_TAU
assert(near(Tavern.dishTemp(70, 0, tau), 22 + 48 * math.exp(-1)), "one time constant leaves 1/e of the excess heat")
local prev = 70
for t = 30, 3600, 30 do
	local temp = Tavern.dishTemp(70, 0, t)
	assert(temp < prev and temp > Tavern.AMBIENT, "hot dish cools monotonically toward the room")
	prev = temp
end
assert(near(Tavern.dishTemp(70, 0, 86400), 22, 1e-3), "a day-old dish is at room temperature")
assert(Tavern.dishTemp(12, 0, 600) > 12 and Tavern.dishTemp(12, 0, 600) < 22, "a chilled salad warms toward the room")
-- Serving-temperature score is asymmetric (cold hurts more), shared with grading.
assert(Cook.tempScore(70, 70) == 1, "perfect temperature")
assert(near(Cook.tempScore(60, 70), 0.6), "10 C too cold costs 40%")
assert(near(Cook.tempScore(80, 70), 1 - 10 / 60), "10 C too hot costs ~17%")
assert(Cook.tempScore(22, 70) == 0, "stone cold scores 0")
-- A stew served straight from the pot beats one left on the pass for 4 minutes.
local fresh = Cook.tempScore(Tavern.dishTemp(70, 0, 5), 70)
local waited = Cook.tempScore(Tavern.dishTemp(70, 0, 240), 70)
assert(fresh > 0.95 and waited < 0.3, `cooling matters on the pass {fresh} {waited}`)

-- ===== Pricing =====
assert(Tavern.priceScore(0.5) == 1 and Tavern.priceScore(1.0) == 1, "fair or cheap costs nothing")
assert(near(Tavern.priceScore(1.3), 0.5), "30% over fair halves the price part")
assert(Tavern.priceScore(1.6) == 0 and Tavern.priceScore(3) == 0, "60% over fair zeroes it")
-- Reputation: fair price at 0.55 satisfaction is neutral; overpricing costs extra.
assert(Tavern.repDelta(0.55, 1.0, 1) == 0, "neutral")
assert(Tavern.repDelta(1.0, 1.0, 1) == 4, "delighted +4 " .. Tavern.repDelta(1.0, 1.0, 1))
assert(Tavern.repDelta(0.2, 1.0, 1) == -3, "unhappy -3")
assert(Tavern.repDelta(1.0, 1.31, 1) == 3, "just over 1.3x costs 1")
assert(Tavern.repDelta(1.0, 1.6, 1) == 1, "1.6x costs 3")
assert(Tavern.repDelta(0.55, 2.0, 1) == -7, "gouging always costs reputation")
assert(Tavern.repDelta(1.0, 1.0, 6) == 22 and Tavern.repDelta(0.2, 1.0, 6) == -17, "a critic swings reputation hard")
assert(Tavern.walkoutRep(1) == -2 and Tavern.walkoutRep(6) == -12, "walkouts")

-- ===== Satisfaction, payment, reaction =====
local perfect = { quality = 1, pref = 1, temp = 1, wait = 1, price = 1 }
assert(near(Tavern.satisfaction(perfect), 1), "perfect visit")
local zero = { quality = 0, pref = 0, temp = 0, wait = 0, price = 0 }
assert(Tavern.satisfaction(zero) == 0, "worst visit")
assert(near(Tavern.satisfaction(zero, true), Tavern.REQUEST_BONUS), "request bonus")
local cold = { quality = 0.8, pref = 0.7, temp = 0, wait = 0.9, price = 1 }
local hot = { quality = 0.8, pref = 0.7, temp = 1, wait = 0.9, price = 1 }
assert(near(Tavern.satisfaction(hot) - Tavern.satisfaction(cold), Tavern.WEIGHTS.temp), "temperature weight")
local over = { quality = 0.8, pref = 0.7, temp = 1, wait = 0.9, price = Tavern.priceScore(1.5) }
assert(Tavern.satisfaction(over) < Tavern.satisfaction(hot), "overpricing lowers satisfaction")

local paid, tip = Tavern.payment(40, 1.0, 0.2)
assert(paid == 40 and tip == 8, "full price + full tip")
paid, tip = Tavern.payment(40, 0.6, 0.2)
assert(paid == 40 and tip == 0, "no tip at 0.6")
paid, tip = Tavern.payment(40, 0.8, 0.2)
assert(tip == 4, "half tip at 0.8")
paid, tip = Tavern.payment(40, 1.0, 0.2, true)
assert(tip == 16, "fulfilled request doubles the tip")
paid, tip = Tavern.payment(41, 0.1, 0.2)
assert(paid == 21 and tip == 0, "very unhappy pays half")

assert(Tavern.reaction(0.9, hot) == "great" and Tavern.reaction(0.65, hot) == "good", "happy reactions")
assert(Tavern.reaction(0.4, cold) == "cold", "cold dish complaint")
assert(Tavern.reaction(0.4, { quality = 0.7, pref = 0.6, temp = 0.9, wait = 0.8, price = 0.1 }) == "pricey", "price complaint")

-- ===== Ordering =====
local farmer = Customers.byId.farmer
local stew = Dishes.byId.root_stew
local compote = Dishes.byId.bramble_compote
local offers = {
	{ price = 26, fair = 26, score = 75, flavor = stew.flavor, tier = 1 },
	{ price = 22, fair = 22, score = 75, flavor = compote.flavor, tier = 1 },
}
assert(Tavern.appeal(farmer.likes, farmer.tiers, 30, offers[1]) > Tavern.appeal(farmer.likes, farmer.tiers, 30, offers[2]), "a farmer prefers savoury stew to sour compote")
assert(Tavern.appeal(farmer.likes, farmer.tiers, 20, offers[1]) == 0, "over budget is never ordered")
local dear = { price = 60, fair = 26, score = 75, flavor = stew.flavor, tier = 1 }
assert(Tavern.appeal(farmer.likes, farmer.tiers, 100, dear) < Tavern.appeal(farmer.likes, farmer.tiers, 100, offers[1]) * 0.2, "overpriced dishes are rarely chosen")
local better = { price = 26, fair = 26, score = 95, flavor = stew.flavor, tier = 1 }
assert(Tavern.appeal(farmer.likes, farmer.tiers, 30, better) > Tavern.appeal(farmer.likes, farmer.tiers, 30, offers[1]), "better grade is more appealing")
assert(Tavern.choose(farmer.likes, farmer.tiers, 10, offers, function()
	return 0.5
end) == nil, "nothing affordable -> nil")
local seed, counts = 99, { 0, 0 }
local function rng()
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end
for _ = 1, 4000 do
	local i = Tavern.choose(farmer.likes, farmer.tiers, 30, offers, rng)
	counts[i] += 1
end
assert(counts[1] > counts[2] and counts[2] > 0, `weighted choice {counts[1]} vs {counts[2]}`)

-- ===== Reputation tiers / spawn pacing =====
local idx, t = Tavern.tier(0, Customers.tiers)
assert(idx == 1 and t.name == "Roadside Inn", "starting tier")
idx = Tavern.tier(160, Customers.tiers)
assert(idx == 4, "Renowned at 160")
assert(Tavern.spawnInterval(0) == 40 and Tavern.spawnInterval(1000) == 12, "spawn pacing")

-- ===== Customer requests =====
local words = Customers.request
local f, c = Tavern.traits(Dishes.byId.pan_trout, words, catOf)
assert(f ~= nil and c == "Fish", "trout request names the river")
local phrase = Tavern.requestPhrase(Dishes.byId.pan_trout, words, catOf, 1)
assert(string.find(phrase, "from the river", 1, true) and not string.find(phrase, "{", 1, true), phrase)
for _, d in Dishes.list do
	local p = Tavern.requestPhrase(d, words, catOf, 2)
	assert(not string.find(p, "{", 1, true), "every dish yields a filled phrase: " .. d.id)
	assert(Tavern.requestMatch(d, d, words, catOf), "a dish fulfils its own request: " .. d.id)
end
-- A related dish with the same strongest flavor and the named category also fulfils it.
local want = { flavor = { umami = 6, salty = 3 }, components = { { category = "Fish" } } }
local same = { flavor = { umami = 5, aroma = 2 }, components = { { category = "Herb" }, { category = "Fish" } } }
local wrongCat = { flavor = { umami = 5 }, components = { { category = "Meat" } } }
local wrongFlavor = { flavor = { sweet = 7, umami = 2 }, components = { { category = "Fish" } } }
assert(Tavern.requestMatch(want, same, words, catOf), "matching flavor + category")
assert(not Tavern.requestMatch(want, wrongCat, words, catOf), "wrong category")
assert(not Tavern.requestMatch(want, wrongFlavor, words, catOf), "wrong flavor")

print("tavern tests passed")
