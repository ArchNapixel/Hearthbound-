# Cooking implementation plan: Hearthbound 13 changes + full check of ALPHA 2.2

Written for: you (the developer). 2026-12-06. Source of truth for the design is [HEARTHBOUND_13](HEARTHBOUND_13_Butchering_and_Easier_Cooking.md); for the code, [COOKING.md](../COOKING.md). Butchering stays one-click for alpha.

**Goal:** after this, you can open your kitchen in Studio and cook, plate and serve a dish start to finish, and every 🟡 in ALPHA 2.2 is ticked ✅ or has a written bug.

Rules: update `COOKING.md` in the same change as each code step; run `luau tests/<name>.test.luau` after every step; I never push.

---

## Phase 1: Code changes (all pure, testable with the Luau CLI)

### Step 1. Fold "tender" into the doneness stage
Files: [Cook.luau](../src/shared/Cooking/Cook.luau), [KitchenService.luau](../src/server/Services/KitchenService.luau), [KitchenController.luau](../src/client/Controllers/KitchenController.luau), [Dishes.luau](../src/shared/Data/Dishes.luau), [Types.luau](../src/shared/Types.luau).

- Keep the existing `c.tender` accumulation (Cook.luau ~326) as the internal tenderness value. It is no longer shown or scored on its own.
- `Cook.stage` (line 340): for `def.toughness > 0.4` and a non-Raw method, cap the stage at the tenderness stage: `tender < 0.35` → at most Medium, otherwise unchanged. Result: dry heat stalls the leg at Medium; long moist heat reaches Done. Burnt still wins.
- Remove the matcher `tender` factor (Cook.luau 599 to 604) and the texture tender penalty (line 711). Drop `tender` from `Req` and `Plated` types (Cook.luau 511, 527; Types.luau 44) and from every dish `tender = true` requirement in `Dishes.luau` (they become plain `doneness = "Done"` on a moist method; check each one still means the same).
- `KitchenService`: remove the `tender` field from the replicated comp (line 227) and the "Still tough and chewy" taste remark (852), replace with "Needs longer in moist heat." when the stage is capped.
- `KitchenController`: delete the `tender {n}%` warning (340 to 342).
- Tests: update `tests/cook.test.luau` (line 13, 84) and `tests/dishes.test.luau` (59, 71): the tender rule check becomes "tough cut in dry heat never reaches Done; in a pot it does".
- Done when: all tests pass, and a rabbit leg sautéed for any time never grades Done, but simmered long enough it does.

### Step 2. Doneness bar and no raw numbers
Files: `KitchenController.luau`.
- Replace `Core {Tc}°C · Surface {Ts}°C` (line ~344) with one bar per ingredient: six segments (Raw, Rare, Medium, Done, Overcooked, Burnt) coloured, marker at the current stage and progress within it. Browning keeps its existing bar.
- Server: send the progress value (0..1 inside the stage) next to `stage`; do not send `Tc`, `Ts`, dose or `idx` to the client any more. Vessel temperature shown on the knob stays as a vague label (Cold / Warm / Hot / Very hot).
- Cues: sizzle, steam and bubbling are the existing Smoke/Steam emitters; add sounds later (not alpha-blocking; list in `BLENDER_PRESET_LIST`-style TODO only if you want them).
- Done when: no number in degrees or dose appears anywhere in the kitchen UI.

### Step 3. Scoring forgiveness
- `stageScore` (Cook.luau 548): `{ 1, 0.65, 0.25 }`.
- Flavour penalty about 15% softer: in the flavour similarity function (near `SENSITIVITY`, line 457 and `flavorSim`), scale the distance by 0.85 before the similarity curve. Tune against tests so a dish at its target stays 1.0.
- Discovery thresholds (0.72 score, 0.85 structure) stay for now; check in Studio that the 66 dishes are still discoverable and F/S are still reachable (tests/dishes.test.luau already checks every dish can score; extend it to assert a deliberately bad plate still grades C or below).

### Step 4. Seasoning and taste
Files: Cook.luau, KitchenService, KitchenController, Net.luau.
- "Balanced" threshold 0.8 → 1.0 (Cook.luau 469).
- Second gap: show it when its weight is at least 0.8 (was 1.2). Cap at two gaps.
- Strength words in `PHRASES`: make sure each flavour has a mild ("needs a touch more salt") and a strong ("far too salty") variant; the 2.2 split stays.
- Taste is free: confirm `KitchenTaste` consumes nothing (it appears not to; the handler only reads) and raise its rate limit from 2 so tapping the spoon repeatedly is not rejected (Net.luau line 50, try 6).
- Seasoning: confirm one `KitchenSeason` call is one pinch and the button can be tapped repeatedly; show the pinch count on the vessel.
- Update the assert in `tests/cook.test.luau` 104 to 105 if wording changes.

