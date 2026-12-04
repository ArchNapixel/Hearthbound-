--!strict
-- Pure cooking math: heat transfer, doneness, flavor, taste feedback, recipe matching, grading.
-- No Roblox APIs and no requires, so it runs under the plain `luau` CLI (see tests/cook.test.luau).
-- Data definitions (ingredients, dishes, stations) are passed in by the caller.

local Cook = {}

Cook.AMBIENT = 22
Cook.FLAVORS = { "salty", "sweet", "sour", "bitter", "umami", "fat", "heat", "aroma" }
Cook.STAGES = { "Raw", "Rare", "Medium", "Done", "Overcooked", "Burnt" }
-- Relative thickness after cutting. Core heat-up time scales with thickness^2 (diffusion).
Cook.CUT = { Whole = 1, Chunk = 0.6, Fillet = 0.5, Slice = 0.35, Dice = 0.25, Mince = 0.12 }
-- Cutting rhythm: taps required and beat interval (s).
Cook.CUT_RHYTHM = {
	Chunk = { taps = 4, beat = 0.6 },
	Fillet = { taps = 5, beat = 0.7 },
	Slice = { taps = 6, beat = 0.5 },
	Dice = { taps = 10, beat = 0.4 },
	Mince = { taps = 14, beat = 0.3 },
}
Cook.STORAGE_MULT = { Pantry = 1, Cellar = 0.5, Icebox = 0.25 }
Cook.PRESERVE_MULT = { Salted = 0.2, Smoked = 0.3, Dried = 0.1, Pickled = 0.1 }
Cook.PRESERVE_FLAVOR = {
	Salted = { salty = 2 },
	Smoked = { aroma = 2, salty = 1 },
	Dried = { umami = 1 },
	Pickled = { sour = 3 },
}
local GRADES: { { g: string, min: number } } = {
	{ g = "S", min = 92 },
	{ g = "A", min = 82 },
	{ g = "B", min = 68 },
	{ g = "C", min = 52 },
	{ g = "D", min = 36 },
	{ g = "F", min = 0 },
}
local GRADE_MULT: { [string]: number } = { S = 1.6, A = 1.3, B = 1.0, C = 0.8, D = 0.6, F = 0.35 }
local WEIGHTS: { [string]: number } = { quality = 0.20, doneness = 0.25, flavor = 0.25, texture = 0.10, temp = 0.10, plating = 0.10 }
Cook.GRADES = GRADES
Cook.GRADE_MULT = GRADE_MULT
Cook.WEIGHTS = WEIGHTS

local KCORE = 0.0012 -- core conduction constant: core time constant = thickness^2 / KCORE seconds
local BROWN_START = 140 -- Maillard reactions become significant above ~140C
local BURNT = 1.35 -- browning level at which the surface is charred

export type Flavor = { [string]: number }

export type Liquid = { id: string, category: string, vol: number, amount: Flavor }

export type Vessel = {
	id: string,
	kind: string,
	maxTemp: number,
	tau: number,
	contactK: number,
	foodDrop: number,
	capacity: number,
	knob: number,
	temp: number,
	fat: string?,
	fatSmokePoint: number?,
	liquid: Liquid?,
	wood: Flavor?,
	boiling: boolean,
	smoking: boolean,
}

export type Comp = {
	id: string,
	ing: string,
	q: number,
	fresh: number,
	preserved: { string },
	washed: boolean,
	gutted: boolean,
	ground: boolean,
	cut: string,
	consistency: number,
	location: string,
	Ts: number, -- surface temperature
	Tc: number, -- core temperature
	idx: number, -- doneness index: max core temp (Temp model) or thermal dose (Dose model)
	surfaceWater: number,
	browning: number,
	dry: number,
	tender: number,
	stuck: boolean,
	oilAbs: number,
	acrid: number,
	keep: number, -- fraction of volatile aroma remaining
	season: Flavor,
	infused: Flavor,
	smoke: Flavor,
	methodTime: { [string]: number },
	touched: boolean, -- cut/heated/seasoned: can no longer be returned to the pantry
}

