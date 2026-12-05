# Hearthbound: current state for recipe design

This is a snapshot of the codebase on 2026-12-05 (branch `main`), for designing the full recipe book. No code was changed. Blocks marked "verbatim" are copied unedited from the file and lines named. The summary tables are generated from the same data modules, which were loaded and dumped rather than retyped.

**Headline facts:**
- There are **39** ingredients, not 33.
- There are **26** dishes, **6** cooking stations and **4** monsters.
- Thornwood Vale has **4** zones, one of which is empty.
- A dish requirement matches either one ingredient id or one `category`. There are no multi-tags yet.

## 1. Ingredients

The registry is `src/shared/Data/Ingredients.luau`, data only (`Ingredients.byId[id]`). An older `IngredientDef` type in `src/shared/Types.luau` is **stale and unused** (see Gaps).

### 1.1 Summary table (generated from the module)

**Column key:**
- **Flavour columns (0-10):** sa = salty, sw = sweet, so = sour, bi = bitter, um = umami, fa = fat, he = heat, ar = aroma.
- **Pinch items** have an empty `flavor`. What one pinch adds (`pinchFlavor`) is in the Notes column.
- **Half-life** is in hours. "never" means 100 000 h or more.
- **Value** is the raw gold value at quality 3 and full freshness. **Buy** is `marketPrice`.
- **Burn x** is `burnRate` (blank = 1).

| id | name | tier | category | source | base quality | sa | sw | so | bi | um | fa | he | ar | half-life | wash | gut | butcher yields | doneness class | burn x | value | buy | notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `salt` | Salt | 0 | Seasoning | Market staple | n/a (pinches) |  |  |  |  |  |  |  |  | never |  |  |  | none (not cooked) |  | 2 | 4 | 20 pinches/unit; a pinch adds salty 4; grindable; cookModel Dose, thickness 0.1, weight 0.1 |
| `sugar` | Sugar | 0 | Sweetener | Market staple | n/a (pinches) |  |  |  |  |  |  |  |  | never |  |  |  | none (not cooked) |  | 2 | 5 | 20 pinches/unit; a pinch adds sweet 4; cookModel Dose, thickness 0.1, weight 0.1 |
| `vinegar` | Vinegar | 0 | Acid | Market staple | n/a (pinches) |  |  |  |  |  |  |  |  | never |  |  |  | none (not cooked) |  | 2 | 5 | 15 pinches/unit; a pinch adds aroma 0.5, sour 4; volatile aroma (fades with heat); cookModel Dose, thickness 0.1, weight 0.2 |
| `pepper` | Black Pepper | 0 | Seasoning | Market staple | n/a (pinches) |  |  |  |  |  |  |  |  | never |  |  |  | none (not cooked) |  | 3 | 6 | 20 pinches/unit; a pinch adds aroma 1.5, heat 2.5; grindable; cookModel Dose, thickness 0.1, weight 0.1 |
| `oil` | Cooking Oil | 0 | Fat | Market staple | n/a (pinches) |  |  |  |  |  |  |  |  | never |  |  |  | none (not cooked) |  | 3 | 6 | 10 pinches/unit; a pinch adds fat 2.5; fat, smokes at 205 °C; cookModel Dose, thickness 0.1, weight 0.5 |
| `butter` | Butter | 0 | Fat | Market staple | n/a (pinches) |  |  |  |  |  |  |  |  | never |  |  |  | none (not cooked) |  | 4 | 8 | 8 pinches/unit; a pinch adds aroma 1, fat 3.5, sweet 0.5; fat, smokes at 150 °C; cookModel Dose, thickness 0.1, weight 0.25 |
| `milk` | Milk | 0 | Dairy | Market staple | n/a (pinches) |  | 1.5 |  |  | 0.5 | 3 |  |  | never |  |  |  | none (not cooked) |  | 3 | 6 | 2 pinches/unit; pot liquid; cookModel Dose, thickness 0.1, weight 1 |
| `water` | Water | 0 | Liquid | Free (pot fill only, never a stack) | n/a |  |  |  |  |  |  |  |  | never |  |  |  | none (not cooked) |  | 0 |  | pot liquid; cookModel Dose, thickness 0.1, weight 1 |
| `flour` | Flour | 0 | Grain | Market staple | 3 |  | 0.5 |  |  |  |  |  |  | 2000 |  |  |  | Plant (dose) |  | 2 | 4 | cookModel Dose, thickness 0.2, weight 0.5 |
| `egg` | Egg | 0 | Egg | Market staple | 3 | 0.5 |  |  |  | 2.5 | 3 |  |  | 300 |  |  |  | Egg |  | 3 | 5 | cookModel Temp, thickness 0.25, weight 0.06 |
| `onion` | Onion | 1 | Allium | Farmer's cart | 2 (cart); rolled if gathered |  | 3 |  |  | 1 |  | 1 | 3 | 600 | yes |  |  | Plant (dose) |  | 3 | 6 | grindable; cookModel Dose, thickness 0.4, weight 0.15 |
| `carrot` | Carrot | 1 | Root | Farmer's cart | 2 (cart); rolled if gathered |  | 4 |  |  | 0.5 |  |  | 1 | 700 | yes |  |  | Plant (dose) |  | 3 | 6 | cookModel Dose, thickness 0.35, weight 0.12 |
| `potato` | Potato | 1 | Root | Farmer's cart | 2 (cart); rolled if gathered |  | 1 |  |  | 1 | 0.5 |  |  | 900 | yes |  |  | Plant (dose) |  | 3 | 6 | cookModel Dose, thickness 0.5, weight 0.2 |
| `apple` | Red Apple | 1 | Fruit | Farmer's cart; expedition `apple_tree` (Chop, Meadow Edge) | 2 (cart); rolled if gathered |  | 5 | 3 |  |  |  |  | 2 | 400 | yes |  |  | Plant (dose) |  | 3 | 6 | cookModel Dose, thickness 0.4, weight 0.15 |
| `thyme` | Meadow Thyme | 1 | Herb | Expedition `meadow_herbs` (Forage, Meadow Edge) | rolled 1-5 |  |  |  | 1 |  |  |  | 7 | 72 | yes |  |  | Leaf (dose) |  | 4 |  | volatile aroma (fades with heat); grindable; cookModel Dose, thickness 0.05, weight 0.02 |
| `wild_garlic` | Wild Garlic | 1 | Allium | Expedition `meadow_herbs` | rolled 1-5 |  | 1 |  |  | 2 |  | 2 | 7 | 96 | yes |  |  | Leaf (dose) | 3.5 | 5 |  | grindable; cookModel Dose, thickness 0.1, weight 0.03 |
| `bramble_berry` | Bramble Berry | 1 | Fruit | Expedition `meadow_herbs` | rolled 1-5 |  | 5 | 5 |  |  |  |  | 3 | 48 | yes |  |  | Leaf (dose) |  | 4 |  | cookModel Dose, thickness 0.1, weight 0.05 |
| `rabbit` | Whole Rabbit | 1 | Carcass | Farmer's cart; expedition `meadow_warren` (Hunt, Meadow Edge) | 2 (cart); rolled if gathered |  |  |  |  | 4 | 1 |  |  | 40 |  |  | 2x rabbit_loin, 2x rabbit_leg | Game |  | 10 | 22 | can't be plated; cookModel Temp, thickness 1, weight 1.5 |
| `rabbit_loin` | Rabbit Loin | 1 | Meat | Butchering a rabbit only | inherits the carcass's |  | 0.5 |  |  | 5 | 1.5 |  |  | 36 |  |  |  | Game |  | 6 |  | cookModel Temp, thickness 0.45, weight 0.25 |
| `rabbit_leg` | Rabbit Leg | 1 | Meat | Butchering a rabbit only | inherits the carcass's |  |  |  |  | 5 | 2 |  |  | 36 |  |  |  | Game |  | 4 |  | tough (0.65): needs long moist heat; cookModel Temp, thickness 0.55, weight 0.3 |
| `apple_wood` | Apple Wood | 1 | Wood | Expedition `apple_tree` (Chop) | rolled 1-5 |  |  |  |  |  |  |  |  | never |  |  |  | none (not cooked) |  | 2 |  | smoke adds aroma 1.2, sweet 0.6; cookModel Dose, thickness 1, weight 1 |
| `slime_gel` | Slime Gel | 1 | Sweetener | Monster drop: Meadow Slime (80%, 1-2) | 1 (drop, level 2) |  | 4 | 1 |  |  |  |  |  | 200 | yes |  |  | Leaf (dose) |  | 3 |  | cookModel Dose, thickness 0.1, weight 0.1 |
| `chanterelle` | Chanterelle | 2 | Fungi | Expedition `mushrooms` (Forage, Whisperwood) | rolled 1-5 |  | 0.5 |  |  | 6 |  |  | 4 | 60 | yes |  |  | Leaf (dose) |  | 8 |  | cookModel Dose, thickness 0.15, weight 0.05 |
| `honey` | Wild Honey | 2 | Sweetener | Expedition `beehive` (Forage, Whisperwood); monster drop: Giant Wasp (35%) | rolled; 2 from the Wasp drop |  | 8 |  |  |  |  |  | 3 | never |  |  |  | none (not cooked) | 2 | 9 |  | cookModel Dose, thickness 0.1, weight 0.3 |
| `oak_wood` | Oak Wood | 2 | Wood | Expedition `oak_tree` (Chop, Whisperwood) | rolled 1-5 |  |  |  |  |  |  |  |  | never |  |  |  | none (not cooked) |  | 3 |  | smoke adds aroma 1.4, bitter 0.3, umami 0.4; cookModel Dose, thickness 1, weight 1 |
| `deer` | Whole Deer | 2 | Carcass | Expedition `deer_trail` (Hunt, Whisperwood) | rolled 1-5 |  |  |  |  | 6 |  |  |  | 40 |  |  | 2x venison_loin, 2x venison_shank | Meat |  | 30 |  | tough (0.5): needs long moist heat; can't be plated; cookModel Temp, thickness 1, weight 8 |
| `venison_loin` | Venison Loin | 2 | Meat | Butchering a deer only | inherits the carcass's |  |  |  | 0.3 | 7 | 1.5 |  |  | 40 |  |  |  | Meat |  | 14 |  | cookModel Temp, thickness 0.5, weight 0.5 |
| `venison_shank` | Venison Shank | 2 | Meat | Butchering a deer only | inherits the carcass's |  |  |  |  | 7 | 2 |  |  | 40 |  |  |  | Meat |  | 9 |  | tough (0.8): needs long moist heat; cookModel Temp, thickness 0.6, weight 0.6 |
| `trout` | River Trout | 2 | Fish | Expedition `fishing_spot` (Fish, Riverbend) | rolled 1-5 | 1 |  |  |  | 5 | 3 |  |  | 14 | yes | yes |  | Fish |  | 10 |  | cookModel Temp, thickness 0.35, weight 0.5 |
| `crayfish` | Crayfish | 2 | Shellfish | Expedition `fishing_spot` | rolled 1-5 | 1.5 | 2 |  |  | 6 |  |  |  | 12 | yes |  |  | Fish |  | 9 |  | cookModel Temp, thickness 0.2, weight 0.1 |
| `watercress` | Watercress | 2 | Herb | Expedition `watercress_bed` (Forage, Riverbend) | rolled 1-5 |  |  |  | 2 |  |  | 2 | 4 | 36 | yes |  |  | Leaf (dose) |  | 5 |  | volatile aroma (fades with heat); grindable; cookModel Dose, thickness 0.05, weight 0.05 |
| `river_crab` | River Crab | 2 | Shellfish | Monster drop: River Crab (90%, 1-2) | 3 (drop, level 11) | 2 | 2.5 |  |  | 6 |  |  |  | 12 | yes |  |  | Fish |  | 11 |  | cookModel Temp, thickness 0.3, weight 0.4 |
| `truffle` | Black Truffle | 3 | Fungi | **None** (Old Grove has no nodes) | n/a |  |  |  | 0.5 | 8 |  |  | 9 | 50 | yes |  |  | Leaf (dose) |  | 40 |  | volatile aroma (fades with heat); cookModel Dose, thickness 0.1, weight 0.05 |
| `golden_boar` | Golden Boar | 3 | Carcass | **None** | n/a |  |  |  |  | 7 | 4 |  |  | 40 |  |  | 2x boar_chop, 2x boar_belly | Meat |  | 80 |  | tough (0.5): needs long moist heat; can't be plated; cookModel Temp, thickness 1, weight 12 |
| `boar_chop` | Golden Boar Chop | 3 | Meat | Butchering a golden boar only | inherits the carcass's |  | 1 |  |  | 7 | 4 |  |  | 40 |  |  |  | Meat |  | 30 |  | cookModel Temp, thickness 0.5, weight 0.5 |
| `boar_belly` | Golden Boar Belly | 3 | Meat | Butchering a golden boar only | inherits the carcass's |  | 1 |  |  | 6 | 7 |  |  | 40 |  |  |  | Meat |  | 24 |  | tough (0.75): needs long moist heat; cookModel Temp, thickness 0.6, weight 0.6 |
| `lake_eel` | Black Lake Eel | 3 | Fish | **None** | n/a |  | 1 |  |  | 7 | 6 |  |  | 14 | yes | yes |  | Fish |  | 32 |  | cookModel Temp, thickness 0.4, weight 0.8 |
| `moonleaf` | Moonleaf | 3 | Herb | **None** | n/a |  | 1.5 |  | 0.5 |  |  |  | 9 | 60 | yes |  |  | Leaf (dose) |  | 28 |  | volatile aroma (fades with heat); grindable; cookModel Dose, thickness 0.05, weight 0.02 |
| `ironbark` | Ironbark Wood | 3 | Wood | **None** | n/a |  |  |  |  |  |  |  |  | never |  |  |  | none (not cooked) |  | 6 |  | smoke adds aroma 1.8, sweet 0.3, umami 0.8; cookModel Dose, thickness 1, weight 1 |

**Doneness classes** are the shared tables at the top of the module. For Temp-model proteins they're core °C; for Dose-model plants they're dose units:
- MEAT 52/60/70/80, GAME 55/63/72/82, FISH 45/52/60/70, EGG 60/65/72/85
- PLANT 60/160/300/650, LEAF 10/30/70/200, NONE never
- Note: rabbit and its cuts use GAME, but every cut's **category is `Meat`**, the same as venison and boar. No category marks game.