### Step 5. Journal remembers the best seasoning
Files: [RecipeService.luau](../src/server/Services/RecipeService.luau) (journal entry written ~33 to 56), Journal UI controller, `KitchenService` (the plate flow).
- On a Discovered result with a better score than the stored one, store `entry.seasoning = { salt = 4, pepper = 1, ... }` (the pinches that went into the plated vessel/components). Record pinches per comp/vessel in `KitchenService` (they are already counted in `season`; keep a `pinchLog` by ingredient id).
- Journal UI: show "Last good batch: 4 salt, 1 pepper" on the dish page.
- No schema bump needed if journal entries tolerate extra fields (`data.journal[id]` is a free table). Verify in `tests/migration.test.luau`; only bump to v5 if a migration check complains.

### Step 6. Docs
- `COOKING.md`: update sections 3 (Taste row), 5 (faults: toughness line), 6 (texture row, no tender), 7 (remove tender from matching).
- `ALPHA.md` 2.2: link HEARTHBOUND_13 and mark the changed rows 🟡 until Phase 2 passes.
- This plan's checklist gets ticked as steps land.

---

## Phase 2: Studio test pass (this is "fully check out 2.2")

Prereq: Rojo 7.4.4 serving, Studio plugin connected, play solo. Greybox stand-ins are used for stations (asset id 0); art import (ALPHA A2) is not required to cook.

Use the Studio-only debug tools for gold and items.

| # | 2.2 row | Test | Pass condition |
|---|---|---|---|
| 1 | Pantry, market, sell-back | Buy staples and a cart item; sell one back | Gold and pantry counts correct |
| 2 | Prep | Wash a carrot, gut a fish, butcher a rabbit carcass (one click), grind a herb, cut with each style | Cuts appear, rhythm minigame scores sensibly, quality multipliers apply |
| 3 | Heat physics | Pan on high, steak sear; pot boil; leave until burnt; smoke a fat past its smoke point | Browning, boil plateau, burnt stage, smoke all happen; bar matches |
| 4 | Tender fold (new) | Rabbit leg in a hot dry pan, then in a simmering pot | Pan: stalls at Medium. Pot: reaches Done after long simmer. No tender text anywhere |
| 5 | Stations: Pan2, Oven, Fryer, Smoker | Buy each at the Ledger; cook one item in each | Station appears, heats, method label correct (Roast/Bake/Fry/Smoke), capacity limits respected |
| 6 | Preservation | Salt, pickle, dry, smoke an item | Flavour changes only, cost deducted |
| 7 | Serve tray and grading | Plate 1 item, then 6; serve a good and a ruined dish | Grade F to S sensible, forgiveness change feels right (one stage off still decent), temperature score changes as the plate cools |
| 8 | Discovery | Cook Garlic Rabbit, Herb Potatoes, Hearty Root Stew; also a deliberate near-miss | Discovered banner + Journal entry; near-miss gives Rustic + hint |
| 9 | Seasoning (new) | Season a stew by taps, use taste repeatedly | Taste is free and unlimited, names the two worst gaps, "Balanced" appears near target |
| 10 | Journal seasoning (new) | Re-cook a discovered dish | "Last good batch" shown and updates on a better score |
| 11 | Library hint books | Buy each of 3 tiers | Hints unlock the matching dishes |
| 12 | Vale set + 40 generated dishes | Run `tests/dishes.test.luau`, then cook 5 Vale dishes in Studio (one per tier) | Tests pass; each dish is discoverable with its hints |
| 13 | Leave and rejoin | Leave mid-cook, rejoin | Raw counter items back in pantry; no errors |
| 14 | Output console | Watch for the whole pass | No red errors from KitchenService, KitchenController, RecipeService |

Any failure becomes a line in a "Bugs found" list at the bottom of this file; fix, retest only that row.

## Phase 3: Exit criteria ("we can cook")
- [ ] Steps 1 to 6 done, all 8 Luau test files pass.
- [ ] Rows 1 to 14 pass in Studio.
- [ ] ALPHA 2.2: every row ✅ (or a bug logged with a decision).
- [ ] One full loop works: buy → prep → cook → season → plate → serve → Journal entry → set on the menu.

## Order and size
Steps 1 and 2 first (they are the big ones and touch the same code), then 3 and 4 (small), 5 (small, UI), 6 (docs). Then Phase 2 together in one Studio session. Risks: removing `tender` from dish requirements (Step 1) can change which dishes are discoverable, so run `tests/dishes.test.luau` after every dish edit; the 0.85 flavour scaling (Step 3) needs a tuning pass after the first Studio session.

## Progress
- Step 1 done 2026-12-06 (tests pass). Notes: `TENDER_AT` 0.5, collagen rate x2.3, tough cuts cooked in liquid stay at Done; Crisp Fried Rabbit now uses rabbit_loin (a fried leg can't tenderise).
- Step 2 done 2026-12-06 (code only, untested in Studio).

- Also done: cook speed x3, slower cutting minigame, rustic naming needs the main ingredient (2026-12-07). Steps 3 to 5 still open; the stove UI they target is now in `KitchenController` (see COOKING_IMMERSIVE_PLAN).

## Bugs found
(none yet)
