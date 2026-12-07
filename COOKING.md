# Cooking: the reference guide

This is the single reference for everything about cooking in Hearthbound. **Read it before changing any cooking, ingredient, dish, station, pantry or tavern-serving code, and update it in the same change.** The code is the source of truth: if this file and the code disagree, trust the code and fix this file.

Numbers below are as of 2026-12-05. A full dump of ingredients, dishes, spawning and matching code is in `docs/STATE_FOR_RECIPE_DESIGN.md`.

> **Alpha, no seasoning:** the Taste button, the salt/sugar/vinegar/pepper cards, their market stock and Pantry preservation are off, and the flavour grade part is always full for dishes and near-misses (`Cook.evaluate`). Flavour still helps pick which dish was made. Seasoning notes below are post-alpha.
>
> **Alpha:** tier 1 only. `Dishes.list` holds tier 1 dishes (`Dishes.all` / `byId` keep the rest), Whisperwood, Riverbend and Old Grove are not dispatchable, only the tier 1 Library book is sold, and the Second Stove (Pan2) is commented out. Tier 2 and 3 notes below describe the full game.

## 1. Where things live

| File | What it holds |
| --- | --- |
| `src/shared/Cooking/Cook.luau` | **Pure cooking math** (no Roblox APIs): heat, doneness, browning, flavour, taste text, matching, grading. Tested by `tests/cook.test.luau` under the plain `luau` CLI. |
| `src/shared/Data/Ingredients.luau` | Every ingredient (data only; adding one needs no code) |
| `src/shared/Data/Dishes.luau` | The 26 hidden dish archetypes (components, flavour target, serve temp, price, hints) |
| `src/shared/Data/Stations.luau` | Cooking stations: physics constants, capacity, unlocking upgrade, slot in the tavern |
| `src/shared/Data/Upgrades.luau` | Tavern upgrades (oven, second stove, fryer, smoker, seats) |
| `src/shared/Data/Library.luau` | Old Library hint books |
| `src/shared/Tavern/Tavern.luau` | Pure tavern-day math: day clock, dish cooling, ordering, satisfaction, pay, reputation (tested by `tests/tavern.test.luau`) |
| `src/server/Services/KitchenService.luau` | **Server-authoritative kitchen**: remotes, the heat simulation tick, cut sessions, serving, station visuals |
| `src/server/Services/InventoryService.luau` | Pantry stacks, pinches, dishes, preservation |
| `src/server/Services/RecipeService.luau` | Discovery, Journal, mastery, hint reveals, Library reading |
| `src/server/Services/MarketService.luau` | Buying ingredients, selling dishes and ingredients |
| `src/server/Services/TavernService.luau` | Menu, prices, customers, serving dishes (P6) |
| `src/server/World/TavernBuilder.luau` | Builds the station parts (named by station id, attribute `Station`, a `Glow` heat plate) |
| `src/client/Controllers/KitchenController.luau` | Kitchen UI, cutting minigame, serving tray |
| `src/client/Controllers/JournalController.luau`, `GradeController.luau`, `InventoryController.luau`, `TavernController.luau` | Journal, grade reveal, pantry/market, menu/pass/ledger panels |

**Rules:**
- Clients only send intents (knob values, taps, moves); the server simulates and validates everything. Never trust a client value without clamping it.
- Keep `Cook.luau` and `Tavern.luau` pure (no `game`, no requires), so the tests run.
- Ingredients, dishes, stations and upgrades are data-driven. Prefer adding data to adding code.
- Pantry remotes target stacks by `uid`, never by index.

## 2. Ingredients

**Item shapes** (`src/shared/Types.luau`):
- `IngredientStack`: `uid`, `id`, `q` (quality 1..5), `n` (count), `p` (preservation list, sorted). Stacks merge when id, quality and preservation match.
- `DishItem`: `uid`, `dish` (archetype id or `"experiment"`), `rustic`, `name`, `grade`, `score` (0..100), `value`, `cookedAt`, `platedAt`, `servedTemp`