**Prep flags in code** (`KitchenService`):
- **Wash:** any counter item can be washed. Only `needsWash` items are penalised if they aren't (quality ×0.75 in grading).
- **Gut:** only `needsGut` items (trout, lake eel). Not gutted: quality ×0.5 and +3 bitter in its flavour.
- **Butcher:** only items with `butcherInto`. The cuts inherit the carcass's quality, freshness and preservation. A `Carcass` can't be plated.
- **Grind:** only the Herb, Allium and Seasoning categories. It sets `ground` (aroma ×1.4, heat ×1.3), cut = Mince, consistency 1.

**Base quality:**
- Market staples are quality 3 (`STAPLE_QUALITY`) and cart goods quality 2 (`CART_QUALITY`), from `MarketService`.
- Gathered goods are rolled per gather (see 2.1).
- Monster ingredient drops get `clamp(1 + floor(level / 5), 1, 5)`.

### 1.2 The module

`src/shared/Data/Ingredients.luau` (verbatim)

```lua
--!strict
-- Every ingredient in the game. Adding one here needs no code changes.
-- flavor: 0..10 intensities. thickness: relative size of a whole piece (core heat-up scales with thickness^2).
-- cookModel "Temp": doneness follows the max core temperature reached (proteins: denaturation is irreversible).
-- cookModel "Dose": doneness follows thermal dose (degree-seconds above 70C / 10) - plants soften over time.
-- pinchesPerUnit: buying one unit gives this many pinches (seasonings, fats, milk); they never sit in the pantry.

export type Def = {
	id: string,
	name: string,
	category: string,
	tier: number,
	value: number,
	weight: number,
	flavor: { [string]: number },
	moisture: number,
	toughness: number,
	protein: boolean,
	needsWash: boolean,
	needsGut: boolean?,
	halfLifeHours: number,
	thickness: number,
	cookModel: string, -- "Temp" | "Dose"
	doneness: { rare: number, medium: number, done: number, over: number },
	burnRate: number?,
	pinchesPerUnit: number?,
	pinchFlavor: { [string]: number }?,
	fat: boolean?,
	smokePoint: number?,
	liquid: boolean?,
	volatile: boolean?,
	smokeFlavor: { [string]: number }?,
	butcherInto: { { id: string, count: number } }?,
	marketPrice: number?,
	cart: boolean?,
}

local MEAT = { rare = 52, medium = 60, done = 70, over = 80 }
local GAME = { rare = 55, medium = 63, done = 72, over = 82 }
local FISH = { rare = 45, medium = 52, done = 60, over = 70 }
local EGG = { rare = 60, medium = 65, done = 72, over = 85 }
local PLANT = { rare = 60, medium = 160, done = 300, over = 650 }
local LEAF = { rare = 10, medium = 30, done = 70, over = 200 }
local NONE = { rare = 1e9, medium = 1e9, done = 1e9, over = 1e9 }

local list: { Def } = {
	-- ===== Market staples (pinch resources) =====
	{ id = "salt", name = "Salt", category = "Seasoning", tier = 0, value = 2, weight = 0.1, flavor = {}, moisture = 0, toughness = 0, protein = false, needsWash = false, halfLifeHours = 1e6, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 20, pinchFlavor = { salty = 4 }, marketPrice = 4 },
	{ id = "sugar", name = "Sugar", category = "Sweetener", tier = 0, value = 2, weight = 0.1, flavor = {}, moisture = 0, toughness = 0, protein = false, needsWash = false, halfLifeHours = 1e6, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 20, pinchFlavor = { sweet = 4 }, marketPrice = 5 },
	{ id = "vinegar", name = "Vinegar", category = "Acid", tier = 0, value = 2, weight = 0.2, flavor = {}, moisture = 1, toughness = 0, protein = false, needsWash = false, halfLifeHours = 1e6, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 15, pinchFlavor = { sour = 4, aroma = 0.5 }, volatile = true, marketPrice = 5 },
	{ id = "pepper", name = "Black Pepper", category = "Seasoning", tier = 0, value = 3, weight = 0.1, flavor = {}, moisture = 0, toughness = 0, protein = false, needsWash = false, halfLifeHours = 1e6, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 20, pinchFlavor = { heat = 2.5, aroma = 1.5 }, marketPrice = 6 },
	{ id = "oil", name = "Cooking Oil", category = "Fat", tier = 0, value = 3, weight = 0.5, flavor = {}, moisture = 0, toughness = 0, protein = false, needsWash = false, halfLifeHours = 1e6, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 10, pinchFlavor = { fat = 2.5 }, fat = true, smokePoint = 205, marketPrice = 6 },
	{ id = "butter", name = "Butter", category = "Fat", tier = 0, value = 4, weight = 0.25, flavor = {}, moisture = 0, toughness = 0, protein = false, needsWash = false, halfLifeHours = 1e6, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 8, pinchFlavor = { fat = 3.5, sweet = 0.5, aroma = 1 }, fat = true, smokePoint = 150, marketPrice = 8 },
	{ id = "milk", name = "Milk", category = "Dairy", tier = 0, value = 3, weight = 1, flavor = { sweet = 1.5, fat = 3, umami = 0.5 }, moisture = 1, toughness = 0, protein = false, needsWash = false, halfLifeHours = 1e6, thickness = 0.1, cookModel = "Dose", doneness = NONE, pinchesPerUnit = 2, liquid = true, marketPrice = 6 },
	{ id = "water", name = "Water", category = "Liquid", tier = 0, value = 0, weight = 1, flavor = {}, moisture = 1, toughness = 0, protein = false, needsWash = false, halfLifeHours = 1e6, thickness = 0.1, cookModel = "Dose", doneness = NONE, liquid = true },
	-- Pantry staples
	{ id = "flour", name = "Flour", category = "Grain", tier = 0, value = 2, weight = 0.5, flavor = { sweet = 0.5 }, moisture = 0.1, toughness = 0, protein = false, needsWash = false, halfLifeHours = 2000, thickness = 0.2, cookModel = "Dose", doneness = PLANT, marketPrice = 4 },
	{ id = "egg", name = "Egg", category = "Egg", tier = 0, value = 3, weight = 0.06, flavor = { umami = 2.5, fat = 3, salty = 0.5 }, moisture = 0.75, toughness = 0, protein = true, needsWash = false, halfLifeHours = 300, thickness = 0.25, cookModel = "Temp", doneness = EGG, marketPrice = 5 },
	-- Farmer's cart (convenient but pricier than foraging)
	{ id = "onion", name = "Onion", category = "Allium", tier = 1, value = 3, weight = 0.15, flavor = { sweet = 3, aroma = 3, heat = 1, umami = 1 }, moisture = 0.85, toughness = 0.1, protein = false, needsWash = true, halfLifeHours = 600, thickness = 0.4, cookModel = "Dose", doneness = PLANT, marketPrice = 6, cart = true },
	{ id = "carrot", name = "Carrot", category = "Root", tier = 1, value = 3, weight = 0.12, flavor = { sweet = 4, aroma = 1, umami = 0.5 }, moisture = 0.85, toughness = 0.2, protein = false, needsWash = true, halfLifeHours = 700, thickness = 0.35, cookModel = "Dose", doneness = PLANT, marketPrice = 6, cart = true },
	{ id = "potato", name = "Potato", category = "Root", tier = 1, value = 3, weight = 0.2, flavor = { sweet = 1, umami = 1, fat = 0.5 }, moisture = 0.8, toughness = 0.2, protein = false, needsWash = true, halfLifeHours = 900, thickness = 0.5, cookModel = "Dose", doneness = PLANT, marketPrice = 6, cart = true },
	{ id = "apple", name = "Red Apple", category = "Fruit", tier = 1, value = 3, weight = 0.15, flavor = { sweet = 5, sour = 3, aroma = 2 }, moisture = 0.85, toughness = 0.1, protein = false, needsWash = true, halfLifeHours = 400, thickness = 0.4, cookModel = "Dose", doneness = PLANT, marketPrice = 6, cart = true },
	-- ===== Meadow Edge (T1) =====
	{ id = "thyme", name = "Meadow Thyme", category = "Herb", tier = 1, value = 4, weight = 0.02, flavor = { aroma = 7, bitter = 1 }, moisture = 0.6, toughness = 0, protein = false, needsWash = true, halfLifeHours = 72, thickness = 0.05, cookModel = "Dose", doneness = LEAF, volatile = true },
	{ id = "wild_garlic", name = "Wild Garlic", category = "Allium", tier = 1, value = 5, weight = 0.03, flavor = { aroma = 7, heat = 2, umami = 2, sweet = 1 }, moisture = 0.7, toughness = 0, protein = false, needsWash = true, halfLifeHours = 96, thickness = 0.1, cookModel = "Dose", doneness = LEAF, burnRate = 3.5 },
	{ id = "bramble_berry", name = "Bramble Berry", category = "Fruit", tier = 1, value = 4, weight = 0.05, flavor = { sweet = 5, sour = 5, aroma = 3 }, moisture = 0.9, toughness = 0, protein = false, needsWash = true, halfLifeHours = 48, thickness = 0.1, cookModel = "Dose", doneness = LEAF },
	{ id = "rabbit", name = "Whole Rabbit", category = "Carcass", tier = 1, value = 10, weight = 1.5, flavor = { umami = 4, fat = 1 }, moisture = 0.7, toughness = 0.4, protein = true, needsWash = false, halfLifeHours = 40, thickness = 1, cookModel = "Temp", doneness = GAME, butcherInto = { { id = "rabbit_loin", count = 2 }, { id = "rabbit_leg", count = 2 } }, marketPrice = 22, cart = true },
	{ id = "rabbit_loin", name = "Rabbit Loin", category = "Meat", tier = 1, value = 6, weight = 0.25, flavor = { umami = 5, fat = 1.5, sweet = 0.5 }, moisture = 0.72, toughness = 0.15, protein = true, needsWash = false, halfLifeHours = 36, thickness = 0.45, cookModel = "Temp", doneness = GAME },
	{ id = "rabbit_leg", name = "Rabbit Leg", category = "Meat", tier = 1, value = 4, weight = 0.3, flavor = { umami = 5, fat = 2 }, moisture = 0.7, toughness = 0.65, protein = true, needsWash = false, halfLifeHours = 36, thickness = 0.55, cookModel = "Temp", doneness = GAME },
	{ id = "apple_wood", name = "Apple Wood", category = "Wood", tier = 1, value = 2, weight = 1, flavor = {}, moisture = 0.2, toughness = 1, protein = false, needsWash = false, halfLifeHours = 1e6, thickness = 1, cookModel = "Dose", doneness = NONE, smokeFlavor = { sweet = 0.6, aroma = 1.2 } },
	{ id = "slime_gel", name = "Slime Gel", category = "Sweetener", tier = 1, value = 3, weight = 0.1, flavor = { sweet = 4, sour = 1 }, moisture = 0.95, toughness = 0, protein = false, needsWash = true, halfLifeHours = 200, thickness = 0.1, cookModel = "Dose", doneness = LEAF },
	-- ===== Whisperwood (T2) =====
	{ id = "chanterelle", name = "Chanterelle", category = "Fungi", tier = 2, value = 8, weight = 0.05, flavor = { umami = 6, aroma = 4, sweet = 0.5 }, moisture = 0.9, toughness = 0.1, protein = false, needsWash = true, halfLifeHours = 60, thickness = 0.15, cookModel = "Dose", doneness = LEAF },
	{ id = "honey", name = "Wild Honey", category = "Sweetener", tier = 2, value = 9, weight = 0.3, flavor = { sweet = 8, aroma = 3 }, moisture = 0.2, toughness = 0, protein = false, needsWash = false, halfLifeHours = 1e5, thickness = 0.1, cookModel = "Dose", doneness = NONE, burnRate = 2 },
	{ id = "oak_wood", name = "Oak Wood", category = "Wood", tier = 2, value = 3, weight = 1, flavor = {}, moisture = 0.2, toughness = 1, protein = false, needsWash = false, halfLifeHours = 1e6, thickness = 1, cookModel = "Dose", doneness = NONE, smokeFlavor = { aroma = 1.4, bitter = 0.3, umami = 0.4 } },
	{ id = "deer", name = "Whole Deer", category = "Carcass", tier = 2, value = 30, weight = 8, flavor = { umami = 6 }, moisture = 0.7, toughness = 0.5, protein = true, needsWash = false, halfLifeHours = 40, thickness = 1, cookModel = "Temp", doneness = MEAT, butcherInto = { { id = "venison_loin", count = 2 }, { id = "venison_shank", count = 2 } } },
	{ id = "venison_loin", name = "Venison Loin", category = "Meat", tier = 2, value = 14, weight = 0.5, flavor = { umami = 7, fat = 1.5, bitter = 0.3 }, moisture = 0.72, toughness = 0.2, protein = true, needsWash = false, halfLifeHours = 40, thickness = 0.5, cookModel = "Temp", doneness = MEAT },
	{ id = "venison_shank", name = "Venison Shank", category = "Meat", tier = 2, value = 9, weight = 0.6, flavor = { umami = 7, fat = 2 }, moisture = 0.7, toughness = 0.8, protein = true, needsWash = false, halfLifeHours = 40, thickness = 0.6, cookModel = "Temp", doneness = MEAT },
	-- ===== Riverbend (T2) =====
	{ id = "trout", name = "River Trout", category = "Fish", tier = 2, value = 10, weight = 0.5, flavor = { umami = 5, fat = 3, salty = 1 }, moisture = 0.78, toughness = 0.05, protein = true, needsWash = true, needsGut = true, halfLifeHours = 14, thickness = 0.35, cookModel = "Temp", doneness = FISH },
	{ id = "crayfish", name = "Crayfish", category = "Shellfish", tier = 2, value = 9, weight = 0.1, flavor = { umami = 6, sweet = 2, salty = 1.5 }, moisture = 0.8, toughness = 0.1, protein = true, needsWash = true, halfLifeHours = 12, thickness = 0.2, cookModel = "Temp", doneness = FISH },
	{ id = "watercress", name = "Watercress", category = "Herb", tier = 2, value = 5, weight = 0.05, flavor = { bitter = 2, heat = 2, aroma = 4 }, moisture = 0.93, toughness = 0, protein = false, needsWash = true, halfLifeHours = 36, thickness = 0.05, cookModel = "Dose", doneness = LEAF, volatile = true },
	{ id = "river_crab", name = "River Crab", category = "Shellfish", tier = 2, value = 11, weight = 0.4, flavor = { umami = 6, sweet = 2.5, salty = 2 }, moisture = 0.8, toughness = 0.1, protein = true, needsWash = true, halfLifeHours = 12, thickness = 0.3, cookModel = "Temp", doneness = FISH },
	-- ===== Old Grove (T3) =====
	{ id = "truffle", name = "Black Truffle", category = "Fungi", tier = 3, value = 40, weight = 0.05, flavor = { umami = 8, aroma = 9, bitter = 0.5 }, moisture = 0.75, toughness = 0.1, protein = false, needsWash = true, halfLifeHours = 50, thickness = 0.1, cookModel = "Dose", doneness = LEAF, volatile = true },
	{ id = "golden_boar", name = "Golden Boar", category = "Carcass", tier = 3, value = 80, weight = 12, flavor = { umami = 7, fat = 4 }, moisture = 0.68, toughness = 0.5, protein = true, needsWash = false, halfLifeHours = 40, thickness = 1, cookModel = "Temp", doneness = MEAT, butcherInto = { { id = "boar_chop", count = 2 }, { id = "boar_belly", count = 2 } } },
	{ id = "boar_chop", name = "Golden Boar Chop", category = "Meat", tier = 3, value = 30, weight = 0.5, flavor = { umami = 7, fat = 4, sweet = 1 }, moisture = 0.68, toughness = 0.25, protein = true, needsWash = false, halfLifeHours = 40, thickness = 0.5, cookModel = "Temp", doneness = MEAT },
	{ id = "boar_belly", name = "Golden Boar Belly", category = "Meat", tier = 3, value = 24, weight = 0.6, flavor = { umami = 6, fat = 7, sweet = 1 }, moisture = 0.6, toughness = 0.75, protein = true, needsWash = false, halfLifeHours = 40, thickness = 0.6, cookModel = "Temp", doneness = MEAT },
	{ id = "lake_eel", name = "Black Lake Eel", category = "Fish", tier = 3, value = 32, weight = 0.8, flavor = { umami = 7, fat = 6, sweet = 1 }, moisture = 0.7, toughness = 0.3, protein = true, needsWash = true, needsGut = true, halfLifeHours = 14, thickness = 0.4, cookModel = "Temp", doneness = FISH },
	{ id = "moonleaf", name = "Moonleaf", category = "Herb", tier = 3, value = 28, weight = 0.02, flavor = { aroma = 9, sweet = 1.5, bitter = 0.5 }, moisture = 0.6, toughness = 0, protein = false, needsWash = true, halfLifeHours = 60, thickness = 0.05, cookModel = "Dose", doneness = LEAF, volatile = true },
	{ id = "ironbark", name = "Ironbark Wood", category = "Wood", tier = 3, value = 6, weight = 1, flavor = {}, moisture = 0.2, toughness = 1, protein = false, needsWash = false, halfLifeHours = 1e6, thickness = 1, cookModel = "Dose", doneness = NONE, smokeFlavor = { aroma = 1.8, umami = 0.8, sweet = 0.3 } },
}

local byId: { [string]: Def } = {}
for _, d in list do
	assert(not byId[d.id], "duplicate ingredient " .. d.id)
	byId[d.id] = d
end

return { list = list, byId = byId }
```

