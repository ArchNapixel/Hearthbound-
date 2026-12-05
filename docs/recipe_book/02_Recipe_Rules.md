# Hearthbound Recipe Book, Part 2: How the recipes are written

Parts 3–8 hold **316 dishes** (26 existing + 290 new):

| Part | Biome | Dishes |
|---|---|---|
| 3 | Thornwood Vale | 66 (26 existing + 40 new) |
| 4 | Mirefen Marsh | 54 |
| 5 | Gullcrest Shore | 52 |
| 6 | Frostpeak Highlands | 51 |
| 7 | Emberdune Wastes | 51 |
| 8 | Cross-biome fusion | 42 |

Every dish fits the existing `Dishes.luau` schema. This part explains the notation and the rules Claude Code should use to fill in the numeric fields.

---

## 1. Reading a recipe row

| Column | Meaning |
|---|---|
| **id** | Dish id (snake_case, unique) |
| **Name** | Display name |
| **T** | Dish tier (1–3) |
| **Components** | One requirement per line, separated by `·` (see below) |
| **Season** | Seasoning the ideal cook adds, in pinches: S salt, P pepper, B butter, O oil, V vinegar, Su sugar |
| **°C** | `serveTemp` |
| **Rustic** | `rusticName` |
| **Clue** | The third (final) hint, written by hand |

**Component notation:**
- `` `trout` Saute Done `` → `{ ingredient = "trout", method = "Saute", doneness = "Done" }`
- **any Root** Simmer Done → `{ category = "Root", ... }`
- **Water** Simmer → `{ category = "Liquid", method = "Simmer" }`
- **Milk** Simmer → `{ category = "Dairy", method = "Simmer" }` (milk or yak milk)
- `crust 0.8` → `crust = 0.8`
- `tender` → `tender = true`
- `opt` → `optional = true`
- No doneness written → `doneness = nil` (any stage is fine)

---

## 2. Filling in the numeric fields

### 2.1 Flavour target (`flavor`)

Work out the target from the components rather than inventing it, so every dish can actually be reached:

1. **Pick one concrete ingredient per component.** A specific id is used as-is. For a category, take the lowest-tier ingredient of that category, preferring the dish's own biome, and use `flour` for `Grain`.
2. **Get each component's flavour:**
   1. Start from the ingredient's `flavor` × 0.925 (quality 3).
   2. Volatile ingredients that are cooked: aroma × 0.5.
   3. Browning `b`: use the `crust` value if given. Otherwise use the method default: Sear 0.5, Fry 0.6, Roast 0.5, Bake 0.35, Saute 0.15, Smoke 0.2, and 0 for everything else. Then add umami +3b, sweet +b, aroma +1.5b.
   4. Smoke: add 2 × the wood's `smokeFlavor`. Use the biome's wood (Vale: apple_wood; Marsh: peat_block; Shore: driftwood; Frost: pine_wood; Ember: emberwood). If a recipe's Clue names a wood, use that one.
3. **Broth** (Water or Milk component): 0.5 × the average of the potted components, plus the liquid's own flavour.
4. **Mix:** take the weighted mean, the same as `Cook.mixFlavor`. Herb weighs 0.5; everything else, including broth, weighs 1.
5. **Seasoning:** for each pinch type, add pinchFlavor × count × 0.9.
6. **Finish:** clamp to 0–10, round to the nearest 0.5, and drop any axis below 0.5.

Keep the existing 26 dishes' hand-tuned flavour vectors as they are.

### 2.2 Base price (`basePrice`)

`basePrice = round_to_even( (8 + 2.4 × V + 3 × N) × (1 + 0.12 × (tier − 1)) )`

- **V:** the summed `value` of the concrete ingredients for the non-optional, non-liquid components.
- **N:** the number of those components.

### 2.3 Restorative

`restorative = true` for every dish that has a Water or Milk component, i.e. every soup, stew and braise.

### 2.4 Hints (3 per dish, revealed in order)