**Ingredient fields** (`Ingredients.luau`):
- `category`: Seasoning, Sweetener, Acid, Fat, Dairy, Liquid, Grain, Egg, Allium, Root, Fruit, Herb, Carcass, Meat, Wood, Fungi, Fish, Shellfish, Nut
- `tier`: 0..3
- `flavor`: 0..10 per flavour
- `moisture`, `toughness` (> 0.4 needs long moist heat), `thickness` (whole-piece size)
- `needsWash`, `needsGut`, `protein`
- `cookModel`: `Temp` for proteins, `Dose` for plants
- `doneness` thresholds, `burnRate`, `volatile` (aroma fades with heat)
- Pinch items: `pinchesPerUnit`, `pinchFlavor`
- `fat` + `smokePoint`, `liquid`, `smokeFlavor` (wood)
- `butcherInto` (carcass → cuts)
- `marketPrice` (sold at the Market), `cart` (sold from the farmer's cart)

**List by tier:**
There are **66** ingredients in all, counting the 8 butchered cuts and the 12 boss/monster ingredients of Doc 15 (`thornback_haunch`, `terrapin_egg`, `royal_jelly`, `king_crab_claw`, `pike_roe`, `troll_haunch`, `briar_syrup`, `hollowhorn_loin`, `snapjaw_meat`, `titan_egg`, `elder_sap`, and the pot liquid `orc_grog`). They have no dishes yet. The smoker and pot buttons in `KitchenController` are built from `Ingredients.list` (`smokeFlavor`, `liquid`), so new woods and liquids need no UI change. Planned ingredients for the other biomes are in `docs/recipe_book/01_Biomes_and_Ingredients.md`.

- **Tier 0 staples:** salt, sugar, vinegar, pepper, oil (smokes at 205 °C), butter (150 °C), milk, water, flour, egg
- **Tier 1:**
  - Cart: onion, carrot, potato, apple, rabbit (→ 2 loin + 2 leg)
  - Other: thyme, wild garlic (burnRate 3.5), bramble berry, apple wood, slime gel, sorrel, elderflower, wild parsnip, hazelnut (Nut), wood pigeon
- **Tier 2:** chanterelle, honey, oak wood, deer (→ 2 venison loin + 2 shank), trout (gut), crayfish, watercress, river crab, pheasant (→ 2 breast + 2 leg), pheasant egg, cep, sloe, river perch (gut), water mint
- **Tier 3:** truffle, golden boar (→ 2 chop + 2 belly), lake eel (gut), moonleaf, ironbark wood, wisp nectar (Grove Wisp drop), mossback haunch (Mossback Bear drop, tough 0.7)

**Sources:**
- **Market staples:** quality 3
- **Farmer's cart:** quality 2
- **Expeditions:** adventurers gather from Vale nodes (`Data/LootTables.luau`: meadow_herbs, meadow_warren, mushrooms, beehive, deer_trail…) and monster drops. Foraged goods are meant to beat market quality.

Pinch items (seasonings, fats, milk) don't sit in the pantry. They're counted as pinches (`InventoryService.usePinch`).

**Ingredients don't decay.** There is no freshness, harvest time or storage type.

**Preservation** (`PantryPreserve`, `Cook.PRESERVE_FLAVOR`) is a flavour technique applied to a whole stack:
  - **Salted:** +salty 2, costs 3 salt pinches per unit
  - **Smoked:** +aroma 2, +salty 1, needs the Smoker upgrade and uses one piece of wood
  - **Dried:** +umami 1
  - **Pickled:** +sour 3, costs 3 vinegar per unit
  - Wood and seasonings can't be preserved.

## 3. Kitchen flow (`KitchenService`)

Cooking only works inside your own plot (`PlotService.InOwnPlot`). There's one kitchen per player per session.

**Interaction (simple immersive view, `docs/COOKING_IMMERSIVE_PLAN.md` phases 0 and 1):** there is no Kitchen window. Every kitchen prompt (stoves, Pantry, Cutting Board, Pass) fires `KitchenOpen(true, stationPart)`; `KitchenController` hides your avatar, disables walking and tweens the camera over that station. A one-line instruction, a side panel and a bottom bar are the only UI. At a **stove**, clicking an ingredient in the bottom bar takes it from the pantry (`KitchenTake`) and moves it straight into that pot or pan (`KitchenMove`); counter items (prepared or lifted-out food) work the same. Extras in the bar are optional flavour (salt, pepper, butter, oil, milk, grog, wood for the smoker). Heat is **Off / Low / Medium / High** buttons (0, 0.3, 0.6, 0.9 knob) or dragging the 3D `Dial` prop (built by `TavernBuilder`, `Dial` attribute). Clicking food in the pan (or its row in the panel) lifts it back to the counter; the panel rows show each item's doneness bar; **Taste** and **Serve** (`KitchenPlate({stove})`, everything in the stove) sit at the bottom. At the **Cutting Board / Pantry**, pick an ingredient and choose Butcher, Slice, Dice, Mince, Chunk, Fillet or Grind. At the **Pass**, click counter dishes to plate them, then Serve. X leaves.
**No chores:** items taken from the pantry arrive washed and gutted. The pan starts greased (`fat = oil`, smoke point 205, no sticking) with no oiling step; the first item added to a pot fills it with water, and to a fryer with oil, free of charge. Oil, butter and milk are still available as flavour extras.

| Step | Remote | Notes |
| --- | --- | --- |
| Take from the pantry | `KitchenTake(uid)` | One unit goes to the counter as a component. |
| Wash | `KitchenWash` | Instant. Unwashed `needsWash` items: quality ×0.75. |
| Gut | `KitchenGut` | Instant. Ungutted `needsGut` fish: quality ×0.5. |
| Butcher | `KitchenButcher` | A carcass becomes its `butcherInto` cuts. |
| Grind | `KitchenGrind` | Herbs and alliums: aroma ×1.4, heat up |
| Cut | `KitchenCutStart(id, style)` → `CutBeat` → `KitchenCutTap` | Rhythm minigame, see below |
| Move | `KitchenMove(id, target)` | Counter ↔ station |
| Heat | `KitchenKnob(station, 0..1)` | |
| Fat / liquid / wood | `KitchenFat`, `KitchenFill`, `KitchenWood` | Fat for the pan, water or milk for the pot, wood for the smoker |
| Season | `KitchenSeason(target, id)` | One pinch. Seasoning an empty vessel goes to the next item added. |
| Taste | `KitchenTaste` (Handle) | Returns vague text (`Cook.tasteText`) plus doneness remarks (including "needs longer in moist heat" for an untenderised tough cut) |
| Discard | `KitchenDiscard` | |
| Serve | `KitchenPlate(entries)` | 1..6 entries (counter items or whole vessels), at most 8 parts in all. Graded as one dish. There's no arrangement or garnish step. |

**Cutting:**
- `Cook.CUT_RHYTHM` (taps / beat seconds): Chunk 3/1.1, Fillet 4/1.2, Slice 4/1.0, Dice 6/0.9, Mince 8/0.8 (slow and forgiving on purpose).
- Scored from the intervals between taps as the server received them. 120 ms of jitter is forgiven and the penalty beyond it is gentle (`1 − 1.5 × error / beat`); taps under 80 ms apart are ignored. The session times out after taps × beat + 8 s.
- The result is the cut's `consistency` (0..1).
- `Cook.CUT` thickness factors: Whole 1, Chunk 0.6, Fillet 0.5, Slice 0.35, Dice 0.25, Mince 0.12.

**Leaving the game:** untouched raw counter items go back to the pantry (`origin`); everything else is lost. Kitchen state isn't persisted.

## 4. Stations (`Stations.luau`)

| id | kind | maxTemp °C | tau s | contactK | foodDrop | capacity | Unlocked by | Slot (x, z) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Pan1 | Pan | 290 | 28 | 0.09 | 18 | 4 | starter | −14, 31 |
| Pot1 | Pot | 160 (water capped at 100) | 45 | 0.06 | 6 | 6 | starter | −6, 31 |
| Oven | Oven | 260 | 70 | 0.025 | 4 | 4 | `oven` 400 g, rep 0 | 10, 31 |
| Fryer | Fryer | 200 | 50 | 0.12 | 22 | 3 | `fryer` 700 g, rep 80 | 18, 31 |
| Smoker | Smoker | 130 | 80 | 0.02 | 3 | 4 | `smoker` 900 g, rep 120 | 26, 31 |

The column meanings:
- **tau:** how slowly the vessel reaches its target temperature
- **contactK:** how hard it drives heat into food
- **foodDrop:** °C lost when cold food goes in
- **Pantry, CuttingBoard, Pass, ScryingTable, Ledger and MenuBoard** are non-cooking station parts.

Other upgrades: `seats_1` (+2 tables, 300 g, rep 30) and `seats_2` (+4 tables, 900 g, rep 150). They're bought at the Ledger (`TavernService` `BuyUpgrade`), which rebuilds the tavern. The old Icebox and Cellar upgrades are gone; migration v4 refunds their gold once to saves that had them.

**Methods** (from `Cook.luau`, in the vessel's method function):
- **Pan:** Sear at 180 °C or above, else Sauté
- **Pot:** Boil while boiling, else Simmer
- **Oven:** Roast for Meat/Fish/Shellfish/Carcass, else Bake
- **Fryer:** Fry
- **Smoker:** Smoke with wood, else Roast

An item's method is whichever it spent the most time in (`Cook.dominantMethod`). Under 4 s of real heat counts as `Raw`.

**Station visuals (KitchenService.updateVisuals):**
- The part named `Glow` under the station is recoloured by temperature, and food models sit on it at `glow.CFrame * (x offset −1.5/0/1.5, +0.45 up)`.
- Each station's Glow has `Smoke` and `Steam` particle emitters.
- The Blender pipeline exports the plate as `<Name>_Heat`, and `TavernBuilder` renames it to `Glow` (see `INTERIOR_DESIGN.md`).

## 5. The physics (`Cook.luau`)

- **Ambient:** 22 °C.
- **Cook speed:** the server runs `Config.CookSpeed` (3) simulation steps per tick, so everything above (heat-up, doneness, tenderising) takes a third of the real time. The numbers in this doc are simulation seconds.
- **Vessel temperature:** an exact first-order lag toward `ambient + knob × (maxTemp − ambient)` with time constant `tau`. Adding food drops it by `foodDrop`. Pot water caps at 100 °C; boiling evaporates volume and concentrates the broth.
- **Component surface `Ts`:** moves toward the medium temperature at `contactK`. A pan without fat is ×0.75. A wet surface is pinned at 100 °C until its water evaporates.
- **Core `Tc`:** moves toward `Ts` at `KCORE / thickness²` (`KCORE = 0.0012`), where thickness = ingredient thickness × the cut factor.
- **UI (no raw numbers):** the client gets `stage`, `pos` (`Cook.donenessPos`, 0..1 along six equal stage segments) and `tough`, never core/surface temperatures. Counter cards show a six-colour doneness bar with a marker; vessel heat shows as Cold / Warm / Hot / Very hot.
- **Doneness:**
  - `Temp` model (proteins): from the **maximum** core temperature reached, so it's irreversible.

    | Type | Rare | Medium | Done | Overcooked |
    | --- | --- | --- | --- | --- |
    | Meat | 52 | 60 | 70 | 80 |
    | Game | 55 | 63 | 72 | 82 |
    | Fish | 45 | 52 | 60 | 70 |
    | Egg | 60 | 65 | 72 | 85 |

  - `Dose` model (plants): ∫max(0, Tc − 70)dt / 10.
  - Stages: `Raw, Rare, Medium, Done, Overcooked, Burnt`. Burnt when browning ≥ 1.35.
- **Browning:** `(Ts − 140)/60 × 0.02 × burnRate` per second above 140 °C, ×0.7 for non-protein.
- **Faults:**
  - Sticking: a cold or dry pan with protein, texture ×0.7
  - Fat smoking above its smoke point
  - Dryness from overcooking meat
  - Toughness: a tough cut (toughness > 0.4) can't pass **Medium** until its internal `tender` reaches `Cook.TENDER_AT` (0.5), which takes long moist heat (dry heat is 0.35× as fast). `Cook.stage` applies this, so there's no separate tender score. Once tender, a cut that cooked in a Pot stays at Done instead of overcooking. Rabbit leg: about 7.5 simulated minutes in a pot at knob 0.6 (about 2.5 real minutes at `CookSpeed` 3).
  - Volatile aroma fading with heat (`keep`)
  - Fryer overcrowding causing oil absorption (`oilAbs`)
  - Carryover cooking while resting
- **Flavour:**
  - 8 axes: `salty, sweet, sour, bitter, umami, fat, heat, aroma`.
  - A component tastes of its flavour × `(0.7 + 0.075 × q)`.
  - In liquid, flavour flows both ways between food and broth, and the broth is served as a component of its own.
  - The smoker adds the wood's `smokeFlavor`.

## 6. Grading (`Cook.evaluate`)

| Part | Weight | Measures |
| --- | --- | --- |
| quality | 0.20 | Ingredient quality: `q/5`, ×0.75 if unwashed, ×0.5 if ungutted |
| doneness | 0.30 | Match to the required stage (one stage off 0.65, two off 0.25, further 0, burnt 0.1) and crust, × `(0.7 + 0.3 × average consistency)` |
| flavor | 0.30 | RMS similarity to the dish's flavour target |
| texture | 0.10 | Cut consistency; ×0.7 stuck; minus oil soak (≤ 0.6) and dryness (≤ 0.5) |
| temp | 0.10 | `Cook.tempScore`: 1 at the target, 0 at 25 °C too cold or 60 °C too hot (linear) |

- **Grades:** S ≥ 92, A ≥ 82, B ≥ 68, C ≥ 52, D ≥ 36, F otherwise.
- **Value:** basePrice × the grade multiplier (S 1.6, A 1.3, B 1.0, C 0.8, D 0.6, F 0.35).
- **Plate temperature** is the weight-averaged component temperature when served, stored as `servedTemp`.

## 7. Discovery and the Journal

There is no recipe list. Each served dish is matched against all 66 archetypes in `Dishes.luau`:

- **Matching:**
  - Each component is greedily assigned to a dish requirement (matched by `ingredient` or `category`), weighted by method similarity: Sear≈Sauté 0.6, Boil≈Simmer 0.7, Roast≈Bake 0.9.
  - Each unwanted extra component costs 0.12 of structure. Every unassigned component counts, including a raw herb on the side.
- **Score:** 0.6 structure + 0.25 flavour + 0.15 doneness.
- **Results:**
  - **Discovered (`Dish`):** score ≥ 0.72 and structure ≥ 0.85. You get a banner and a Journal entry.
  - **Rustic:** score ≥ 0.4, and the dish's first (main) component must be on the plate, otherwise the best dish that does have its main component is used, else it stays an Experiment (so rabbit and potato never come back named after a crayfish dish). The dish is renamed to its `rusticName` and is worth 0.55×. You get a hint about the biggest gap, and the dish's next clue unlocks in the Journal.
  - **Experiment:** "Kitchen Experiment", valued from its raw ingredients.
- **Mastery:** 0..100 per dish, about +score/18 per cook (S ≈ +5, C ≈ +2.6). Unlocks at 25 (batch cooking), 50 (hired cook) and 100 (signature dish) are tracked but **not implemented**.
- **Clue sources:**
  - Old Library books: 25 g / 70 g / 200 g by tier, each revealing the next hint of an undiscovered dish of that tier (`RecipeService.RevealHint`).
  - Customer requests in the tavern.
  - Recipe scraps: dropped by monsters (8-12%), each reveals a hint for any tier (`ScrapRead`).

**The 26 hand-tuned dishes** (ids are save keys: never rename them):
- **Tier 1:** seared_rabbit, root_stew, fried_egg, herb_potatoes, rabbit_stew, garlic_rabbit, bramble_compote, apple_crumble, meadow_salad, fried_rabbit
- **Tier 2:** butter_mushrooms, mushroom_soup, venison_steak, venison_braise, honey_venison, pan_trout, crayfish_boil, smoked_trout, watercress_soup, honey_cake, crab_cakes
- **Tier 3:** truffle_eggs, roast_boar, smoked_eel, grove_stew, venison_rare_truffle

**The 40 generated Vale dishes** (Recipe Book Part 3) sit between the `GENERATED` markers in `Dishes.luau`. Don't edit them by hand: change the table in `docs/recipe_book/03_Thornwood_Vale.md`, then run `python tools/gen_dishes.py docs/recipe_book/03_Thornwood_Vale.md` (pass every part you want built). It computes flavour, base price, `restorative` and hints 1–2 with the rules in Part 2 §2.

Soups and stews flagged `restorative` shorten an injured adventurer's recovery when fed to them, by a grade-based share (`GuildService`).

## 8. After serving

- **Storage:** dishes go to the player's dish list (`InventoryService.addDish`). If it's full, the player is told to sell some.
- **Selling:** `MarketSellDish` at the Market, for the dish's `value`.
- **Serving in the tavern (P6, `TavernService` + `Tavern.luau`):**
  - **Day:** 4 min Prep, then 8 min Open. The clock runs only while the player is online. Wages are paid at day end.
  - **Menu:** set during Prep only; up to 6 discovered dishes, priced 1..4× base.
  - **Customers:** spawn while open, if the menu isn't empty and there's a free seat. Archetypes are gated by reputation (`Data/Customers.luau`). They pick dishes by cosine flavour match × tier weight × grade × price, within their budget.
  - **Serving:** at the Pass. The dish's current temperature is `Tavern.dishTemp` (Newton cooling toward 22 °C, `COOL_TAU` 480 s), computed from `platedAt`/`servedTemp`.
  - **Satisfaction weights:** quality 0.40, pref 0.20, temp 0.15, wait 0.10, price 0.15. A fulfilled request adds +0.25.
  - **Price:** costs nothing up to 1× fair and reaches 0 at 1.6×. Above 1.3× fair, every sale also costs reputation.
  - **Reputation** gates customers and upgrades.

## 9. Known gaps

- **P6 (customers, serving) is built but not yet tested in Studio.**
- **Simplified for now:**
  - Wash, gut and grind are instant buttons (no mortar minigame).
  - Uneven cuts scale scores instead of simulating each piece.
- Kitchen state isn't persisted between sessions.
- Mastery unlocks don't exist yet.
- `Config.Sounds` ids are empty, so there's no cooking audio.

## 10. Changing cooking: checklist

1. Change the data or `Cook.luau`/`Tavern.luau`, keeping them pure.
2. Run the tests: `luau tests/cook.test.luau`, `luau tests/dishes.test.luau` (every dish reachable, methods possible, near-collisions listed) and `luau tests/tavern.test.luau`.
3. If it changes what a station looks like or needs a new model, follow `CLAUDE.md` (Blender preset list + `Assets.luau` entry).
4. **Update this file** in the same change, and keep the numbers in sync.