## 2. Biomes and spawning

**Maps that exist:**
- **Emberhollow:** the hub town (market, library, guild, plots). No gathering.
- **Thornwood Vale:** the only expedition map. Its 4 zones:
  - **Meadow Edge:** T1, Lv 1-8, safe
  - **Whisperwood:** T2, Lv 8-18
  - **Riverbend:** T2, Lv 8-18
  - **Old Grove:** T3, Lv 18-30, **stubbed**. It has `nodes = {}`, `monsters.cap = 0` and `dispatchable = false`. The file says "Old Grove nodes and monsters arrive with Tier 3 in P9".

Zone geometry is in `src/shared/Data/WorldLayout.luau` (`WorldLayout.Vale.zones`).

Zone `levels` are **display only** (the ExpeditionController dispatch list and ValeBuilder signs). Nothing gates dispatch on adventurer level. Dispatch checks only `dispatchable`, and that a targeted node has been scouted.

### 2.1 How gathering works

- **Nodes:** `ValeBuilder` scatters `count` nodes of each `NodeSpec` in its zone. Placement is random inside the zone, unless `placement` is `river` (along the banks) or `fishing` (WorldLayout fishing spots).
- **Focus:** a party is dispatched with a focus: Hunt, Forage, Fish or Chop. That maps to the Hunting, Foraging, Fishing and Woodcutting skills (`Adv.FOCUS_SKILL`), and pawns seek nodes of that `kind`.
- **Gather time:** `lt.time / gatherSpeed`.
  - `gatherSpeed = (1 + AGI·0.01 + FIN·0.01 + skillLvl·0.03) × (1 + mods.gatherSpeed)`.
  - Ration buffs speed it up, and starving slows it (×0.8).
- **One gather is one weighted roll** (`Adv.rollGather`):
  - `gatherPower = (PER·0.5 + FIN·0.5 + skillLvl·2 + tool bonus) × class skill affinity`. Affinity is 1.3 for the class's own skill, 0.9-1.0 otherwise.
  - Count = `floor(base × (1 + power/40) × (1 + yield mods) + rand)`, where base is rolled between the entry's min and max.
  - Quality = `1.5 + tier + (power − 6·tier)/15 + quality mods ± 0.6 noise`, rounded and clamped to 1..5.
  - Perks add `+0.5 quality_<Skill>` or `+20-25% yield_<Skill>`.
- **After a gather:**
  - The node respawns after `respawn` seconds.
  - Skill XP `lt.xp` and character XP `lt.xp/2` are granted.
  - It costs 4 stamina.
- **Bag:** items go into the party bag, which has a carry weight limit (ingredient `weight`). The bag is deposited into the pantry on return, and stacks keep their harvest timestamp.

### 2.2 Config

`src/shared/Data/Zones.luau` (verbatim)

```lua
--!strict
-- Thornwood Vale zones. Geometry (centre/size) lives in WorldLayout.Vale.zones under the same id.
-- nodes: gathering nodes ValeBuilder scatters inside the zone (placement "river" = along the river
-- banks, "fishing" = WorldLayout fishing spots). kind maps to a party focus (Hunt/Forage/Fish/Chop).
-- lighting is applied on the client by ZoneLightingController when a player is inside the zone.
-- monsters: kinds (Data/Monsters ids) MonsterService spawns near parties in the zone, up to cap alive.
-- PvP flags are read in P7; Old Grove nodes and monsters arrive with Tier 3 in P9.

export type NodeSpec = { kind: string, loot: string, count: number, respawn: number, placement: string?, model: string }
export type Lighting = { clockTime: number, brightness: number, ambient: Color3, outdoorAmbient: Color3, density: number, haze: number, color: Color3, decay: Color3 }
export type Zone = {
	id: string,
	name: string,
	tier: number,
	levels: { number },
	safe: boolean,
	dispatchable: boolean,
	lighting: Lighting,
	trees: number, -- decorative trees scattered by ValeBuilder
	treeScale: { number },
	treeColor: Color3,
	treeAsset: string, -- Data/Assets name used for this zone's decorative trees
	nodes: { NodeSpec },
	monsters: { cap: number, kinds: { string } },
}

local list: { Zone } = {
	{
		id = "MeadowEdge", name = "Meadow Edge", tier = 1, levels = { 1, 8 }, safe = true, dispatchable = true,
		lighting = { clockTime = 14, brightness = 2.4, ambient = Color3.fromRGB(80, 70, 60), outdoorAmbient = Color3.fromRGB(150, 140, 120), density = 0.25, haze = 1, color = Color3.fromRGB(255, 230, 200), decay = Color3.fromRGB(210, 170, 120) },
		trees = 35, treeScale = { 0.8, 1.2 }, treeColor = Color3.fromRGB(90, 150, 70), treeAsset = "Nature.Tree",
		nodes = {
			{ kind = "Forage", loot = "meadow_herbs", count = 26, respawn = 75, model = "Bush" },
			{ kind = "Hunt", loot = "meadow_warren", count = 10, respawn = 120, model = "Warren" },
			{ kind = "Chop", loot = "apple_tree", count = 14, respawn = 150, model = "AppleTree" },
		},
		monsters = { cap = 4, kinds = { "slime" } },
	},
	{
		id = "Whisperwood", name = "Whisperwood", tier = 2, levels = { 8, 18 }, safe = false, dispatchable = true,
		lighting = { clockTime = 15.5, brightness = 1.4, ambient = Color3.fromRGB(50, 60, 50), outdoorAmbient = Color3.fromRGB(90, 110, 90), density = 0.45, haze = 2, color = Color3.fromRGB(170, 200, 170), decay = Color3.fromRGB(90, 120, 90) },
		trees = 140, treeScale = { 1.2, 1.9 }, treeColor = Color3.fromRGB(45, 95, 55), treeAsset = "Nature.ForestTree",
		nodes = {
			{ kind = "Forage", loot = "mushrooms", count = 18, respawn = 100, model = "Mushrooms" },
			{ kind = "Forage", loot = "beehive", count = 7, respawn = 180, model = "Beehive" },
			{ kind = "Hunt", loot = "deer_trail", count = 7, respawn = 200, model = "DeerTrail" },
			{ kind = "Chop", loot = "oak_tree", count = 18, respawn = 160, model = "OakTree" },
		},
		monsters = { cap = 6, kinds = { "wolf", "giant_wasp" } },
	},
	{
		id = "Riverbend", name = "Riverbend", tier = 2, levels = { 8, 18 }, safe = false, dispatchable = true,
		lighting = { clockTime = 13, brightness = 2.0, ambient = Color3.fromRGB(70, 75, 85), outdoorAmbient = Color3.fromRGB(130, 140, 160), density = 0.3, haze = 1.5, color = Color3.fromRGB(210, 225, 240), decay = Color3.fromRGB(140, 160, 190) },
		trees = 40, treeScale = { 0.9, 1.4 }, treeColor = Color3.fromRGB(70, 130, 80), treeAsset = "Nature.RiverTree",
		nodes = {
			{ kind = "Fish", loot = "fishing_spot", count = 4, respawn = 90, placement = "fishing", model = "Dock" },
			{ kind = "Forage", loot = "watercress_bed", count = 12, respawn = 80, placement = "river", model = "Cress" },
		},
		monsters = { cap = 4, kinds = { "river_crab" } },
	},
	{
		id = "OldGrove", name = "Old Grove", tier = 3, levels = { 18, 30 }, safe = false, dispatchable = false,
		lighting = { clockTime = 17.8, brightness = 0.8, ambient = Color3.fromRGB(40, 35, 55), outdoorAmbient = Color3.fromRGB(60, 55, 80), density = 0.6, haze = 3, color = Color3.fromRGB(120, 110, 150), decay = Color3.fromRGB(60, 50, 80) },
		trees = 26, treeScale = { 3, 4.5 }, treeColor = Color3.fromRGB(40, 60, 50), treeAsset = "Nature.AncientTree",
		nodes = {},
		monsters = { cap = 0, kinds = {} },
	},
}

local byId: { [string]: Zone } = {}
for _, z in list do
	byId[z.id] = z
end
return { list = list, byId = byId }
```

`src/shared/Data/LootTables.luau` (verbatim)

```lua
--!strict
-- What a gathering node yields. skill: gathering skill used; time: base seconds per gather;
-- xp: skill XP per gather (character XP is half); entries: weighted ingredient rolls.
export type Entry = { id: string, w: number, min: number, max: number }
export type Table = { skill: string, time: number, xp: number, entries: { Entry } }

local tables: { [string]: Table } = {
	meadow_herbs = { skill = "Foraging", time = 4, xp = 6, entries = {
		{ id = "thyme", w = 5, min = 1, max = 2 },
		{ id = "wild_garlic", w = 3, min = 1, max = 2 },
		{ id = "bramble_berry", w = 4, min = 2, max = 4 },
	} },
	meadow_warren = { skill = "Hunting", time = 6, xp = 10, entries = { { id = "rabbit", w = 1, min = 1, max = 1 } } },
	apple_tree = { skill = "Woodcutting", time = 6, xp = 8, entries = {
		{ id = "apple_wood", w = 3, min = 1, max = 2 },
		{ id = "apple", w = 2, min = 1, max = 3 },
	} },
	mushrooms = { skill = "Foraging", time = 5, xp = 12, entries = { { id = "chanterelle", w = 1, min = 1, max = 3 } } },
	beehive = { skill = "Foraging", time = 7, xp = 14, entries = { { id = "honey", w = 1, min = 1, max = 1 } } },
	deer_trail = { skill = "Hunting", time = 10, xp = 22, entries = { { id = "deer", w = 1, min = 1, max = 1 } } },
	oak_tree = { skill = "Woodcutting", time = 7, xp = 12, entries = { { id = "oak_wood", w = 1, min = 1, max = 2 } } },
	fishing_spot = { skill = "Fishing", time = 8, xp = 16, entries = {
		{ id = "trout", w = 5, min = 1, max = 1 },
		{ id = "crayfish", w = 4, min = 1, max = 3 },
	} },
	watercress_bed = { skill = "Foraging", time = 4, xp = 10, entries = { { id = "watercress", w = 1, min = 1, max = 3 } } },
}
return tables
```

`src/shared/Expedition/Adv.luau, lines 241-262` (verbatim)

```lua
-- One gather: weighted pick from the loot table, yield scaled by power and yield mods,
-- quality = tier baseline + power above the tier's expectation (6 per tier) + mods + noise.
function Adv.rollGather(rng: Rng, lt: any, power: number, tier: number, qualityMod: number, yieldMod: number): { id: string, q: number, n: number }
	local total = 0
	for _, e in lt.entries do
		total += e.w
	end
	local r = rng() * total
	local pick = lt.entries[1]
	for _, e in lt.entries do
		r -= e.w
		if r <= 0 then
			pick = e
			break
		end
	end
	local base = Adv.int(rng, pick.min, pick.max)
	local n = math.max(1, math.floor(base * (1 + power / 40) * (1 + yieldMod) + rng()))
	local qRaw = 1.5 + tier + (power - 6 * tier) / 15 + qualityMod + (rng() - 0.5) * 1.2
	local q = math.clamp(math.floor(qRaw + 0.5), 1, 5)
	return { id = pick.id, q = q, n = n }
end
```