1. **Hint 1, what goes in:** list the non-optional ingredients by cooking method, with plain names for categories ("a root vegetable", "an onion of some kind", "mushrooms"). Example: *"Snow hare leg, a root vegetable and juniper berry simmered, in water."*
2. **Hint 2, the technique:** the first of these that applies:
   - A tender component: "The X is tough - it needs a long, gentle cook in liquid."
   - Rare or Medium doneness: "Keep the X rare." / "Take the X off while the middle is still pink." / "Barely opaque." / "While the yolk still trembles."
   - crust ≥ 0.8: "Give the X a deep, dark crust."
   - Smoke: "Low heat and patience - smoke is slow."
   - Some components are Raw: "The X never touches the heat."
   - Otherwise: "Cooked through, but not a moment longer."
3. **Hint 3:** the **Clue** column, verbatim.

---

## 3. Rules every recipe follows

These come from how `Cook.match` and the stations actually behave. Claude Code should enforce them with a data test (§4).

1. **Methods have to be physically possible:**
   - In the Oven, Meat, Fish and Shellfish **Roast**; everything else (fruit, roots, grain, nuts, greens, eggs, insects, honey) **Bakes**.
   - The Smoker gives **Smoke** only when wood is loaded.
   - Carcasses never appear on a plate.
2. **Pot dishes list their liquid** as a component (Water or Milk). Otherwise the broth counts as an extra and costs 0.12 of the structure score.
   - Two existing dishes break this rule: `herb_potatoes` and `bramble_compote`. Add `{ category = "Liquid", method = "Boil" }` and `{ category = "Liquid", method = "Simmer" }` to them.
   - Also, `honey_venison` and `roast_boar` ask for honey and apple to **Roast**, but the Oven always Bakes them. Change those two components to `Bake`. Matching already gives 0.9 credit, so nothing breaks; it just becomes exact.
3. **Tender is used only on tough cuts** (toughness > 0.4), and only with Simmer or Boil.
4. **Size:** at most 6 plate entries (a pot counts as one) and 8 parts.
5. **No two dishes share the same structure.** Every dish has at least one specific ingredient, or a method combination, that sets it apart.
   - A few dishes deliberately extend a generic one, e.g. *Pheasant Egg Omelette* extends *Sunny Fried Egg*. A plain egg plate still matches the generic dish, and the full version matches its own dish with a higher structure score.
6. **Cross-biome play:** any category requirement accepts that category from **any** biome. For example, a Marsh stew asking for "any Root" works just as well with a Vale carrot or a Frostpeak glacier lily. That is the sandbox rule; Part 8 adds dishes that *require* ingredients from two or more biomes.

---

## 4. Validation test for Claude Code (tests/dishes.test.luau)

For every dish, build its "ideal plate": one concrete ingredient per component, at the required method and doneness, with flavour equal to the target. Then:

1. Run `Cook.bestMatch` over **all** dishes. It must return this dish, with `structure = 1`.
2. List any other dish that reaches `structure ≥ 0.85` **and** `score ≥ 0.85` on that plate. These are near-collisions; review them by hand.
3. Assert every ingredient id exists and every method is possible at its station (rule 1).
4. Assert the size limits (rule 4).

---

## 5. Library books (one per biome and tier)

| Biome | T1 (25 g) | T2 (70 g) | T3 (200 g) |
|---|---|---|---|
| Thornwood Vale | Hearth & Home Cookery *(existing)* | The Forest Larder *(existing)* | Codex of the Old Grove *(existing)* |
| Mirefen Marsh | The Reed-Cutter's Pot | Fenland Fare | Secrets of Blackwater |
| Gullcrest Shore | Tidewrack Suppers | The Cliffside Galley | Treasures of the Sunken Reef |
| Frostpeak Highlands | Pinefoot Provisions | The Alpine Hearth | Glacier Crown Banquets |
| Emberdune Wastes | Saltpan Street Food | The Oasis Kitchen | Feasts of the Caldera |
| Fusion dishes | — | The Wanderer's Cookbook (any fusion dish, 120 g) | — |

The existing Vale books now only reveal Vale dishes.
