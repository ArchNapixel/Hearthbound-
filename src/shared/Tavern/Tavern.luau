--!strict
-- PURE tavern-day math (no Roblox APIs; tested by tests/tavern.test.luau): the day clock, dish
-- cooling on the pass, what a customer orders, satisfaction, payment and tips, reputation,
-- reputation tiers and customer-request clues. TavernService owns the state and calls these.

local Tavern = {}

Tavern.PREP = 4 * 60 -- a day starts with prep (set the menu), then the doors open
Tavern.OPEN = 8 * 60
Tavern.DAY = Tavern.PREP + Tavern.OPEN
Tavern.AMBIENT = 22 -- room temperature (C), same as Cook.AMBIENT
Tavern.COOL_TAU = 480 -- seconds for a plate to lose ~63% of its heat above (or chill below) room temperature

-- Satisfaction weights (sum 1). A fulfilled customer request adds REQUEST_BONUS on top.
Tavern.WEIGHTS = { quality = 0.40, pref = 0.20, temp = 0.15, wait = 0.10, price = 0.15 } :: { [string]: number }
Tavern.REQUEST_BONUS = 0.25
Tavern.OVERPRICE_FREE = 1.0 -- price/fair ratio up to which price costs no satisfaction
Tavern.OVERPRICE_ZERO = 1.6 -- ratio at which the price part reaches 0
Tavern.OVERPRICE_REP = 1.3 -- above this ratio every sale also costs reputation

export type Flavor = { [string]: number }
export type Offer = { price: number, fair: number, score: number, flavor: Flavor, tier: number }
export type Parts = { quality: number, pref: number, temp: number, wait: number, price: number }

-- Phase of the day for a clock (seconds into the day) and the seconds left in that phase.
function Tavern.phase(clock: number): (string, number)
	if clock < Tavern.PREP then
		return "Prep", Tavern.PREP - clock
	end
	return "Open", math.max(0, Tavern.DAY - clock)
end

-- Plate temperature now: Newton cooling from the serving temperature toward the room.
-- Computed from timestamps, never ticked (a dish plated yesterday is simply at room temperature).
function Tavern.dishTemp(servedTemp: number, platedAt: number, now: number): number
	local t = math.max(0, now - platedAt)
	return Tavern.AMBIENT + (servedTemp - Tavern.AMBIENT) * math.exp(-t / Tavern.COOL_TAU)
end

-- How well a dish's flavor suits a customer's likes: cosine similarity, 0..1.
function Tavern.prefMatch(likes: Flavor, flavor: Flavor): number
	local dot, a, b = 0, 0, 0
	for k, w in likes do
		dot += w * (flavor[k] or 0)
		a += w * w
	end
	for _, f in flavor do
		b += f * f
	end
	if a <= 0 or b <= 0 then
		return 0
	end
	return math.clamp(dot / math.sqrt(a * b), 0, 1)
end

-- 1 at or below fair value, falling linearly to 0 at OVERPRICE_ZERO x fair.
function Tavern.priceScore(ratio: number): number
	if ratio <= Tavern.OVERPRICE_FREE then
		return 1
	end
	return math.clamp(1 - (ratio - Tavern.OVERPRICE_FREE) / (Tavern.OVERPRICE_ZERO - Tavern.OVERPRICE_FREE), 0, 1)
end