`src/shared/Expedition/Adv.luau, lines 135-143` (verbatim)

```lua
	for _, skill in Adv.SKILLS do
		local lvl = (a.skills[skill] and a.skills[skill].level) or 1
		local affinity = (class and class.skills[skill]) or 1
		-- Power: perception finds the good stuff, finesse extracts it, skill and tools multiply both.
		gp[skill] = (s.PER * 0.5 + s.FIN * 0.5 + lvl * 2 + (g.tools[skill] or 0)) * affinity
		gs[skill] = (1 + s.AGI * 0.01 + s.FIN * 0.01 + lvl * 0.03) * math.max(0.2, 1 + (m.gatherSpeed or 0))
		q[skill] = (m.quality or 0) + (m["quality_" .. skill] or 0)
		y[skill] = m["yield_" .. skill] or 0
	end
```

### 2.3 Monsters and drops

`MonsterService` spawns each zone's `monsters.kinds` near parties, up to `cap` alive. On a kill, every drop is rolled **independently** (`Combat.rollDrops`: the chance, then a uniform count in min..max). Each drop kind goes to a different place:
- **`Ingredient`:** into the party bag, at quality `clamp(1 + floor(level/5), 1, 5)`.
- **`Material`:** into `materials`, for crafting (P9).
- **`Consumable`:** into `consumables`.
  - `recipe_scrap` is one of these, and it **does drop now** (8-12%).
  - A scrap is read from the Journal for a random hint.

`src/shared/Data/Monsters.luau` (verbatim)

```lua
--!strict
-- Thornwood Vale monsters (P5). Data only: MonsterService spawns them near parties (per-zone caps
-- in Data/Zones `monsters`), combat math lives in Expedition/Combat.luau.
--   hp/attack/defense/crit/dodge: same meaning as adventurer derived stats
--   speed: studs/s · aggro: radius at which it notices an adventurer · leash: max distance from its
--   spawn point before it gives up and walks home (healing fully) · interval: seconds between attacks
--   xp: character XP for every adventurer still standing in the party that kills it
--   drops: each rolled independently. kind "Ingredient" -> party bag (counts toward carry weight),
--          "Material" -> exp.materials (crafting, P9), "Consumable" -> profile.consumables
--   asset: Data/Assets name (AnimationController-ready model); greybox: stand-in when it has no id

export type Drop = { kind: string, id: string, chance: number, min: number, max: number }
export type Def = {
	id: string,
	name: string,
	asset: string,
	level: number,
	hp: number,
	attack: number,
	defense: number,
	crit: number,
	dodge: number,
	speed: number,
	aggro: number,
	leash: number,
	interval: number,
	xp: number,
	drops: { Drop },
	greybox: { size: Vector3, color: Color3, shape: string }, -- shape: "Ball" | "Block"
}

local list: { Def } = {
	{
		id = "slime", name = "Meadow Slime", asset = "Monsters.Slime", level = 2,
		hp = 36, attack = 7, defense = 2, crit = 0.03, dodge = 0.02, speed = 7, aggro = 22, leash = 70, interval = 2.2, xp = 10,
		drops = {
			{ kind = "Ingredient", id = "slime_gel", chance = 0.8, min = 1, max = 2 },
			{ kind = "Material", id = "slime_core", chance = 0.25, min = 1, max = 1 },
			{ kind = "Consumable", id = "recipe_scrap", chance = 0.08, min = 1, max = 1 },
		},
		greybox = { size = Vector3.new(4, 3, 4), color = Color3.fromRGB(120, 210, 110), shape = "Ball" },
	},
	{
		id = "wolf", name = "Grey Wolf", asset = "Monsters.Wolf", level = 10,
		hp = 110, attack = 18, defense = 8, crit = 0.1, dodge = 0.08, speed = 15, aggro = 34, leash = 110, interval = 1.6, xp = 40,
		drops = {
			{ kind = "Material", id = "wolf_pelt", chance = 0.6, min = 1, max = 1 },
			{ kind = "Material", id = "wolf_fang", chance = 0.35, min = 1, max = 2 },
			{ kind = "Consumable", id = "recipe_scrap", chance = 0.12, min = 1, max = 1 },
		},
		greybox = { size = Vector3.new(2.5, 3, 6), color = Color3.fromRGB(120, 120, 125), shape = "Block" },
	},
	{
		id = "giant_wasp", name = "Giant Wasp", asset = "Monsters.GiantWasp", level = 9,
		hp = 70, attack = 15, defense = 4, crit = 0.15, dodge = 0.2, speed = 13, aggro = 28, leash = 90, interval = 1.8, xp = 34,
		drops = {
			{ kind = "Material", id = "wasp_stinger", chance = 0.5, min = 1, max = 1 },
			{ kind = "Ingredient", id = "honey", chance = 0.35, min = 1, max = 1 },
			{ kind = "Consumable", id = "recipe_scrap", chance = 0.12, min = 1, max = 1 },
		},
		greybox = { size = Vector3.new(3, 2.5, 3), color = Color3.fromRGB(230, 190, 40), shape = "Ball" },
	},
	{
		id = "river_crab", name = "River Crab", asset = "Monsters.RiverCrab", level = 11,
		hp = 130, attack = 14, defense = 14, crit = 0.05, dodge = 0.03, speed = 8, aggro = 20, leash = 70, interval = 2.0, xp = 38,
		drops = {
			{ kind = "Ingredient", id = "river_crab", chance = 0.9, min = 1, max = 2 },
			{ kind = "Material", id = "crab_shell", chance = 0.5, min = 1, max = 1 },
			{ kind = "Consumable", id = "recipe_scrap", chance = 0.1, min = 1, max = 1 },
		},
		greybox = { size = Vector3.new(5, 2, 4), color = Color3.fromRGB(200, 80, 60), shape = "Block" },
	},
}

-- Display names for crafting materials (stored in profile.materials; the Blacksmith uses them in P9).
local materials: { [string]: string } = {
	slime_core = "Slime Core",
	wolf_pelt = "Wolf Pelt",
	wolf_fang = "Wolf Fang",
	wasp_stinger = "Wasp Stinger",
	crab_shell = "Crab Shell",
}

local byId: { [string]: Def } = {}
for _, m in list do
	byId[m.id] = m
end
return { list = list, byId = byId, materials = materials }
```

`src/shared/Expedition/Combat.luau, lines 142-150` (verbatim)

```lua
function Combat.rollDrops(rng: Rng, drops: { { kind: string, id: string, chance: number, min: number, max: number } }): { { kind: string, id: string, n: number } }
	local out = {}
	for _, d in drops do
		if rng() < d.chance then
			table.insert(out, { kind = d.kind, id = d.id, n = d.min + math.floor(rng() * (d.max - d.min + 1)) })
		end
	end
	return out
end
```

## 3. Dishes

The registry is `src/shared/Data/Dishes.luau`.

**Schema:**
- A requirement (`Req`) names **either** a specific `ingredient` id **or** a `category`.
- `method` is required. It's the component's dominant cooking method.
- Optional fields:
  - `doneness`: the target stage. nil means any stage, though Burnt still scores 0.1.
  - `crust`: the target browning, judged within ±0.6.
  - `tender`: the tough cut must have softened.
  - `optional`: not counted in the structure score.
- A dish-level `garnish` is one **category**, and it only counts if it's plated **Raw**.
- Pot dishes count the pot liquid as a component, with category `Liquid` (water) or `Dairy` (milk).
- `hints` are revealed **in order**, one at a time.

### 3.1 Summary table (generated)

Each component is listed as ingredient-or-category / method / doneness and extras.

| id | name | tier | components | flavour target | serve °C | garnish | price | restorative | hints |
|---|---|---|---|---|---|---|---|---|---|
| `seared_rabbit` | Seared Rabbit Loin | 1 | `rabbit_loin` / Sear / Medium, crust 0.8 | salty 4, umami 5, fat 3, aroma 3 | 60 | Herb | 30 |  | 3 |
| `root_stew` | Hearty Root Stew | 1 | cat Root / Simmer / Done<br>cat Root / Simmer / Done<br>cat Allium / Simmer / Done<br>cat Liquid / Simmer | salty 5, sweet 3, umami 3, fat 1.5, aroma 3 | 70 |  | 26 | yes | 3 |
| `fried_egg` | Sunny Fried Egg | 1 | cat Egg / Saute / Medium | salty 3, umami 3, fat 5 | 60 |  | 14 |  | 3 |
| `herb_potatoes` | Buttered Herb Potatoes | 1 | `potato` / Boil / Done<br>cat Herb / Raw | salty 4, sweet 1, umami 1, fat 4, aroma 4 | 65 | Herb | 20 |  | 3 |
| `rabbit_stew` | Rabbit & Root Stew | 1 | `rabbit_leg` / Simmer / Done, tender<br>cat Root / Simmer / Done<br>cat Allium / Simmer / Done<br>cat Liquid / Simmer | salty 5, sweet 2, umami 6, fat 2.5, aroma 3 | 70 |  | 40 | yes | 3 |
| `garlic_rabbit` | Garlic Rabbit Saute | 1 | `rabbit_loin` / Saute / Done<br>`wild_garlic` / Saute / Done | salty 4, umami 5, fat 3, heat 1.5, aroma 6 | 60 |  | 34 |  | 3 |
| `bramble_compote` | Bramble Compote | 1 | `bramble_berry` / Simmer / Done<br>cat Fruit / Simmer / optional | sweet 7, sour 4, aroma 3 | 45 |  | 22 |  | 3 |
| `apple_crumble` | Apple Crumble | 1 | `apple` / Bake / Done<br>cat Grain / Bake / Done, crust 0.6 | sweet 6, sour 2, fat 4, aroma 3 | 55 |  | 30 |  | 3 |
| `meadow_salad` | Meadow Salad | 1 | cat Herb / Raw<br>cat Fruit / Raw<br>cat Allium / Raw / optional | salty 2, sweet 3, sour 4, fat 2, aroma 5 | 12 |  | 18 |  | 3 |
| `fried_rabbit` | Crisp Fried Rabbit | 1 | `rabbit_leg` / Fry / Done, crust 0.9<br>cat Grain / Fry | salty 4, umami 4, fat 6, aroma 2 | 60 |  | 38 |  | 3 |
| `butter_mushrooms` | Butter-Fried Chanterelles | 2 | `chanterelle` / Saute / Done, crust 0.6 | salty 4, umami 7, fat 5, aroma 4 | 60 | Herb | 34 |  | 3 |
| `mushroom_soup` | Creamy Mushroom Soup | 2 | cat Fungi / Simmer / Done<br>cat Allium / Simmer / Done<br>cat Dairy / Simmer | salty 4, sweet 1.5, umami 6, fat 4, aroma 3 | 70 |  | 42 | yes | 3 |
| `venison_steak` | Venison Steak | 2 | `venison_loin` / Sear / Rare, crust 0.9 | salty 4, umami 7, fat 3, heat 1, aroma 3 | 58 | Herb | 60 |  | 3 |
| `venison_braise` | Braised Venison Shank | 2 | `venison_shank` / Simmer / Done, tender<br>cat Root / Simmer / Done<br>cat Allium / Simmer / Done<br>cat Liquid / Simmer | salty 5, sweet 2, umami 7, fat 3, aroma 3 | 70 |  | 64 | yes | 3 |
| `honey_venison` | Honey-Glazed Venison | 2 | `venison_loin` / Roast / Medium, crust 0.7<br>`honey` / Roast | salty 3, sweet 5, umami 6, fat 2, aroma 3 | 60 |  | 70 |  | 3 |
| `pan_trout` | Pan-Fried Trout | 2 | `trout` / Saute / Done, crust 0.6 | salty 4, sour 2.5, umami 5, fat 5, aroma 3 | 60 | Herb | 46 |  | 3 |
| `crayfish_boil` | Riverbend Crayfish Boil | 2 | `crayfish` / Boil / Done<br>`potato` / Boil / Done<br>cat Allium / Boil / optional<br>cat Liquid / Boil | salty 6, sweet 1, umami 5, heat 3, aroma 3 | 65 |  | 48 |  | 3 |
| `smoked_trout` | Applewood Smoked Trout | 2 | `trout` / Smoke / Done | salty 5, sweet 1, umami 5, fat 3, aroma 6 | 40 |  | 52 |  | 3 |
| `watercress_soup` | Watercress Soup | 2 | `watercress` / Simmer / Medium<br>`potato` / Simmer / Done<br>cat Dairy / Simmer | salty 4, bitter 1, umami 2, fat 3, heat 1, aroma 4 | 68 |  | 36 | yes | 3 |
| `honey_cake` | Honey Cake | 2 | cat Grain / Bake / Done, crust 0.5<br>cat Egg / Bake / Done<br>`honey` / Bake | sweet 7, umami 1, fat 3, aroma 3 | 35 |  | 44 |  | 3 |
| `crab_cakes` | River Crab Cakes | 2 | `river_crab` / Fry / Done<br>cat Grain / Fry<br>cat Egg / Fry | salty 4, sour 1, umami 6, fat 5, aroma 2 | 60 |  | 54 |  | 3 |
| `truffle_eggs` | Truffled Eggs | 3 | cat Egg / Saute / Medium<br>`truffle` / Raw | salty 3, umami 8, fat 5, aroma 7 | 60 |  | 110 |  | 3 |
| `roast_boar` | Roast Golden Boar | 3 | `boar_chop` / Roast / Done, crust 0.9<br>`apple` / Roast / Done | salty 4, sweet 2.5, umami 7, fat 5, aroma 3 | 62 | Herb | 140 |  | 3 |
| `smoked_eel` | Smoked Lake Eel | 3 | `lake_eel` / Smoke / Done | salty 4, sweet 3, umami 6, fat 5, aroma 6 | 45 |  | 130 |  | 3 |
| `grove_stew` | Old Grove Feast Stew | 3 | `boar_belly` / Simmer / Done, tender<br>cat Fungi / Simmer / Done<br>cat Root / Simmer / Done<br>`moonleaf` / Simmer<br>cat Liquid / Simmer | salty 5, sweet 2, umami 8, fat 5, aroma 5 | 72 |  | 160 | yes | 3 |
| `venison_rare_truffle` | Venison with Truffle | 3 | `venison_loin` / Sear / Rare, crust 0.9<br>`truffle` / Raw | salty 4, umami 8, fat 4, heat 1, aroma 7 | 58 |  | 150 |  | 3 |

