-- Run: luau tests/dishes.test.luau   (Recipe Book Part 2 §4: every dish is reachable and distinct)
local Cook = require("../src/shared/Cooking/Cook")
local IngMod = require("../src/shared/Data/Ingredients")
local Ing = IngMod.byId
local Dishes = require("../src/shared/Data/Dishes").all

-- Same pick as tools/gen_dishes.py: the lowest-tier non-pinch ingredient of a category, flour for Grain.
local function concrete(req): string
	if req.ingredient then
		return req.ingredient
	end
	local fixed = ({ Grain = "flour", Liquid = "water", Dairy = "milk" })[req.category]
	if fixed then
		return fixed
	end
	local best
	for _, d in IngMod.list do
		if d.category == req.category and not d.pinchesPerUnit and (not best or d.tier < best.tier) then
			best = d
		end
	end
	return assert(best, "no ingredient of category " .. tostring(req.category)).id
end

local POT = { Simmer = true, Boil = true }
local METHODS = { Sear = true, Saute = true, Simmer = true, Boil = true, Roast = true, Bake = true, Fry = true, Smoke = true, Raw = true }
local ROASTS = { Meat = true, Fish = true, Shellfish = true }

-- Existing dishes with a pot liquid that were never flagged restorative (kept as they were).
local NOT_SOUPS = { herb_potatoes = true, bramble_compote = true, crayfish_boil = true }

local errors, nearMisses = {}, {}
local function fail(d, msg)
	table.insert(errors, `{d.id}: {msg}`)
end

for _, d in Dishes do
	-- Rules 1, 3, 4: ids exist, methods are physically possible, size limits.
	local plated = {}
	local entries, pot = 0, false
	for _, r in d.components do
		if r.ingredient and not Ing[r.ingredient] then
			fail(d, "unknown ingredient " .. r.ingredient)
			continue
		end
		local def = Ing[concrete(r)]
		local cat = def.category
		if not METHODS[r.method] then
			fail(d, "unknown method " .. r.method)
		end
		if cat == "Carcass" then
			fail(d, "carcass on the plate")
		end
		if r.method == "Roast" and not ROASTS[cat] then
			fail(d, `{def.id} can't Roast (the oven bakes {cat})`)
		elseif r.method == "Bake" and ROASTS[cat] then
			fail(d, `{def.id} can't Bake (the oven roasts {cat})`)
		end
		if def.toughness > 0.4 and r.method ~= "Raw" and not POT[r.method] and (r.doneness or "Done") ~= "Rare" and (r.doneness or "Done") ~= "Medium" then
			fail(d, `tough {def.id} (toughness {def.toughness}) can't pass Medium with {r.method}`)
		end
		if POT[r.method] or def.liquid then
			pot = true
		else
			entries += 1
		end
		if not r.optional then
			table.insert(plated, {
				ing = def.id, name = def.name, category = cat, method = r.method,
				stage = if r.method == "Raw" then "Raw" else (r.doneness or "Done"),
				browning = r.crust or 0, toughness = def.toughness, consistency = 1, cut = "Whole",
				q = 3, washed = true, gutted = true, stuck = false, oilAbs = 0, dry = 0, temp = d.serveTemp,
				flavor = d.flavor, weight = 1, value = def.value,
			})
		end
	end
	if pot then
		entries += 1
	end
	if entries > 6 or #d.components > 8 then
		fail(d, `too big ({entries} plate entries, {#d.components} parts)`)
	end
	local hasLiquid, potted = false, false
	for _, r in d.components do
		hasLiquid = hasLiquid or r.category == "Liquid" or r.category == "Dairy"
		potted = potted or (POT[r.method] and r.category ~= "Liquid" and r.category ~= "Dairy")
	end
	if potted and not hasLiquid then
		fail(d, "simmers or boils but lists no pot liquid (rule 2)")
	end
	if hasLiquid and not d.restorative and not NOT_SOUPS[d.id] then
		fail(d, "has a pot liquid but isn't restorative (rule 2.3)")
	end

	-- §4.1: the ideal plate must match this dish with full structure.
	local best = Cook.bestMatch(Dishes, plated, d.flavor)
	if not best or best.dish.id ~= d.id then
		fail(d, `ideal plate matches {best and best.dish.id or "nothing"} instead`)
	elseif best.structure < 1 then
		fail(d, ("structure %.2f on its own ideal plate"):format(best.structure))
	end
	-- §4.2: near-collisions, for review by hand.
	for _, o in Dishes do
		if o.id ~= d.id then
			local m = Cook.match(o, plated, d.flavor)
			if m.structure >= 0.85 and m.score >= 0.85 then
				table.insert(nearMisses, ("%s -> %s (structure %.2f, score %.2f)"):format(d.id, o.id, m.structure, m.score))
			end
		end
	end
end

-- Forgiveness must not rescue a ruined plate: every part burnt grades C or worse.
for _, d in Dishes do
	local burnt = {}
	for _, r in d.components do
		local def = Ing[concrete(r)]
		if not r.optional then
			table.insert(burnt, {
				ing = def.id, name = def.name, category = def.category, method = r.method, stage = "Burnt",
				browning = 1, toughness = def.toughness, consistency = 0.5, cut = "Whole", q = 3, washed = true,
				gutted = true, stuck = true, oilAbs = 0, dry = 1, temp = 20, flavor = d.flavor, weight = 1, value = def.value,
			})
		end
	end
	local grade = Cook.evaluate(Dishes, burnt).grade
	if grade == "S" or grade == "A" or grade == "B" then
		fail(d, "burnt plate still grades " .. grade)
	end
end

print(`{#Dishes} dishes checked`)
if #nearMisses > 0 then
	print(`{#nearMisses} near-collisions (review by hand):`)
	for _, s in nearMisses do
		print("  " .. s)
	end
end
if #errors > 0 then
	for _, e in errors do
		print("FAIL " .. e)
	end
	error(`{#errors} dish errors`)
end
print("dish tests passed")