-- Ingredient def fields this module reads (see Data/Ingredients.luau).
export type IngDef = {
	id: string,
	name: string,
	category: string,
	flavor: Flavor,
	moisture: number,
	toughness: number,
	protein: boolean,
	needsWash: boolean,
	needsGut: boolean?,
	halfLifeHours: number,
	thickness: number,
	cookModel: string,
	doneness: { rare: number, medium: number, done: number, over: number },
	burnRate: number?,
	volatile: boolean?,
	value: number,
}

local function clamp(x: number, a: number, b: number): number
	return if x < a then a elseif x > b then b else x
end
Cook.clamp = clamp

local function approach(cur: number, target: number, rate: number, dt: number): number
	-- Exact solution of dT/dt = rate * (target - T) over dt (first-order lag, stable at any dt).
	return cur + (target - cur) * (1 - math.exp(-rate * dt))
end

-- ===================== Freshness =====================

function Cook.decayMult(storage: string, preserved: { string }?): number
	local m = Cook.STORAGE_MULT[storage] or 1
	if preserved then
		for _, p in preserved do
			m *= Cook.PRESERVE_MULT[p] or 1
		end
	end
	return m
end

-- Exponential decay from the harvest timestamp: freshness = 0.5 ^ (effectiveHours / halfLife).
-- Nothing is ticked; storage changes rebase the timestamp (see rebase) so they are not retroactive.
function Cook.freshness(halfLifeHours: number, harvestedAt: number, now: number, mult: number): number
	local hours = math.max(0, now - harvestedAt) / 3600 * mult
	return 0.5 ^ (hours / halfLifeHours)
end

-- Returns a new timestamp that yields the same freshness under the new decay multiplier.
function Cook.rebase(harvestedAt: number, now: number, oldMult: number, newMult: number): number
	local effective = math.max(0, now - harvestedAt) * oldMult
	return now - effective / math.max(newMult, 1e-6)
end

-- ===================== Components & vessels =====================

function Cook.newComp(id: string, def: IngDef, q: number, fresh: number, preserved: { string }?): Comp
	return {
		id = id,
		ing = def.id,
		q = q,
		fresh = fresh,
		preserved = preserved or {},
		washed = not def.needsWash,
		gutted = not def.needsGut,
		ground = false,
		cut = "Whole",
		consistency = 1,
		location = "Counter",
		Ts = Cook.AMBIENT,
		Tc = Cook.AMBIENT,
		idx = Cook.AMBIENT,
		surfaceWater = def.moisture,
		browning = 0,
		dry = 0,
		tender = if def.toughness > 0.4 then 0 else 1,
		stuck = false,
		oilAbs = 0,
		acrid = 0,
		keep = 1,
		season = {},
		infused = {},
		smoke = {},
		methodTime = {},
		touched = false,
	}
end

function Cook.newVessel(st: { id: string, kind: string, maxTemp: number, tau: number, contactK: number, foodDrop: number, capacity: number }): Vessel
	return {
		id = st.id,
		kind = st.kind,
		maxTemp = st.maxTemp,
		tau = st.tau,
		contactK = st.contactK,
		foodDrop = st.foodDrop,
		capacity = st.capacity,
		knob = 0,
		temp = Cook.AMBIENT,
		fat = nil,
		fatSmokePoint = nil,
		liquid = nil,
		wood = nil,
		boiling = false,
		smoking = false,
	}
end

function Cook.thickness(c: Comp, def: IngDef): number
	return math.max(0.05, def.thickness * (Cook.CUT[c.cut] or 1))
end