### 3.2 Schema and all 26 dishes

`src/shared/Data/Dishes.luau` (verbatim)

```lua
--!strict
-- Hidden dish archetypes. A plate is matched against these by structure (components +
-- cooking methods), doneness and flavor. Nothing here is shown to players until discovered.
-- component.category OR component.ingredient must match; method is the dominant cooking method.
-- Pot dishes count the pot liquid as a component (category of the liquid: "Liquid" or "Dairy").

export type Req = {
	category: string?,
	ingredient: string?,
	method: string,
	doneness: string?,
	crust: number?,
	tender: boolean?,
	optional: boolean?,
}

export type Dish = {
	id: string,
	name: string,
	tier: number,
	rusticName: string,
	components: { Req },
	flavor: { [string]: number },
	serveTemp: number,
	garnish: string?,
	basePrice: number,
	hints: { string },
	restorative: boolean?, -- soups and stews: feeding one to an injured adventurer shortens recovery (grade-based)
}

local list: { Dish } = {
	-- ================= Tier 1 =================
	{
		id = "seared_rabbit", name = "Seared Rabbit Loin", tier = 1, rusticName = "Pan-Burnt Rabbit",
		components = { { ingredient = "rabbit_loin", method = "Sear", doneness = "Medium", crust = 0.8 } },
		flavor = { salty = 4, umami = 5, fat = 3, aroma = 3 }, serveTemp = 60, garnish = "Herb", basePrice = 30,
		hints = { "Rabbit loin loves a screaming hot pan.", "Pull it while the middle is still blushing pink.", "A sprig of something green on top, and butter to finish." },
	},
	{
		id = "root_stew", name = "Hearty Root Stew", tier = 1, rusticName = "Watery Root Soup",
		restorative = true,
		components = {
			{ category = "Root", method = "Simmer", doneness = "Done" },
			{ category = "Root", method = "Simmer", doneness = "Done" },
			{ category = "Allium", method = "Simmer", doneness = "Done" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 5, umami = 3, sweet = 3, aroma = 3, fat = 1.5 }, serveTemp = 70, basePrice = 26,
		hints = { "Two kinds of root and an onion, gently bubbling.", "Never a hard boil - a lazy simmer.", "Salt the water early; roots drink it in." },
	},
	{
		id = "fried_egg", name = "Sunny Fried Egg", tier = 1, rusticName = "Rubbery Egg",
		components = { { category = "Egg", method = "Saute", doneness = "Medium" } },
		flavor = { salty = 3, fat = 5, umami = 3 }, serveTemp = 60, basePrice = 14,
		hints = { "An egg in a buttered pan - not too hot.", "Take it off when the yolk still trembles.", "A pinch of salt and pepper." },
	},
	{
		id = "herb_potatoes", name = "Buttered Herb Potatoes", tier = 1, rusticName = "Plain Boiled Potatoes",
		components = {
			{ ingredient = "potato", method = "Boil", doneness = "Done" },
			{ category = "Herb", method = "Raw" },
		},
		flavor = { salty = 4, fat = 4, aroma = 4, umami = 1, sweet = 1 }, serveTemp = 65, garnish = "Herb", basePrice = 20,
		hints = { "Potatoes in a rolling, salted boil.", "Diced small they cook evenly.", "Butter and fresh herbs, added after cooking." },
	},
	{
		id = "rabbit_stew", name = "Rabbit & Root Stew", tier = 1, rusticName = "Chewy Rabbit Stew",
		restorative = true,
		components = {
			{ ingredient = "rabbit_leg", method = "Simmer", doneness = "Done", tender = true },
			{ category = "Root", method = "Simmer", doneness = "Done" },
			{ category = "Allium", method = "Simmer", doneness = "Done" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 5, umami = 6, fat = 2.5, aroma = 3, sweet = 2 }, serveTemp = 70, basePrice = 40,
		hints = { "Legs are tough - they need a long, gentle simmer.", "Chunks, not mince.", "Thyme in the pot, salt in the water." },
	},
	{
		id = "garlic_rabbit", name = "Garlic Rabbit Saute", tier = 1, rusticName = "Bitter Garlic Rabbit",
		components = {
			{ ingredient = "rabbit_loin", method = "Saute", doneness = "Done" },
			{ ingredient = "wild_garlic", method = "Saute", doneness = "Done" },
		},
		flavor = { salty = 4, umami = 5, aroma = 6, fat = 3, heat = 1.5 }, serveTemp = 60, basePrice = 34,
		hints = { "Sliced rabbit and wild garlic in one pan.", "Garlic burns in moments - add it late.", "Pepper wakes it up." },
	},
	{
		id = "bramble_compote", name = "Bramble Compote", tier = 1, rusticName = "Sour Berry Mash",
		components = {
			{ ingredient = "bramble_berry", method = "Simmer", doneness = "Done" },
			{ category = "Fruit", method = "Simmer", optional = true },
		},
		flavor = { sweet = 7, sour = 4, aroma = 3 }, serveTemp = 45, basePrice = 22,
		hints = { "Berries softened in a pot.", "It needs a good deal of sweetness.", "An apple makes it rounder." },
	},
	{
		id = "apple_crumble", name = "Apple Crumble", tier = 1, rusticName = "Stewed Apple Bake",
		components = {
			{ ingredient = "apple", method = "Bake", doneness = "Done" },
			{ category = "Grain", method = "Bake", doneness = "Done", crust = 0.6 },
		},
		flavor = { sweet = 6, sour = 2, fat = 4, aroma = 3 }, serveTemp = 55, basePrice = 30,
		hints = { "Apples and flour in the oven.", "Golden on top, soft underneath.", "Butter and sugar make the crumb." },
	},
	{
		id = "meadow_salad", name = "Meadow Salad", tier = 1, rusticName = "Bowl of Leaves",
		components = {
			{ category = "Herb", method = "Raw" },
			{ category = "Fruit", method = "Raw" },
			{ category = "Allium", method = "Raw", optional = true },
		},
		flavor = { sour = 4, salty = 2, aroma = 5, sweet = 3, fat = 2 }, serveTemp = 12, basePrice = 18,
		hints = { "Nothing here touches the heat.", "Fresh herbs and fruit, cut neatly.", "A splash of something sharp and a little oil." },
	},
	{
		id = "fried_rabbit", name = "Crisp Fried Rabbit", tier = 1, rusticName = "Greasy Fried Rabbit",
		components = {
			{ ingredient = "rabbit_leg", method = "Fry", doneness = "Done", crust = 0.9 },
			{ category = "Grain", method = "Fry" },
		},
		flavor = { salty = 4, fat = 6, umami = 4, aroma = 2 }, serveTemp = 60, basePrice = 38,
		hints = { "Floured rabbit in deep oil.", "Hot oil - don't crowd the fryer.", "Salt the moment it comes out." },
	},
	-- ================= Tier 2 =================
	{
		id = "butter_mushrooms", name = "Butter-Fried Chanterelles", tier = 2, rusticName = "Soggy Mushrooms",
		components = { { ingredient = "chanterelle", method = "Saute", doneness = "Done", crust = 0.6 } },
		flavor = { salty = 4, umami = 7, fat = 5, aroma = 4 }, serveTemp = 60, garnish = "Herb", basePrice = 34,
		hints = { "Mushrooms want room in the pan to brown.", "Butter, not oil.", "Finish with a fresh herb." },
	},
	{
		id = "mushroom_soup", name = "Creamy Mushroom Soup", tier = 2, rusticName = "Thin Mushroom Broth",
		restorative = true,
		components = {
			{ category = "Fungi", method = "Simmer", doneness = "Done" },
			{ category = "Allium", method = "Simmer", doneness = "Done" },
			{ category = "Dairy", method = "Simmer" },
		},
		flavor = { salty = 4, umami = 6, fat = 4, aroma = 3, sweet = 1.5 }, serveTemp = 70, basePrice = 42,
		hints = { "Mushrooms and onion, simmered in milk.", "Keep it below a rolling boil.", "Salt brings out the earthiness." },
	},
	{
		id = "venison_steak", name = "Venison Steak", tier = 2, rusticName = "Grey Venison",
		components = { { ingredient = "venison_loin", method = "Sear", doneness = "Rare", crust = 0.9 } },
		flavor = { salty = 4, umami = 7, fat = 3, aroma = 3, heat = 1 }, serveTemp = 58, garnish = "Herb", basePrice = 60,
		hints = { "Venison is lean - cook it rare.", "Deep crust, cool center. Rest it.", "Pepper and a little butter." },
	},
	{
		id = "venison_braise", name = "Braised Venison Shank", tier = 2, rusticName = "Tough Venison Stew",
		restorative = true,
		components = {
			{ ingredient = "venison_shank", method = "Simmer", doneness = "Done", tender = true },
			{ category = "Root", method = "Simmer", doneness = "Done" },
			{ category = "Allium", method = "Simmer", doneness = "Done" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 5, umami = 7, fat = 3, sweet = 2, aroma = 3 }, serveTemp = 70, basePrice = 64,
		hints = { "Shanks need hours of patience - or at least many minutes.", "Roots and onion keep it company.", "A splash of vinegar at the very end." },
	},
	{
		id = "honey_venison", name = "Honey-Glazed Venison", tier = 2, rusticName = "Sticky Venison",
		components = {
			{ ingredient = "venison_loin", method = "Roast", doneness = "Medium", crust = 0.7 },
			{ ingredient = "honey", method = "Roast" },
		},
		flavor = { sweet = 5, umami = 6, salty = 3, aroma = 3, fat = 2 }, serveTemp = 60, basePrice = 70,
		hints = { "Venison in the oven with something sweet from the hive.", "Medium, not well done.", "Honey burns - watch the crust." },
	},
	{
		id = "pan_trout", name = "Pan-Fried Trout", tier = 2, rusticName = "Flaky Trout Mess",
		components = { { ingredient = "trout", method = "Saute", doneness = "Done", crust = 0.6 } },
		flavor = { salty = 4, umami = 5, fat = 5, sour = 2.5, aroma = 3 }, serveTemp = 60, garnish = "Herb", basePrice = 46,
		hints = { "Gut and fillet the trout first.", "Butter in the pan; skin side gets golden.", "Something sharp at the end brightens fish." },
	},
	{
		id = "crayfish_boil", name = "Riverbend Crayfish Boil", tier = 2, rusticName = "Plain Boiled Crayfish",
		components = {
			{ ingredient = "crayfish", method = "Boil", doneness = "Done" },
			{ ingredient = "potato", method = "Boil", doneness = "Done" },
			{ category = "Allium", method = "Boil", optional = true },
			{ category = "Liquid", method = "Boil" },
		},
		flavor = { salty = 6, umami = 5, heat = 3, aroma = 3, sweet = 1 }, serveTemp = 65, basePrice = 48,
		hints = { "Everything into one big rolling pot.", "Potatoes go in long before the crayfish.", "Very salty water and plenty of pepper." },
	},
	{
		id = "smoked_trout", name = "Applewood Smoked Trout", tier = 2, rusticName = "Ashy Trout",
		components = { { ingredient = "trout", method = "Smoke", doneness = "Done" } },
		flavor = { salty = 5, umami = 5, aroma = 6, sweet = 1, fat = 3 }, serveTemp = 40, basePrice = 52,
		hints = { "Low heat and fruitwood smoke.", "Salt the fish first.", "Patience - smoke is slow." },
	},
	{
		id = "watercress_soup", name = "Watercress Soup", tier = 2, rusticName = "Grey-Green Soup",
		restorative = true,
		components = {
			{ ingredient = "watercress", method = "Simmer", doneness = "Medium" },
			{ ingredient = "potato", method = "Simmer", doneness = "Done" },
			{ category = "Dairy", method = "Simmer" },
		},
		flavor = { salty = 4, fat = 3, aroma = 4, umami = 2, bitter = 1, heat = 1 }, serveTemp = 68, basePrice = 36,
		hints = { "Potato in milk first.", "The cress goes in at the end, barely wilted.", "Salt carefully." },
	},
	{
		id = "honey_cake", name = "Honey Cake", tier = 2, rusticName = "Dense Honey Bread",
		components = {
			{ category = "Grain", method = "Bake", doneness = "Done", crust = 0.5 },
			{ category = "Egg", method = "Bake", doneness = "Done" },
			{ ingredient = "honey", method = "Bake" },
		},
		flavor = { sweet = 7, fat = 3, aroma = 3, umami = 1 }, serveTemp = 35, basePrice = 44,
		hints = { "Flour, egg and honey in the oven.", "Pale is underdone; dark is bitter.", "Butter makes it tender." },
	},
	{
		id = "crab_cakes", name = "River Crab Cakes", tier = 2, rusticName = "Crumbly Crab Fritters",
		components = {
			{ ingredient = "river_crab", method = "Fry", doneness = "Done" },
			{ category = "Grain", method = "Fry" },
			{ category = "Egg", method = "Fry" },
		},
		flavor = { salty = 4, umami = 6, fat = 5, aroma = 2, sour = 1 }, serveTemp = 60, basePrice = 54,
		hints = { "Crab, flour and egg, bound and fried.", "Minced fine holds together.", "Hot oil, small batches." },
	},
	-- ================= Tier 3 =================
	{
		id = "truffle_eggs", name = "Truffled Eggs", tier = 3, rusticName = "Muddy Truffle Eggs",
		components = {
			{ category = "Egg", method = "Saute", doneness = "Medium" },
			{ ingredient = "truffle", method = "Raw" },
		},
		flavor = { umami = 8, fat = 5, salty = 3, aroma = 7 }, serveTemp = 60, basePrice = 110,
		hints = { "Soft eggs, low heat, butter.", "Truffle is shaved raw over the top.", "Heat kills truffle's perfume." },
	},
	{
		id = "roast_boar", name = "Roast Golden Boar", tier = 3, rusticName = "Dry Roast Boar",
		components = {
			{ ingredient = "boar_chop", method = "Roast", doneness = "Done", crust = 0.9 },
			{ ingredient = "apple", method = "Roast", doneness = "Done" },
		},
		flavor = { salty = 4, umami = 7, fat = 5, sweet = 2.5, aroma = 3 }, serveTemp = 62, garnish = "Herb", basePrice = 140,
		hints = { "Boar and apples share the oven.", "Done through, but juicy - not dry.", "A green garnish to cut the richness." },
	},
	{
		id = "smoked_eel", name = "Smoked Lake Eel", tier = 3, rusticName = "Bitter Smoked Eel",
		components = {
			{ ingredient = "lake_eel", method = "Smoke", doneness = "Done" },
		},
		flavor = { salty = 4, umami = 6, fat = 5, sweet = 3, aroma = 6 }, serveTemp = 45, basePrice = 130,
		hints = { "Eel takes to smoke like nothing else.", "Gut it, salt it, smoke it low.", "A sweet glaze balances the fat." },
	},
	{
		id = "grove_stew", name = "Old Grove Feast Stew", tier = 3, rusticName = "Muddled Forest Stew",
		restorative = true,
		components = {
			{ ingredient = "boar_belly", method = "Simmer", doneness = "Done", tender = true },
			{ category = "Fungi", method = "Simmer", doneness = "Done" },
			{ category = "Root", method = "Simmer", doneness = "Done" },
			{ ingredient = "moonleaf", method = "Simmer" },
			{ category = "Liquid", method = "Simmer" },
		},
		flavor = { salty = 5, umami = 8, fat = 5, aroma = 5, sweet = 2 }, serveTemp = 72, basePrice = 160,
		hints = { "The grove's richest meat, long simmered.", "Mushrooms and roots for depth.", "Moonleaf goes in near the end." },
	},
	{
		id = "venison_rare_truffle", name = "Venison with Truffle", tier = 3, rusticName = "Overdressed Venison",
		components = {
			{ ingredient = "venison_loin", method = "Sear", doneness = "Rare", crust = 0.9 },
			{ ingredient = "truffle", method = "Raw" },
		},
		flavor = { salty = 4, umami = 8, fat = 4, aroma = 7, heat = 1 }, serveTemp = 58, basePrice = 150,
		hints = { "The best steak in the vale, crowned with truffle.", "Rare, with a dark crust.", "Shave the truffle at the end." },
	},
}

local byId: { [string]: Dish } = {}
for _, d in list do
	assert(not byId[d.id], "duplicate dish " .. d.id)
	byId[d.id] = d
end

return { list = list, byId = byId }
```