-- How much a customer wants one menu offer (0 = won't order it). score is the expected dish
-- score 0..100 (best stored grade, else the Journal's best).
function Tavern.appeal(likes: Flavor, tiers: { [number]: number }, budget: number, o: Offer): number
	if o.price > budget then
		return 0
	end
	local tierW = tiers[o.tier] or 0.2
	local gradeW = 0.5 + math.clamp(o.score, 0, 100) / 200
	local priceW = math.max(0.05, Tavern.priceScore(o.price / math.max(1, o.fair)))
	return Tavern.prefMatch(likes, o.flavor) * tierW * gradeW * priceW
end

-- Weighted random pick among the offers by appeal; nil when nothing appeals or fits the budget.
function Tavern.choose(likes: Flavor, tiers: { [number]: number }, budget: number, offers: { Offer }, rng: () -> number): number?
	local weights, total = {}, 0
	for i, o in offers do
		local w = Tavern.appeal(likes, tiers, budget, o)
		weights[i] = w
		total += w
	end
	if total <= 0 then
		return nil
	end
	local r = rng() * total
	for i, w in weights do
		if w > 0 then
			r -= w
			if r <= 0 then
				return i
			end
		end
	end
	return #offers
end

-- Satisfaction 0..1 from the parts (each 0..1). A fulfilled request adds a bonus.
function Tavern.satisfaction(p: Parts, requestMet: boolean?): number
	local s = 0
	for k, w in Tavern.WEIGHTS do
		s += math.clamp((p :: any)[k] or 0, 0, 1) * w
	end
	if requestMet then
		s += Tavern.REQUEST_BONUS
	end
	return math.clamp(s, 0, 1)
end

-- Gold paid and tip. Very unhappy customers (< 0.3) pay half; tips start above 0.6 satisfaction.
function Tavern.payment(price: number, sat: number, tipRate: number, requestMet: boolean?): (number, number)
	local paid = if sat >= 0.3 then price else math.ceil(price / 2)
	local tip = price * tipRate * math.clamp((sat - 0.6) / 0.4, 0, 1) * (if requestMet then 2 else 1)
	return paid, math.floor(tip + 0.5)
end

-- Reputation change for one served customer: centred on 0.55 satisfaction, scaled by the
-- archetype's weight, minus a penalty for every 10% above OVERPRICE_REP x fair value.
function Tavern.repDelta(sat: number, ratio: number, weight: number): number
	local d = (sat - 0.55) * 8 * weight
	d = if d >= 0 then math.floor(d + 0.5) else -math.floor(-d + 0.5)
	if ratio > Tavern.OVERPRICE_REP then
		d -= math.ceil((ratio - Tavern.OVERPRICE_REP) * 10 - 1e-9)
	end
	return d
end

-- Reputation lost when a customer gives up waiting.
function Tavern.walkoutRep(weight: number): number
	return -math.ceil(2 * weight)
end

-- Seconds between customer arrivals while open: busier with reputation.
function Tavern.spawnInterval(rep: number): number
	return math.clamp(40 - rep * 0.1, 12, 40)
end

-- Index and entry of the highest tier whose rep the tavern has reached.
function Tavern.tier(rep: number, tiers: { { rep: number, name: string } }): (number, { rep: number, name: string })
	local idx = 1
	for i, t in tiers do
		if rep >= t.rep then
			idx = i
		end
	end
	return idx, tiers[idx]
end

-- Reaction bubble key: "great"/"good", or the weakest part when the customer is unhappy.
function Tavern.reaction(sat: number, p: Parts): string
	if sat >= 0.8 then
		return "great"
	elseif sat >= 0.6 then
		return "good"
	end
	local worst, wv = "quality", math.huge
	for _, k in { "quality", "temp", "price", "wait", "pref" } do
		local v = (p :: any)[k]
		if v < wv then
			worst, wv = k, v
		end
	end
	return ({ quality = "bad", temp = "cold", price = "pricey", wait = "slow", pref = "meh" } :: any)[worst]
end

-- ===== Customer requests =====

-- components: entries with category? / ingredient? (Dishes.Req, or a plain table in tests).
export type DishLike = { flavor: Flavor, components: { any } }
export type Words = { flavor: { [string]: string }, place: { [string]: string }, templates: { string } }

-- The request traits of a dish: its strongest flavor and the first component category that has
-- a place phrase (catOf resolves ingredient-only components).
function Tavern.traits(dish: DishLike, words: Words, catOf: (string) -> string?): (string?, string?)
	local best, bv = nil, -1
	for k, v in dish.flavor do
		if words.flavor[k] and (v > bv or (v == bv and best ~= nil and k < best)) then
			best, bv = k, v
		end
	end
	local cat: string? = nil
	for _, c in dish.components do
		local k = c.category or (if c.ingredient then catOf(c.ingredient) else nil)
		if k and words.place[k] then
			cat = k
			break
		end
	end
	return best, cat
end

-- "I'm craving something rich from the river." pick is 1-based into words.templates.
function Tavern.requestPhrase(dish: DishLike, words: Words, catOf: (string) -> string?, pick: number): string
	local f, c = Tavern.traits(dish, words, catOf)
	local t = words.templates[math.clamp(pick, 1, #words.templates)]
	local flavor = if f then words.flavor[f] else "hearty"
	local place = if c then words.place[c] else "from around here"
	return (string.gsub(string.gsub(t, "{flavor}", flavor), "{place}", place))
end

-- A served dish fulfils a request when it shares the requested dish's strongest flavor and
-- the category the request named (the requested dish itself always matches).
function Tavern.requestMatch(want: DishLike, served: DishLike, words: Words, catOf: (string) -> string?): boolean
	if want == served then
		return true
	end
	local f1, c1 = Tavern.traits(want, words, catOf)
	local f2 = Tavern.traits(served, words, catOf)
	if f1 == nil or f1 ~= f2 or c1 == nil then
		return false
	end
	for _, c in served.components do
		local k = c.category or (if c.ingredient then catOf(c.ingredient) else nil)
		if k == c1 then
			return true
		end
	end
	return false
end

return Tavern