-- Medium temperature: first-order lag toward the knob setpoint. Water cannot pass 100C
-- (extra energy boils it off = reduction, concentrating the liquid's flavor).
function Cook.stepVessel(v: Vessel, dt: number)
	local set = Cook.AMBIENT + v.knob * (v.maxTemp - Cook.AMBIENT)
	local t = approach(v.temp, set, 1 / v.tau, dt)
	local liq = v.liquid
	if v.kind == "Pot" and liq then
		t = math.min(t, 100)
		v.boiling = t >= 99.5 and set > 100
		if v.boiling then
			-- Evaporation rate grows with surplus burner power.
			liq.vol = math.max(0.4, liq.vol - dt * 0.0006 * (set - 100) / 10)
		end
		if t > 80 then
			-- Volatile acids and aromatics cook off from hot liquid.
			liq.amount.sour = (liq.amount.sour or 0) * math.exp(-0.006 * dt)
			liq.amount.aroma = (liq.amount.aroma or 0) * math.exp(-0.006 * dt)
		end
	else
		v.boiling = false
	end
	v.temp = t
	v.smoking = v.fatSmokePoint ~= nil and t > (v.fatSmokePoint :: number)
end

-- Called when a cold item enters a vessel: the medium loses heat proportional to item size.
-- In the fryer this is what makes overcrowding produce soggy food.
function Cook.onAdd(v: Vessel, c: Comp, def: IngDef)
	local thick = Cook.thickness(c, def)
	v.temp = math.max(Cook.AMBIENT, v.temp - v.foodDrop * thick * math.max(0, (v.temp - c.Ts) / 150))
	if v.kind == "Pan" and def.protein and (v.fat == nil or v.temp < 120) then
		c.stuck = true -- cold or dry pan: proteins bond to the metal
	end
end

function Cook.methodFor(v: Vessel, def: IngDef): string
	if v.kind == "Pan" then
		return if v.temp >= 180 then "Sear" else "Saute"
	elseif v.kind == "Pot" then
		if v.liquid then
			return if v.boiling then "Boil" else "Simmer"
		end
		return "Saute"
	elseif v.kind == "Oven" then
		local c = def.category
		return if c == "Meat" or c == "Fish" or c == "Shellfish" or c == "Carcass" then "Roast" else "Bake"
	elseif v.kind == "Fryer" then
		return "Fry"
	elseif v.kind == "Smoker" then
		return if v.wood then "Smoke" else "Roast"
	end
	return "Raw"
end

-- One simulation step of a component inside a vessel (v) or resting in open air (v == nil).
-- Two-node lumped model: the surface exchanges heat with the medium, the core with the surface.
function Cook.stepComp(c: Comp, def: IngDef, v: Vessel?, dt: number)
	local thick = Cook.thickness(c, def)
	local coreRate = KCORE / (thick * thick)
	local wet = false

	if v then
		local medium = v.temp
		local k = v.contactK
		local liq = v.liquid
		if v.kind == "Pan" and v.fat == nil then
			k *= 0.75 -- poor contact without fat
		elseif v.kind == "Pot" and liq == nil then
			k = 0.05
		end
		wet = v.kind == "Pot" and liq ~= nil
		c.Ts = approach(c.Ts, medium, k, dt)

		-- Evaporation plateau: while surface water remains the surface is pinned near 100C;
		-- the surplus heat (medium above 100) evaporates that water instead.
		if c.surfaceWater > 0 and c.Ts > 100 and not wet then
			c.surfaceWater = math.max(0, c.surfaceWater - (medium - 100) * 0.0005 * dt)
			if c.surfaceWater > 0 then
				c.Ts = 100
			end
		end

		-- Browning (Maillard / caramelization): rate rises linearly with surface heat above 140C.
		if c.Ts > BROWN_START then
			local rate = (c.Ts - BROWN_START) / 60 * 0.02 * (def.burnRate or 1) * (if def.protein then 1 else 0.7)
			c.browning += rate * dt
		end

		-- Fat past its smoke point turns acrid and coats everything in the pan.
		if v.smoking then
			c.acrid += (v.temp - (v.fatSmokePoint or v.temp)) / 50 * 0.05 * dt
		end

		-- Frying below ~160C: the crust sets slowly and the food soaks up oil.
		if v.kind == "Fryer" and v.temp < 160 then
			c.oilAbs += (160 - v.temp) / 100 * 0.03 * dt
		end

		if liq then
			-- Infusion: component flavor relaxes toward the liquid's concentration;
			-- leaching: the liquid gains the component's own flavor (stock develops).
			for _, f in Cook.FLAVORS do
				local conc = (liq.amount[f] or 0) / liq.vol
				c.infused[f] = approach(c.infused[f] or 0, conc, 0.012, dt)
				local base = def.flavor[f]
				if base and c.Ts > 70 then
					liq.amount[f] = (liq.amount[f] or 0) + base * 0.0012 * dt
				end
			end
		end

		if v.wood and c.Ts > 50 then
			for f, x in v.wood :: Flavor do
				c.smoke[f] = (c.smoke[f] or 0) + x * 0.004 * dt
			end
		end

		if c.Ts > 60 then
			local m = Cook.methodFor(v, def)
			c.methodTime[m] = (c.methodTime[m] or 0) + dt
			c.touched = true
		end
	else
		-- Resting in open air: the surface cools; the core keeps chasing the surface,
		-- so a just-seared piece keeps rising inside for a while (carryover cooking).
		c.Ts = approach(c.Ts, Cook.AMBIENT, 0.1, dt)
	end

	c.Tc = approach(c.Tc, c.Ts, coreRate, dt)

	if def.cookModel == "Temp" then
		c.idx = math.max(c.idx, c.Tc) -- protein denaturation is irreversible
	else
		c.idx += math.max(0, c.Tc - 70) * dt / 10 -- plants soften with accumulated thermal dose
	end

	-- Overcooked proteins squeeze out moisture; liquid around them slows that.
	if def.protein and c.Tc > def.doneness.done then
		c.dry += (c.Tc - def.doneness.done) / 30 * 0.01 * dt * (if wet then 0.3 else 1)
	end

	-- Collagen in tough cuts melts above ~70C core, far faster in moist heat.
	if def.toughness > 0.4 and c.Tc > 70 then
		c.tender = math.min(1, c.tender + (c.Tc - 70) / 30 * 0.004 * dt * (if wet then 1 else 0.35) / def.toughness * 0.65)
	end

	-- Heat drives off volatile aromatics (fresh herbs, added acid) - add them at the end.
	if c.Ts > 80 then
		local decay = math.exp(-0.008 * dt)
		if def.volatile then
			c.keep *= decay
		end
		c.season.sour = (c.season.sour or 0) * decay
		c.season.aroma = (c.season.aroma or 0) * decay
	end
end

function Cook.stage(c: Comp, def: IngDef): string
	if c.browning >= BURNT then
		return "Burnt"
	end
	local d = def.doneness
	local i = c.idx
	if def.cookModel == "Temp" and i < d.rare then
		return "Raw"
	elseif def.cookModel == "Dose" and i < d.rare then
		return "Raw"
	elseif i < d.medium then
		return "Rare"
	elseif i < d.done then
		return "Medium"
	elseif i < d.over then
		return "Done"
	end
	return "Overcooked"
end

function Cook.stageIndex(s: string): number
	for i, n in Cook.STAGES do
		if n == s then
			return i
		end
	end
	return 1
end

function Cook.dominantMethod(c: Comp): string
	local best, bestT = "Raw", 4 -- under 4s of real heat counts as raw
	for m, t in c.methodTime do
		if t > bestT then
			best, bestT = m, t
		end
	end
	return best
end

-- ===================== Flavor =====================

function Cook.compFlavor(c: Comp, def: IngDef): Flavor
	local out: Flavor = {}
	local qf = 0.7 + 0.075 * c.q -- higher quality ingredients taste more of themselves
	local ff = 0.6 + 0.4 * c.fresh
	for _, f in Cook.FLAVORS do
		local x = (def.flavor[f] or 0) * qf * ff
		if f == "aroma" then
			if def.volatile then
				x *= c.keep
			end
			if c.ground then
				x *= 1.4
			end
		elseif f == "heat" and c.ground then
			x *= 1.3
		end
		out[f] = x + (c.season[f] or 0) + (c.infused[f] or 0) + (c.smoke[f] or 0)
	end
	for _, p in c.preserved do
		for f, x in Cook.PRESERVE_FLAVOR[p] or {} do
			out[f] += x
		end
	end
	-- Browning adds savoury depth and roasted aroma; past golden it turns bitter.
	local b = math.min(c.browning, 1)
	out.umami += 3 * b
	out.sweet += 1 * b
	out.aroma += 1.5 * b
	out.bitter += math.max(0, c.browning - 1) * 15 + c.acrid
	out.fat += c.oilAbs * 4
	if not c.gutted then
		out.bitter += 3
	end
	for _, f in Cook.FLAVORS do
		out[f] = clamp(out[f], 0, 10)
	end
	return out
end

-- Taste is the mass-weighted mean of the components (small garnish items count half).
function Cook.mixFlavor(flavors: { Flavor }, weights: { number }): Flavor
	local out: Flavor = {}
	local wsum = 0
	for i, fl in flavors do
		local w = weights[i] or 1
		wsum += w
		for _, f in Cook.FLAVORS do
			out[f] = (out[f] or 0) + (fl[f] or 0) * w
		end
	end
	for _, f in Cook.FLAVORS do
		out[f] = if wsum > 0 then (out[f] or 0) / wsum else 0
	end
	return out
end

-- Similarity = 1 - RMS(dish - target) / 3. An average miss of 1 point per dimension scores 0.67.
function Cook.flavorSim(a: Flavor, target: Flavor): number
	local sum = 0
	for _, f in Cook.FLAVORS do
		local d = (a[f] or 0) - (target[f] or 0)
		sum += d * d
	end
	return clamp(1 - math.sqrt(sum / #Cook.FLAVORS) / 3, 0, 1)
end

local PHRASES: { [string]: { low: { string }, high: { string } } } = {
	salty = { low = { "A touch flat - it needs seasoning.", "Bland. Badly under-seasoned." }, high = { "A little salty.", "Far too salty!" } },
	sweet = { low = { "Could use a hint of sweetness.", "Harsh - it's crying out for something sweet." }, high = { "A bit sweet.", "Cloying." } },
	sour = { low = { "Needs something bright.", "Heavy and dull - it wants acidity." }, high = { "A touch sharp.", "Too sharp - it makes you pucker." } },
	bitter = { low = { "Missing a little bite.", "Missing a little bite." }, high = { "Faintly bitter.", "Acrid. Something has scorched." } },
	umami = { low = { "Lacks depth.", "Hollow - no savoury backbone." }, high = { "Very savoury.", "Overwhelmingly meaty." } },
	fat = { low = { "A little lean.", "Dry and lean - it needs richness." }, high = { "Rich.", "Greasy." } },
	heat = { low = { "Could use a kick.", "Could use a real kick." }, high = { "Warming.", "Fiery!" } },
	aroma = { low = { "Smells a bit muted.", "No fragrance at all." }, high = { "Very fragrant.", "Perfumed to the point of soap." } },
}
-- People notice salt and acid errors more than others.
local SENSITIVITY = { salty = 1.25, sour = 1.15, bitter = 1.1, sweet = 1, umami = 1, fat = 0.9, heat = 0.9, aroma = 0.85 }

-- Vague natural-language feedback from the gap between current and target flavor.
function Cook.tasteText(current: Flavor, target: Flavor): string
	local gaps = {}
	for _, f in Cook.FLAVORS do
		local d = (current[f] or 0) - (target[f] or 0)
		table.insert(gaps, { f = f, d = d, w = math.abs(d) * SENSITIVITY[f] })
	end
	table.sort(gaps, function(a, b)
		return a.w > b.w
	end)
	if gaps[1].w < 0.8 then
		return "Balanced. It tastes right."
	end
	local function phrase(g): string
		local set = if g.d < 0 then PHRASES[g.f].low else PHRASES[g.f].high
		return set[if math.abs(g.d) > 2.2 then 2 else 1]
	end
	local text = phrase(gaps[1])
	if gaps[2].w >= 1.2 then
		text ..= " " .. phrase(gaps[2])
	end
	return text
end

-- ===================== Matching & grading =====================

local METHOD_SIM: { [string]: { [string]: number } } = {
	Sear = { Saute = 0.6 },
	Saute = { Sear = 0.6 },
	Boil = { Simmer = 0.7 },
	Simmer = { Boil = 0.7 },
	Roast = { Bake = 0.9, Smoke = 0.3 },
	Bake = { Roast = 0.9 },
	Smoke = { Roast = 0.3 },
}

function Cook.methodSim(want: string, got: string): number
	if want == got then
		return 1
	end
	local row = METHOD_SIM[want]
	return if row and row[got] then row[got] else 0
end

-- What the grader needs to know about one plated component.
export type Plated = {
	ing: string,
	name: string,
	category: string,
	method: string,
	stage: string,
	browning: number,
	tender: number,
	toughness: number,
	consistency: number,
	cut: string,
	q: number,
	fresh: number,
	washed: boolean,
	gutted: boolean,
	stuck: boolean,
	oilAbs: number,
	dry: number,
	temp: number,
	flavor: Flavor,
	weight: number,
	value: number,
}

export type Req = { category: string?, ingredient: string?, method: string, doneness: string?, crust: number?, tender: boolean?, optional: boolean? }
export type DishDef = { id: string, name: string, tier: number, rusticName: string, components: { Req }, flavor: Flavor, serveTemp: number, garnish: string?, basePrice: number, hints: { string }, restorative: boolean? }

local function identity(req: Req, p: Plated): number
	if req.ingredient then
		if req.ingredient == p.ing then
			return 1
		end
		return 0
	end
	return if req.category == p.category then 1 else 0
end

local function stageScore(want: string?, got: string): number
	if got == "Burnt" then
		return 0.1
	end
	if not want then
		return 1
	end
	local d = math.abs(Cook.stageIndex(want) - Cook.stageIndex(got))
	return ({ 1, 0.55, 0.2 })[d + 1] or 0
end

export type Match = {
	dish: DishDef,
	score: number,
	structure: number,
	flavorSim: number,
	doneness: number,
	assigned: { [number]: number }, -- req index -> plated index
	gap: string,
}

-- Greedy assignment of plated components to the archetype's required components.
function Cook.match(dish: DishDef, plated: { Plated }, dishFlavor: Flavor): Match
	local used: { [number]: boolean } = {}
	local assigned: { [number]: number } = {}
	local reqTotal, reqGot = 0, 0
	local donSum, donN = 0, 0
	local worstGap, worstVal = "", 1.01
	for ri, req in dish.components do
		local best, bestI = 0, 0
		for pi, p in plated do
			if not used[pi] then
				local s = identity(req, p) * Cook.methodSim(req.method, p.method)
				if s > best then
					best, bestI = s, pi
				end
			end
		end
		if bestI > 0 then
			used[bestI] = true
			assigned[ri] = bestI
		end
		if not req.optional then
			reqTotal += 1
			reqGot += best
		end
		local label = req.ingredient or string.lower(req.category or "ingredient")
		if best == 0 and not req.optional then
			if worstVal > 0 then
				worstVal = 0
				worstGap = `it was missing something - {label}?`
			end
		elseif best < 1 and bestI > 0 and best < worstVal then
			worstVal = best
			worstGap = `the {label} wanted a different cooking method ({string.lower(req.method)}).`
		end
		if bestI > 0 then
			local p = plated[bestI]
			local ds = stageScore(req.doneness, p.stage)
			if req.tender and p.tender < 1 then
				ds *= 0.5 + 0.5 * p.tender
				if p.tender < 0.8 and 0.5 < worstVal then
					worstVal = 0.5
					worstGap = "the meat needed far longer to soften."
				end
			end
			donSum += ds
			donN += 1
			if ds < 0.6 and ds < worstVal and req.doneness then
				worstVal = ds
				local under = Cook.stageIndex(p.stage) < Cook.stageIndex(req.doneness)
				worstGap = if p.stage == "Burnt" then "it was scorched." elseif under then "it needed longer." else "it went too far."
			end
		end
	end
	-- Extra components the dish doesn't call for (garnish excepted) muddy the identity.
	local extra = 0
	for pi, p in plated do
		if not used[pi] and not (dish.garnish and p.category == dish.garnish and p.method == "Raw") then
			extra += 1
		end
	end
	local structure = math.max(0, (if reqTotal > 0 then reqGot / reqTotal else 0) - 0.12 * extra)
	local fs = Cook.flavorSim(dishFlavor, dish.flavor)
	local don = if donN > 0 then donSum / donN else 0
	if worstGap == "" then
		worstGap = string.lower(Cook.tasteText(dishFlavor, dish.flavor))
	end
	return {
		dish = dish,
		score = 0.6 * structure + 0.25 * fs + 0.15 * don,
		structure = structure,
		flavorSim = fs,
		doneness = don,
		assigned = assigned,
		gap = worstGap,
	}
end

function Cook.bestMatch(dishes: { DishDef }, plated: { Plated }, dishFlavor: Flavor): Match?
	local best: Match? = nil
	for _, d in dishes do
		local m = Cook.match(d, plated, dishFlavor)
		if not best or m.score > best.score then
			best = m
		end
	end
	return best
end

-- Plating: positions on a 3x3 grid (1..9). Rewards using distinct spots, a centred
-- arrangement, and (if the dish wants one) a raw garnish placed last.
function Cook.platingScore(positions: { number }, garnishOk: boolean): number
	local n = #positions
	if n == 0 then
		return 0
	end
	local seen, unique, cx, cy = {}, 0, 0, 0
	for _, p in positions do
		if not seen[p] then
			seen[p] = true
			unique += 1
		end
		cx += (p - 1) % 3
		cy += math.floor((p - 1) / 3)
	end
	cx, cy = cx / n - 1, cy / n - 1
	local centred = 1 - math.min(1, math.sqrt(cx * cx + cy * cy) / 1.414)
	local spread = if n == 1 then 1 else unique / n
	return 0.5 * spread + 0.3 * centred + 0.2 * (if garnishOk then 1 else 0)
end

-- Serving-temperature score 0..1. Too cold hurts more than too hot (food keeps cooling on
-- the pass anyway). Also used by customers at the table (Tavern satisfaction).
function Cook.tempScore(temp: number, ideal: number): number
	local dT = temp - ideal
	return 1 - math.min(1, if dT < 0 then -dT / 25 else dT / 60)
end

function Cook.letter(score: number): string
	for _, g in Cook.GRADES do
		if score >= g.min then
			return g.g
		end
	end
	return "F"
end

export type Result = {
	kind: "Dish" | "Rustic" | "Experiment",
	dishId: string?,
	name: string,
	score: number,
	grade: string,
	value: number,
	parts: { [string]: number },
	hint: string?,
	match: number,
	plateTemp: number,
}

-- Full evaluation of a plate. ctx.garnishLast tells whether the last placed item was raw garnish.
function Cook.evaluate(dishes: { DishDef }, plated: { Plated }, positions: { number }, garnishIdx: number?): Result
	local flavors, weights = {}, {}
	local rawValue = 0
	for _, p in plated do
		table.insert(flavors, p.flavor)
		table.insert(weights, p.weight)
		rawValue += p.value
	end
	local dishFlavor = Cook.mixFlavor(flavors, weights)
	local m = Cook.bestMatch(dishes, plated, dishFlavor)

	local kind: "Dish" | "Rustic" | "Experiment" = "Experiment"
	if m and m.score >= 0.72 and m.structure >= 0.85 then
		kind = "Dish"
	elseif m and m.score >= 0.4 then
		kind = "Rustic"
	end

	-- Quality & freshness (unwashed produce and ungutted fish are penalised).
	local qSum, texSum, tempSum, wSum = 0, 0, 0, 0
	for _, p in plated do
		local q = (p.q / 5) * (0.4 + 0.6 * p.fresh)
		if not p.washed then
			q *= 0.75
		end
		if not p.gutted then
			q *= 0.5
		end
		qSum += q
		local tex = if p.cut == "Whole" then 1 else 0.4 + 0.6 * p.consistency
		if p.toughness > 0.4 and p.method ~= "Raw" then
			tex *= 0.4 + 0.6 * p.tender
		end
		if p.stuck then
			tex *= 0.7
		end
		tex *= 1 - math.min(0.6, p.oilAbs)
		tex *= 1 - math.min(0.5, p.dry)
		texSum += tex
		tempSum += p.temp * p.weight
		wSum += p.weight
	end
	local n = math.max(1, #plated)
	local plateTemp = if wSum > 0 then tempSum / wSum else Cook.AMBIENT

	local parts: { [string]: number } = {}
	parts.quality = qSum / n
	local crustSum, crustN, consSum = 0, 0, 0
	for _, p in plated do
		consSum += if p.cut == "Whole" then 1 else p.consistency
	end
	if m and kind ~= "Experiment" then
		for ri, pi in m.assigned do
			local req = m.dish.components[ri]
			if req.crust then
				crustSum += 1 - math.min(1, math.abs(plated[pi].browning - req.crust) / 0.6)
				crustN += 1
			end
		end
		-- Uneven cuts cook unevenly: consistency scales doneness accuracy.
		parts.doneness = m.doneness * (0.7 + 0.3 * consSum / n)
		parts.flavor = m.flavorSim
		parts.temp = Cook.tempScore(plateTemp, m.dish.serveTemp)
	else
		local ok = 0
		for _, p in plated do
			if p.stage ~= "Raw" and p.stage ~= "Overcooked" and p.stage ~= "Burnt" then
				ok += 1
			end
		end
		parts.doneness = ok / n
		parts.flavor = if m then m.flavorSim * 0.8 else 0.3
		parts.temp = 1 - math.min(1, math.abs(plateTemp - 60) / 40)
	end
	parts.texture = (texSum / n) * (if crustN > 0 then 0.5 + 0.5 * crustSum / crustN else 1)

	local wantsGarnish = m ~= nil and kind ~= "Experiment" and m.dish.garnish ~= nil
	local garnishOk = not wantsGarnish
	if wantsGarnish and garnishIdx and m then
		local g = plated[garnishIdx]
		garnishOk = g ~= nil and g.category == m.dish.garnish and g.method == "Raw"
	end
	parts.plating = Cook.platingScore(positions, garnishOk)

	local score = 0
	for k, w in Cook.WEIGHTS do
		score += (parts[k] or 0) * w
	end
	score = math.floor(score * 1000 + 0.5) / 10
	local grade = Cook.letter(score)

	local value: number
	local name: string
	local hint: string? = nil
	if kind == "Dish" and m then
		value = m.dish.basePrice * Cook.GRADE_MULT[grade]
		name = m.dish.name
	elseif kind == "Rustic" and m then
		value = m.dish.basePrice * Cook.GRADE_MULT[grade] * 0.55
		name = m.dish.rusticName
		hint = `This was almost something better... {m.gap}`
	else
		value = rawValue * 1.2 * Cook.GRADE_MULT[grade]
		name = "Kitchen Experiment"
		hint = "This doesn't resemble any dish the townsfolk know."
	end
	return {
		kind = kind,
		dishId = if m and kind ~= "Experiment" then m.dish.id else nil,
		name = name,
		score = score,
		grade = grade,
		value = math.max(1, math.floor(value + 0.5)),
		parts = parts,
		hint = hint,
		match = if m then m.score else 0,
		plateTemp = math.floor(plateTemp * 10 + 0.5) / 10,
	}
end

-- Rhythm consistency from tap receipt times (server clock). Uses intervals between taps,
-- not absolute times, so constant network latency cancels out; 40 ms of jitter is forgiven.
function Cook.cutConsistency(times: { number }, beat: number, taps: number): number
	if #times < 2 then
		return 0.2 * #times / taps
	end
	local sum, n = 0, 0
	for i = 2, #times do
		local err = math.max(0, math.abs((times[i] - times[i - 1]) - beat) - 0.04)
		sum += math.max(0, 1 - 2 * err / beat)
		n += 1
	end
	return clamp((sum / n) * math.min(1, #times / taps), 0, 1)
end

return Cook