## 4. Matching

Everything is in `src/shared/Cooking/Cook.luau`, called from `KitchenService` `KitchenPlate` through `Cook.evaluate`.

**How a plate is judged:**
- **Plate flavour:** each plated component's flavour (`Cook.compFlavor`), averaged by weight (`Cook.mixFlavor`). Herb and Seasoning components weigh 0.5; everything else, including broth, weighs 1.
- **`Cook.match`, per dish:**
  - It goes through the requirements in order and greedily takes the unused component with the best `identity × methodSim`.
  - `identity` is 1 if the ingredient id (or the category, for a category requirement) matches, otherwise 0. `methodSim` uses the table `METHOD_SIM`.
  - `structure = (sum of the best scores over non-optional requirements) / (number of non-optional requirements) − 0.12 × extras`, floored at 0.
  - **Extras** are components left unassigned, except a raw garnish of the dish's garnish category.
  - `doneness` is the average `stageScore` over the assigned components:
    - 1 for an exact match, 0.55 for one stage off, 0.2 for two off, 0 beyond that, and 0.1 if Burnt
    - For `tender` requirements it's multiplied by `0.5 + 0.5 × tender`.
  - `flavorSim = 1 − RMS(plate − target)/3`, clamped to 0..1.
  - `score = 0.6·structure + 0.25·flavorSim + 0.15·doneness`.
- **`Cook.bestMatch`** takes the highest score across all 26 dishes. The player's Journal doesn't affect matching.
- **Result:**
  - **Dish** if `score ≥ 0.72` and `structure ≥ 0.85`
  - **Rustic** if `score ≥ 0.4`
  - **Experiment** otherwise

**Method partial credit** (`METHOD_SIM`):
- Sear↔Saute 0.6, Boil↔Simmer 0.7, Roast↔Bake 0.9 and Roast↔Smoke 0.3.
- Every other pair scores 0 (e.g. Fry vs Saute).

**Rustic names are not generated.** Each dish has a hand-written `rusticName` field (e.g. `seared_rabbit` → "Pan-Burnt Rabbit"), and a Rustic result uses it.
- It's worth `basePrice × grade multiplier × 0.55`.
- It gets the hint `This was almost something better... <gap>`. The gap text comes from `Cook.match`:
  - "it was missing something - <label>?"
  - "the <label> wanted a different cooking method (<method>)."
  - "the meat needed far longer to soften."
  - "it was scorched.", "it needed longer." or "it went too far."
  - Otherwise, the taste text.
- `<label>` is the ingredient id or the lowercased category.
- If the player hasn't discovered that dish, a Rustic result also unlocks the dish's next Journal hint (`RecipeService.Record`).

An **Experiment** is worth `sum of raw ingredient values × 1.2 × grade multiplier`.

### 4.1 Can a requirement accept a tag?

**Partly.** `category` works as one tag:
- `{ category = "Allium", method = ... }` already means "any allium" (onion or wild garlic).
- `root_stew` uses `category = "Root"` this way.

**What's missing:**
- An ingredient has exactly **one** category. So there's no "game meat" vs "meat" (every cut is `Meat`) and no "wild herb".
- No overlapping tags, like honey being both `Sweetener` and `Foraged`.
- No "any of these ids" lists.
- No tier constraint.

**What adding multi-tags would take:**
1. A `tags: { string }?` field on `Ingredients.Def`, filled in for each ingredient.
2. A `tag: string?` (or `anyOf: { string }?`) field on `Req`, both in `Dishes.luau` and on `Cook.Req`.
3. A `tags` field on `Cook.Plated`, filled in by `KitchenService` `toPlated`/`brothPlated` and by the test helper in `tests/cook.test.luau`.
4. One more branch in `identity()` (shown verbatim below).
5. The gap label in `Cook.match`, which today falls back to the ingredient id or category.
6. The customer request code (`Tavern.traits`/`requestMatch`), which reads `category` or `catOf(ingredient)`. Decide whether a tag-only requirement produces a request phrase.

It's a small, local change: about 20 lines plus data. Existing dishes and tests keep working, because `category`/`ingredient` stay valid.

### 4.2 Matching and grading code

`src/shared/Cooking/Cook.luau, lines 513-851` (verbatim)

```lua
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
```

The flavour helpers used above:

`src/shared/Cooking/Cook.luau, lines 410-511` (verbatim)

```lua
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
```

How the cooking method is chosen per station:

`src/shared/Cooking/Cook.luau, lines 247-267` (verbatim)

```lua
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
```

`src/shared/Cooking/Cook.luau, lines 398-406` (verbatim)

```lua
function Cook.dominantMethod(c: Comp): string
	local best, bestT = "Raw", 4 -- under 4s of real heat counts as raw
	for m, t in c.methodTime do
		if t > bestT then
			best, bestT = m, t
		end
	end
	return best
end
```

The header and grading constants:

`src/shared/Cooking/Cook.luau, lines 1-41` (verbatim)

```lua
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
```

## 5. Systems that consume dishes

**The stored dish item** (`Types.DishItem`):

`src/shared/Types.luau, lines 88-99` (verbatim)

```lua
export type DishItem = {
	uid: string,
	dish: string, -- archetype id
	rustic: boolean,
	name: string,
	grade: string, -- F..S
	score: number, -- 0..100
	value: number,
	cookedAt: number,
	platedAt: number, -- os.time() when plated
	servedTemp: number, -- plate temperature (C) at plating; it cools from here (Tavern.dishTemp)
}
```

### 5.1 Journal and mastery

The profile has two fields:
- `journal: { [dishId]: JournalEntry }`, written only when a dish is **Discovered**.
- `hints: { [dishId]: number }`, the number of hints revealed so far, in order.

**Mastery:**
- Each Discovered-grade cook adds `max(1, score/18)`, capped at 100. Rustic cooks don't add mastery.
- The unlocks at 25, 50 and 100 (batch cooking, hired cook, signature dish) are only shown in the UI. Nothing implements them.

`src/shared/Types.luau, lines 101-108` (verbatim)

```lua
export type JournalEntry = {
	discoveredAt: number,
	bestScore: number,
	bestGrade: string,
	cooks: number,
	mastery: number, -- 0..100
	notes: { string },
}
```

`src/server/Services/RecipeService.luau, lines 17-89` (verbatim)

```lua
export type Record = { discovered: boolean, personalBest: boolean, mastery: number, hintUnlocked: string? }

-- Mastery gain per cook: higher grades teach more (S ~ +5, C ~ +2.6).
local function masteryGain(score: number): number
	return math.max(1, score / 18)
end

function RecipeService.Record(player: Player, result: Cook.Result): Record
	local data = DataService.Get(player)
	local out: Record = { discovered = false, personalBest = false, mastery = 0, hintUnlocked = nil }
	if not data or not result.dishId then
		return out
	end
	local id = result.dishId :: string
	local dish = Dishes.byId[id]
	if result.kind == "Dish" then
		local e = data.journal[id]
		if not e then
			e = { discoveredAt = os.time(), bestScore = 0, bestGrade = "F", cooks = 0, mastery = 0, notes = {} }
			data.journal[id] = e
			out.discovered = true
		end
		local entry = e :: any
		entry.cooks += 1
		entry.mastery = math.min(100, entry.mastery + masteryGain(result.score))
		if result.score > entry.bestScore then
			out.personalBest = not out.discovered
			entry.bestScore = result.score
			entry.bestGrade = result.grade
			-- Note the weakest part of the best attempt so the journal says what to improve.
			local worst, worstV = "", 2
			for k, v in result.parts do
				if v < worstV then
					worst, worstV = k, v
				end
			end
			entry.notes = { `Best: {result.grade} ({result.score}). Weakest: {worst} ({math.floor(worstV * 100)}%).` }
		end
		out.mastery = entry.mastery
		DataService.Replicate(player, "journal")
	elseif result.kind == "Rustic" and dish and not data.journal[id] then
		local n = data.hints[id] or 0
		if n < #dish.hints then
			data.hints[id] = n + 1
			out.hintUnlocked = dish.hints[n + 1]
			DataService.Replicate(player, "hints")
		end
	end
	return out
end

-- Reveals the next hint of an undiscovered dish (optionally limited to a tier, or one dish id).
-- Picks the dish with the fewest hints so clues spread out. Returns the hint text or nil if
-- nothing is left.
function RecipeService.RevealHint(player: Player, tier: number?, dishId: string?): string?
	local data = DataService.Get(player)
	if not data then
		return nil
	end
	local best, bestN = nil, math.huge
	for _, d in Dishes.list do
		local n = data.hints[d.id] or 0
		if not data.journal[d.id] and (tier == nil or d.tier == tier) and (dishId == nil or d.id == dishId) and n < #d.hints and n < bestN then
			best, bestN = d, n
		end
	end
	if not best then
		return nil
	end
	data.hints[best.id] = bestN + 1
	DataService.Replicate(player, "hints")
	return best.hints[bestN + 1]
end
```

### 5.2 Old Library

**Books** cost 25 g (tier 1), 70 g (tier 2) or 200 g (tier 3):
- A book reveals the next hint of an undiscovered dish **of its tier**. It picks the dish with the fewest hints revealed so far, which spreads the clues out.
- You must be within 40 studs of the Library anchor.
- It only charges if there is something left to reveal.

**Recipe scraps** (monster drops) do the same for **any** tier, for free.

`src/shared/Data/Library.luau` (verbatim)

```lua
--!strict
-- Old Library hint books. Reading one reveals the next hint for an undiscovered dish of that tier.
export type Book = { id: string, name: string, tier: number, cost: number }

local list: { Book } = {
	{ id = "hearth_basics", name = "Hearth & Home Cookery", tier = 1, cost = 25 },
	{ id = "forest_larder", name = "The Forest Larder", tier = 2, cost = 70 },
	{ id = "grove_codex", name = "Codex of the Old Grove", tier = 3, cost = 200 },
}
local byId: { [string]: Book } = {}
for _, b in list do
	byId[b.id] = b
end
return { list = list, byId = byId }
```

`src/server/Services/RecipeService.luau, lines 99-143` (verbatim)

```lua
function RecipeService.Init()
	Net.On("LibraryRead", function(player, bookId: string)
		local book = Library.byId[bookId]
		if not book or not nearLibrary(player) then
			return
		end
		local data = DataService.Get(player)
		if not data then
			return
		end
		-- Check there is something to learn before charging.
		local any = false
		for _, d in Dishes.list do
			if d.tier == book.tier and not data.journal[d.id] and (data.hints[d.id] or 0) < #d.hints then
				any = true
				break
			end
		end
		if not any then
			Net.Fire("Notify", player, "You've learned everything this book can teach.", "info")
			return
		end
		if not DataService.AddGold(player, -book.cost) then
			Net.Fire("Notify", player, "Not enough gold.", "bad")
			return
		end
		local hint = RecipeService.RevealHint(player, book.tier)
		Net.Fire("Notify", player, `From "{book.name}": {hint}`, "good")
	end)

	Net.On("ScrapRead", function(player)
		local data = DataService.Get(player)
		if not data or (data.consumables.recipe_scrap or 0) < 1 then
			return
		end
		local hint = RecipeService.RevealHint(player, nil)
		if not hint then
			Net.Fire("Notify", player, "The scrap is too faded to read anything new.", "info")
			return
		end
		data.consumables.recipe_scrap -= 1
		DataService.Replicate(player, "consumables")
		Net.Fire("Notify", player, `Recipe scrap: {hint}`, "good")
	end)
end
```

### 5.3 Customers: taste profiles and requests

**Ordering:** a customer picks from the menu, within their budget (`Tavern.appeal`/`choose`). Each dish is weighted by:
- the cosine match between their likes and the dish's flavour
- their weight for the dish's tier
- `0.5 + score/200`
- a price factor

**Requests:**
- With chance `requestChance`, a customer instead asks for a random **undiscovered** dish whose tier weight for them is at least 0.3 (`TavernService` `order`).
- The phrase names the dish's strongest flavour word and the first component category that has a place phrase.
- Asking also reveals that dish's next hint.
- **Fulfilled by:** the exact dish, or any served dish with the same strongest flavour that contains the requested category.

`src/shared/Data/Customers.luau` (verbatim)

```lua
--!strict
-- Tavern customers (P6). Adding an archetype, a reputation tier, a reaction line or request wording
-- is a data edit only. The math that uses these lives in Tavern/Tavern.luau.
--   budget: gold range one visit is willing to spend on a dish (rolled per customer)
--   patience: seconds a seated customer waits for their food after ordering
--   likes: flavor preference weights (compared to a dish's flavor vector by cosine similarity)
--   tiers: weight per dish tier when choosing from the menu (missing tier = 0.2)
--   minReputation: tavern reputation needed before this archetype visits
--   weight: spawn weight among the archetypes your reputation allows
--   tip: share of the price tipped by a delighted customer
--   repWeight: how strongly their verdict moves reputation (critic = big swings)
--   requestChance: chance to ask for an undiscovered dish in vague words (a Journal clue)
--   color: greybox body colour (a part named "Body" in Assets.Props.Customer is tinted with it)

export type Def = {
	id: string,
	name: string,
	budget: { number }, -- { min, max }
	patience: number,
	likes: { [string]: number },
	tiers: { [number]: number },
	minReputation: number,
	weight: number,
	tip: number,
	repWeight: number,
	requestChance: number,
	critic: boolean?,
	color: { number },
}

local list: { Def } = {
	{
		id = "farmer", name = "Farmer", budget = { 12, 32 }, patience = 130,
		likes = { salty = 1, umami = 0.8, fat = 0.8, sweet = 0.4 }, tiers = { [1] = 1, [2] = 0.4, [3] = 0.1 },
		minReputation = 0, weight = 30, tip = 0.05, repWeight = 0.8, requestChance = 0.12, color = { 150, 120, 70 },
	},
	{
		id = "guard", name = "Town Guard", budget = { 18, 42 }, patience = 90,
		likes = { salty = 1, umami = 1, fat = 1, heat = 0.6 }, tiers = { [1] = 1, [2] = 0.7, [3] = 0.2 },
		minReputation = 0, weight = 25, tip = 0.08, repWeight = 1, requestChance = 0.1, color = { 90, 100, 130 },
	},
	{
		id = "adventurer", name = "Adventurer", budget = { 25, 60 }, patience = 110,
		likes = { umami = 1, salty = 0.8, aroma = 0.6, fat = 0.6 }, tiers = { [1] = 0.6, [2] = 1, [3] = 0.6 },
		minReputation = 30, weight = 20, tip = 0.15, repWeight = 1, requestChance = 0.35, color = { 70, 120, 70 },
	},
	{
		id = "merchant", name = "Merchant", budget = { 30, 75 }, patience = 100,
		likes = { sweet = 1, aroma = 0.8, sour = 0.5, fat = 0.5 }, tiers = { [1] = 0.4, [2] = 1, [3] = 0.8 },
		minReputation = 50, weight = 15, tip = 0.12, repWeight = 1.2, requestChance = 0.15, color = { 150, 80, 140 },
	},
	{
		id = "noble", name = "Noble", budget = { 60, 150 }, patience = 80,
		likes = { aroma = 1, umami = 1, sour = 0.6, sweet = 0.6 }, tiers = { [1] = 0.15, [2] = 0.7, [3] = 1 },
		minReputation = 150, weight = 8, tip = 0.2, repWeight = 2, requestChance = 0.1, color = { 200, 170, 60 },
	},
	{
		id = "critic", name = "Food Critic", budget = { 40, 140 }, patience = 150,
		likes = { aroma = 1, umami = 1, salty = 0.6, sour = 0.6, sweet = 0.6, fat = 0.4 }, tiers = { [1] = 0.3, [2] = 0.8, [3] = 1 },
		minReputation = 120, weight = 1, tip = 0, repWeight = 6, requestChance = 0, critic = true, color = { 40, 40, 45 },
	},
}

-- Reputation tiers (shown on the HUD and the Ledger). What each tier unlocks is derived from
-- the customers' minReputation above and the reputation gates in Upgrades.luau.
local tiers = {
	{ rep = 0, name = "Roadside Inn" },
	{ rep = 30, name = "Local Haunt" },
	{ rep = 80, name = "Well Regarded" },
	{ rep = 150, name = "Renowned" },
	{ rep = 300, name = "Legendary" },
}

-- Customer-request wording. A request names the hidden dish's strongest flavor and the category
-- of its first component that has a phrase here ("Something smoky from the river").
local request = {
	flavor = {
		salty = "savoury", sweet = "sweet", sour = "tangy", bitter = "bitter",
		umami = "rich", fat = "buttery", heat = "fiery", aroma = "fragrant",
	},
	place = {
		Meat = "with good meat in it", Fish = "from the river", Shellfish = "from the riverbed",
		Fungi = "from the deep woods", Root = "from the fields", Herb = "with wild herbs",
		Egg = "with eggs", Fruit = "with fruit from the hedgerows", Grain = "fresh from the oven",
		Sweetener = "with honey", Allium = "with plenty of onion",
	},
	templates = {
		"I'm craving something {flavor} {place}.",
		"Got anything {flavor} {place}? Can't remember the name...",
		"My gran used to make something {flavor} {place}. Know it?",
		"Surprise me - something {flavor} {place}.",
	},
}

-- Reaction bubbles: emote + one line, picked by Tavern.reaction(satisfaction, parts).
local lines: { [string]: { emote: string, text: { string } } } = {
	great = { emote = "😋", text = { "Best meal in Emberhollow!", "I'll tell everyone!", "Magnificent." } },
	good = { emote = "🙂", text = { "Very nice.", "Hit the spot.", "I'll be back." } },
	bad = { emote = "😖", text = { "Something's off with this...", "Is this cooked?", "Not good." } },
	meh = { emote = "😐", text = { "Not really my taste.", "Hm. Fine, I suppose." } },
	cold = { emote = "🥶", text = { "It's gone cold!", "Lukewarm at best." } },
	slow = { emote = "⌛", text = { "Took forever.", "I nearly left." } },
	pricey = { emote = "💸", text = { "That price is robbery!", "Steep for what it is." } },
	request = { emote = "🤩", text = { "That's exactly what I wanted!", "Just like gran's!" } },
	walkout = { emote = "😠", text = { "Forget it, I'm leaving!", "Too slow!" } },
	nothing = { emote = "🤷", text = { "Nothing here for me.", "Too dear for my purse." } },
	closing = { emote = "👋", text = { "Closing time already?" } },
}

local byId: { [string]: Def } = {}
for _, c in list do
	byId[c.id] = c
end

return { list = list, byId = byId, tiers = tiers, request = request, lines = lines }
```

`src/shared/Tavern/Tavern.luau, lines 167-222` (verbatim)

```lua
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
```

`src/server/Services/TavernService.luau, lines 249-267` (verbatim)

```lua
-- Seated: ask for an undiscovered dish (a clue) or choose from the menu.
local function order(t: Tav, c: Customer, data: Profile)
	local now = os.clock()
	if c.def.requestChance > 0 and rng:NextNumber() < c.def.requestChance then
		local pool = {}
		for _, d in Dishes.list do
			if not data.journal[d.id] and (c.def.tiers[d.tier] or 0) >= 0.3 then
				table.insert(pool, d)
			end
		end
		if #pool > 0 then
			local d = pool[rng:NextInteger(1, #pool)]
			c.request = d.id
			c.phrase = Tavern.requestPhrase(d, Customers.request, catOf, rng:NextInteger(1, #Customers.request.templates))
			c.state, c.orderedAt = "Wait", now
			say(c, "💬 A special request!")
			local hint = RecipeService.RevealHint(t.player, nil, d.id)
			notify(t.player, `{c.name} asks: "{c.phrase}"` .. (if hint then " (New clue in your Journal.)" else ""), "info")
			return
```

The ordering and satisfaction math:

`src/shared/Tavern/Tavern.luau, lines 1-137` (verbatim)

```lua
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

-- Plate temperature now: Newton cooling from the plating temperature toward the room.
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
```

### 5.4 Adventurers: healing and rations

- **Healing:**
  - A dish whose archetype has `restorative = true` can be fed to an injured adventurer (GuildService).
  - It removes a grade-based share of the remaining recovery time (`Combat.TREAT_CUT`).
  - Experiments and non-restorative dishes are refused.
- **Rations:**
  - Any dish can be packed as an expedition ration, up to 8.
  - When an adventurer's hunger reaches 60, they eat the best-graded ration.
  - It boosts gathering speed for 5 minutes and morale, scaled by grade (`RATION_BUFF`).

`src/shared/Expedition/Combat.luau, lines 15-16` (verbatim)

```lua
Combat.INJURY_SECONDS = 600 -- recovery time after a knockout (while in the party lineup)
Combat.BENCH_RECOVERY = 1.5 -- benched adventurers recover this much faster
```

`src/shared/Expedition/Combat.luau, lines 23-24` (verbatim)

```lua
-- Share of the remaining recovery a restorative dish removes, by grade.
Combat.TREAT_CUT = { S = 0.6, A = 0.5, B = 0.4, C = 0.3, D = 0.2, F = 0.1 }
```

`src/shared/Expedition/Combat.luau, lines 133-139` (verbatim)

```lua
function Combat.treat(untilT: number, now: number, grade: string): number
	if untilT <= now then
		return untilT
	end
	local cut = Combat.TREAT_CUT[grade] or Combat.TREAT_CUT.F
	return now + math.floor((untilT - now) * (1 - cut))
end
```

`src/server/Services/GuildService.luau, lines 341-366` (verbatim)

```lua
		end
		local _, a = GuildService.Find(data, advId)
		local now = os.time()
		if not a or a.injuredUntil <= now then
			return
		end
		local dish: Types.DishItem? = nil
		for _, d in data.dishes do
			if d.uid == dishUid then
				dish = d
			end
		end
		local def = dish and Dishes.byId[dish.dish]
		if not dish or not def or not def.restorative then
			notify(player, "Only soups and stews help an injured adventurer recover.", "bad")
			return
		end
		InventoryService.removeDish(player, dishUid)
		a.injuredUntil = Combat.treat(a.injuredUntil, now, dish.grade)
		DataService.Replicate(player, "roster")
		local left = a.injuredUntil - now
		notify(player, `{a.name} ate the {dish.name}.` .. (if left > 0 then ` Recovery: {math.ceil(left / 60)} min left.` else " Fully recovered!"), "good")
	end)

	Net.On("SpendStat", function(player, advId: string, stat: string, points: number)
		local data = DataService.Get(player)
```

`src/server/Services/ExpeditionService.luau, lines 105-112` (verbatim)

```lua
local RATION_BUFF: { [string]: { speed: number, morale: number } } = {
	S = { speed = 1.25, morale = 30 },
	A = { speed = 1.18, morale = 24 },
	B = { speed = 1.12, morale = 18 },
	C = { speed = 1.06, morale = 12 },
	D = { speed = 1.03, morale = 8 },
	F = { speed = 1.0, morale = 4 },
}
```

**Market:** `MarketSellDish` sells a dish for its `value`.

**Dishes don't spoil in storage.** Only the temperature when served matters, and it's computed from `platedAt` and `servedTemp`.

## 6. Decay and freshness: every touch point

**How it works now:**
- Freshness is **never ticked**. Each stack stores:
  - its harvest time `t` (os.time)
  - its storage `s`
  - its preservation list `p`
- Freshness is computed when read: `0.5 ^ ((now − t)/3600 × mult / halfLifeHours)`, where `mult = STORAGE_MULT[s] × Π PRESERVE_MULT[p]`.
- Changing storage or preservation **rebases** `t`, so current freshness is kept and only future decay changes.

| File | Function / place | What it does |
|---|---|---|
| `src/shared/Cooking/Cook.luau` | `Cook.STORAGE_MULT`, `Cook.PRESERVE_MULT` | Decay multipliers |
| `src/shared/Cooking/Cook.luau` | `Cook.PRESERVE_FLAVOR` | Flavour added by preservation (not decay; could be kept) |
| `src/shared/Cooking/Cook.luau` | `Cook.decayMult`, `Cook.freshness`, `Cook.rebase` | The half-life math |
| `src/shared/Cooking/Cook.luau` | `Comp.fresh`; the `fresh` argument of `Cook.newComp` | Freshness frozen onto a kitchen component when it leaves the pantry |
| `src/shared/Cooking/Cook.luau` | `Cook.compFlavor`: `local ff = 0.6 + 0.4 * c.fresh` | "Fresher tastes stronger" (flavour ×0.6..1) |
| `src/shared/Cooking/Cook.luau` | `Plated.fresh`; `Cook.evaluate`: `(p.q / 5) * (0.4 + 0.6 * p.fresh)` | The freshness part of the 20% quality grade |
| `src/shared/Data/Ingredients.luau` | `halfLifeHours` on every entry and on `Def` | Per-ingredient half-life |
| `src/shared/Types.luau` | `IngredientStack.t/.s/.p`, `Storage`, `Preservation`, `IngredientDef.halfLifeHours` | Saved data shape |
| `src/shared/Net.luau` | `PantryStore`, `PantryPreserve`, `DebugGive` (freshness argument) | Remotes |
| `src/shared/Data/Upgrades.luau` | `icebox`, `cellar`; `smoker` desc "preserve by smoking" | Upgrades whose only purpose is decay |
| `src/server/Services/InventoryService.luau` | Header comment; `mult`; `freshness`; `MERGE_WINDOW` in `addStack` (stacks merge only if harvested within 10 min); `give(…, harvestedAt)`; `takeOne` (copies t/s/p); `STORAGE_UPGRADE`; `PantryStore`; `PantryPreserve` | Storage moves, preservation (costs salt, vinegar, or wood plus the Smoker), stack merging |
| `src/server/Services/KitchenService.luau` | `KitchenTake` (`InventoryService.freshness`); `toPlated` (`fresh`); `brothPlated` (`fresh = 1`); `snapshot` (`fresh` %); `KitchenButcher` (passes `c.fresh`) | Freshness into the kitchen and its UI |
| `src/server/Services/MarketService.luau` | `MarketSellIngredient`: `def.value * (0.6 + 0.1 * s.q) * InventoryService.freshness(s) * SELLBACK` | Ingredient sell price scales with freshness |
| `src/server/Services/ExpeditionService.luau` | `addToBag` (merges by `t` within 600 s); bag snapshot (`t`); deposit (`t`); `lootPack` (`s.t`) | Harvest time carried from the field to the pantry |
| `src/server/Services/DebugService.luau` | `DebugGive`: back-dates `t` from a freshness % | Debug only |
| `src/client/Controllers/InventoryController.luau` | `InventoryController.Freshness`, `freshColor`; pantry bars; the "Pantry & Preserves" window (storage buttons, preserve buttons, help text) | UI |
| `src/client/Controllers/KitchenController.luau` | Pantry list freshness bar (`Inventory.Freshness`); component info `{c.fresh}%` | UI |
| `src/client/Controllers/MapController.luau` | Party bag freshness bar (`Cook.freshness(…, 1)`) | UI |
| `src/client/Controllers/DebugController.luau` | "Freshness %" box | Debug UI |
| `tests/cook.test.luau` | Block 4, "freshness rebase is not retroactive" (`Cook.freshness`, `Cook.rebase`) | Test |
| `COOKING.md, PROGRESS_REPORT.md, ARCHITECTURE.md` | Prose | Docs |

### What would break or become pointless if decay is removed

- **Upgrades and storage:**
  - The **Icebox** (500 g) and **Cellar** (450 g) upgrades do nothing. Remove or repurpose them in `Upgrades.luau`.
  - Storage moves (`PantryStore`) do nothing.
- **Preservation** loses its main purpose:
  - Its flavour effect could be kept as a deliberate technique. It's the only way to get dried or pickled character: Salted +salty 2, Smoked +aroma 2 +salty 1, Dried +umami 1, Pickled +sour 3.
  - It costs 3 salt or vinegar pinches per unit, or 1 wood plus the Smoker.
- **Grading:**
  - The quality part becomes `q/5` only, so its 20% weight would measure just ingredient stars and wash/gut.
  - Today, fresh quality-3 food scores 0.6 there, and day-old fish much less.
  - Rebalance it or rename it.
- **Flavour:** anything that wasn't perfectly fresh gets stronger (×0.6..1 becomes ×1). Dish targets were tuned on fresh food, so the effect is small.
- **Market:** ingredient sell-back no longer drops with age.
- **Stack merging:** merging uses the 10-minute harvest window. Without `t`, stacks would merge by id and quality only, which is simpler.
- **Gameplay pressure:** the reason to cook fish (14 h) and crustaceans (12 h) first goes away, and so does the urgency between expedition and kitchen.
- **Saved data:** existing profiles keep `t`, `s` and `p` on stacks. That's harmless if ignored, or a migration in `src/server/Data/Migrations.luau` can strip them.
- **Tests:** `tests/cook.test.luau` block 4 needs its freshness half removed.
- **Unaffected:**
  - customers
  - dish cooling on the pass (that's plate temperature, not freshness)
  - rations and healing

The core math:

`src/shared/Cooking/Cook.luau, lines 129-152` (verbatim)

```lua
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
```

`src/server/Services/InventoryService.luau, lines 147-230` (verbatim)

```lua
local STORAGE_UPGRADE: { [string]: string? } = { Pantry = nil, Icebox = "icebox", Cellar = "cellar" }

function InventoryService.Init()
	-- Move a stack between storages. Rebasing the timestamp keeps current freshness, so
	-- cold storage only slows FUTURE decay (no retroactive refreshing).
	Net.On("PantryStore", function(player, uid: string, storage: string)
		local data = DataService.Get(player)
		if not data then
			return
		end
		local _, s = InventoryService.find(data, uid)
		if not data or not s or (storage ~= "Pantry" and storage ~= "Icebox" and storage ~= "Cellar") then
			return
		end
		local need = STORAGE_UPGRADE[storage]
		if need and not data.tavern.upgrades[need] then
			Net.Fire("Notify", player, `You need a {storage} first (tavern upgrade).`, "bad")
			return
		end
		local now = os.time()
		local oldMult = InventoryService.mult(s)
		local newMult = Cook.decayMult(storage, s.p)
		s.t = Cook.rebase(s.t, now, oldMult, newMult)
		s.s = storage
		DataService.Replicate(player, "pantry")
	end)

	-- Preserve a whole stack. Cost scales with unit count; changes flavor (Cook.PRESERVE_FLAVOR)
	-- and slows decay (Cook.PRESERVE_MULT). Timestamp is rebased like a storage move.
	Net.On("PantryPreserve", function(player, uid: string, kind: string)
		local data = DataService.Get(player)
		if not data then
			return
		end
		local _, s = InventoryService.find(data, uid)
		if not data or not s or not Cook.PRESERVE_MULT[kind] then
			return
		end
		local def = Ingredients.byId[s.id]
		if not def or def.category == "Wood" or def.category == "Seasoning" then
			return
		end
		for _, p in (s.p or {}) :: { string } do
			if p == kind then
				Net.Fire("Notify", player, "Already " .. string.lower(kind) .. ".", "bad")
				return
			end
		end
		if kind == "Salted" and not InventoryService.usePinch(player, "salt", 3 * s.n) then
			Net.Fire("Notify", player, `Salting needs {3 * s.n} pinches of salt.`, "bad")
			return
		elseif kind == "Pickled" and not InventoryService.usePinch(player, "vinegar", 3 * s.n) then
			Net.Fire("Notify", player, `Pickling needs {3 * s.n} splashes of vinegar.`, "bad")
			return
		elseif kind == "Smoked" then
			if not data.tavern.upgrades.smoker then
				Net.Fire("Notify", player, "You need a Smoker (tavern upgrade).", "bad")
				return
			end
			local woodUid: string? = nil
			for _, w in data.pantry do
				local wd = Ingredients.byId[w.id]
				if wd and wd.category == "Wood" then
					woodUid = w.uid
					break
				end
			end
			if not woodUid then
				Net.Fire("Notify", player, "Smoking needs a piece of wood.", "bad")
				return
			end
			InventoryService.takeOne(data, woodUid)
		end
		local now = os.time()
		local oldMult = InventoryService.mult(s)
		local p = table.clone(s.p or {})
		table.insert(p, kind)
		table.sort(p)
		s.t = Cook.rebase(s.t, now, oldMult, Cook.decayMult(s.s, p))
		s.p = p
		DataService.Replicate(player, "pantry")
		Net.Fire("Notify", player, `{def.name} x{s.n} {string.lower(kind)}.`, "good")
	end)
end
```

## 7. Naming, layout and limits

**Naming:**
- **Ids** are `snake_case` for ingredients, dishes, loot tables, monsters, materials, consumables, books, upgrades and customer archetypes. Examples: `rabbit_loin`, `seared_rabbit`, `meadow_herbs`, `recipe_scrap`, `second_stove`.
- **Dish ids** are short snake_case descriptions, usually `<method>_<main>` or `<main>_<form>` (`pan_trout`, `venison_braise`, `crayfish_boil`, `venison_rare_truffle`).
  - No format is enforced. They only need to be unique (`Dishes.byId`).
  - Player saves key the Journal and hints by dish id, so **renaming a dish id orphans saved progress** unless a migration maps it.
- **Display names** are Title Case, and rustic names are hand-written in Title Case.
- **Categories, methods, stages, zones, storages and preservations** are PascalCase strings.
- **Stations:** the ids are `Pan1`, `Pot1`, `Pan2`, `Oven`, `Fryer` and `Smoker`; the kinds are `Pan`, `Pot`, `Oven`, `Fryer` and `Smoker`.

**Categories in use** (one per ingredient): Acid, Allium, Carcass, Dairy, Egg, Fat, Fish, Fruit, Fungi, Grain, Herb, Liquid, Meat, Root, Seasoning, Shellfish, Sweetener, Wood.

**Other fixed vocabularies:**
- **Methods** (`Types.Method`): Raw, Sear, Saute, Boil, Simmer, Fry, Roast, Bake, Smoke.
- **Stages:** Raw, Rare, Medium, Done, Overcooked, Burnt.
- **Cuts:** Whole, Chunk, Fillet, Slice, Dice, Mince.
- **Flavour axes (0..10):** salty, sweet, sour, bitter, umami, fat, heat, aroma.

**Folders:**
- `src/shared/Data/*.luau`: data
- `src/shared/Cooking/Cook.luau`: cooking math
- `src/shared/Tavern/Tavern.luau`: tavern math
- `src/shared/Expedition/*.luau`: adventurer and combat math
- `src/server/Services/*`: game logic
- `src/client/Controllers/*`: UI
- `tests/*.test.luau`: tests, run with the `luau` CLI
- Food art: `Assets.Food.<ingredient>.<Whole|Chunk|Fillet|Slice|Dice|Mince>` (all 0 for now)
- Design docs live at the repo root. `COOKING.md` is the cooking reference.

**Limits to design around:**

| Limit | Value | Where |
|---|---|---|
| Plate entries | 1 to 6 (counter items or whole vessels) | `KitchenPlate` |
| Plated parts after expanding vessels | At most 8. A pot adds every item in it, plus its broth. | `KitchenPlate` |
| Plating grid | 3×3, positions 1 to 9. Several items can share a cell, but that lowers the spread score. | `Cook.platingScore` |
| Garnish | One entry, flagged with `garnishId`. It must be the dish's `garnish` category and Raw, and it then doesn't count as an extra. | `Cook.evaluate`, `Cook.match` |
| Garnish per dish | One category; current dishes use Herb | `Dishes.luau` |
| Counter | 12 items; butchering may go up to 16 | `Config.CounterCap` |
| Station capacity | Pan 4, Pot 6, Oven 4, Fryer 3, Smoker 4 | `Stations.luau` |
| Station max temp | Pan 290, Pot 160 (water caps at 100), Oven 260, Fryer 200, Smoker 130 | `Stations.luau` |
| Stations available | Pan and Pot from the start. Oven (400 g, rep 0), Second Stove (600 g, rep 50), Fryer (700 g, rep 80) and Smoker (900 g, rep 120) are upgrades. | `Upgrades.luau` |
| Pot liquids | Water (free) or milk (a pinch) | `KitchenFill` |
| Pan fats | Oil (smokes at 205 °C) or butter (150 °C) | `KitchenFat` |
| Smoker woods | apple_wood, oak_wood, ironbark | `KitchenWood` |
| Stored dishes | 60 | `InventoryService` `MAX_DISHES` |
| Menu | Up to 6 discovered dishes, priced 1 to 4× base | `TavernService` |
| Rations per expedition | 8 | `ExpeditionService` `MAX_RATIONS` |
| Hints per dish | Any number; currently 3 each, revealed in order | `Dishes.luau` |
| Method counted | The method with the most seconds of heat (over 4 s), else Raw | `Cook.dominantMethod` |

## Gaps and open questions

1. **Ingredient count:** there are **39** ingredients, not 33, because the 6 butchered cuts are full ingredients. `COOKING.md` said 33 and that recipe scraps never drop; both have now been corrected there (doc only, no code).
2. **No source for Tier 3:**
   - Truffle, golden boar (and its chop and belly), lake eel, moonleaf and ironbark can't be obtained. Old Grove has no nodes or monsters and isn't dispatchable.
   - So the tier-3 dishes (`truffle_eggs`, `roast_boar`, `smoked_eel`, `grove_stew`, `venison_rare_truffle`) can't be cooked yet. Planned for P9.
3. **One category per ingredient:**
   - All meat cuts are `Meat`; game vs meat exists only in the doneness tables.
   - There are no multi-tags or "any of" lists (see 4.1). Decide this before writing many category-based recipes.
4. **Stale types:**
   - In `Types.luau`, `IngredientDef`, `DishArchetype` and `StationDef` don't match the real modules. They mention `tags`, category `Veg`, `cutStyle`, `idealDoneness` and a station `method`, and nothing uses them.
   - The real types are `Ingredients.Def`, `Dishes.Dish`/`Cook.DishDef` and the `Stations` entries.
   - **Cut style isn't part of matching at all.** It only affects cooking speed and texture.
5. **Rustic names** are hand-written, one per dish. A bigger book needs one written for each new dish.
6. **Matching is global:**
   - Every plate is scored against every dish, and assignment is greedy in requirement order. With many dishes, similar ones compete.
   - New dishes should differ in structure (ingredient or category plus method), not only in flavour.
   - Check near-duplicates against the 0.72 and 0.85 gates.
7. **Garnish handling:**
   - A raw Herb garnish is ignored only if the dish declares `garnish = "Herb"`; otherwise it costs 0.12 as an extra.
   - There's only one garnish category per dish.
8. **Broth:**
   - Pot dishes must list the liquid as a component (category `Liquid` or `Dairy`, method Boil/Simmer), or the broth counts as an extra.
   - There's no stock ingredient: broth is water or milk plus whatever leached into it.
9. **Request phrases** only know the categories Meat, Fish, Shellfish, Fungi, Root, Herb, Egg, Fruit, Grain, Sweetener and Allium.
   - For a component led by Dairy, Liquid, Fat, Acid, Seasoning or Wood, the phrase falls through to the next component, or to "from around here".
   - The flavour word is the strongest axis of the dish's target vector.
10. **Mastery unlocks** (25/50/100) aren't implemented, so mastery has no effect yet.
11. **Zone level ranges** are display only.
12. **Kitchen state isn't saved.** Leaving loses cooked or touched components.
13. **Tavern serving (P6)** is built but **not tested in Studio**. The request and satisfaction numbers may still change.
14. **Fryer and Smoker** need upgrades at 80 and 120 reputation. Early recipe tiers should lean on Pan, Pot and Oven (the Oven costs 400 g with no reputation gate).
    - Two tier-1 dishes already need upgrades: `apple_crumble` (Bake, Oven) and `fried_rabbit` (Fry, Fryer at 80 reputation).
    - Several tier-1 dishes need foraged goods: `herb_potatoes` and `meadow_salad` need Herb; `garlic_rabbit` needs wild garlic; `bramble_compote` needs bramble berries.
    - From the Market alone (Pan and Pot, no upgrades), only `seared_rabbit`, `root_stew`, `fried_egg` and `rabbit_stew` can be discovered.
15. **Smoke** is only possible with wood in the Smoker. Smoking a pantry stack (preservation) is a separate thing from the Smoke cooking method.
16. **If decay is removed (section 6),** decide what the 20% quality grade measures and what happens to the Icebox and Cellar.
