# Hearthbound: Alpha Release and Roadmap

Written for: the developer (you). Last updated 2026-12-07. This is the single place for "what exists" and "what's next". Update it whenever a feature ships or a test result comes in.

Status legend: ✅ verified in Studio · 🟡 built, **untested in Studio** · ⬜ not built · 🎨 greybox (asset id 0)

---

## 1. What the game is
A Roblox tavern + adventurer-expedition game. You cook physically-modelled dishes, discover recipes by experiment, run a tavern for customers, and send a hired adventurer party into Thornwood Vale to gather ingredients and fight monsters, which feeds back into the kitchen.

Stack: Rojo 7.4.4 (pinned to match the Studio plugin), Wally (ProfileStore), Luau, Blender pipeline for all art. Tests: `luau tests/<name>.test.luau` (8 files, all pass). Details: [ARCHITECTURE.md](ARCHITECTURE.md), [COOKING.md](COOKING.md), [README.md](README.md) (Studio checklists).

---

## 2. Alpha feature list

### 2.0 Alpha scope (decided 2026-12-07)
| In the alpha | Switched off (code and data kept) |
|---|---|
| Tier 1 only: Meadow Edge, 19 dishes, the first Library book | Whisperwood, Riverbend, Old Grove, tier 2 and 3 dishes and books |
| Stoves: Pan, Pot; upgrades Oven, Fryer, Smoker | Second Stove (second pan) |
| Cooking graded on doneness, texture, temperature, quality | Seasoning: Taste, salt/sugar/vinegar/pepper, preservation (post-alpha); flavour scores full marks for dishes and near-misses |

**Removed for good** (not just for alpha): the tavern day. No prep or open phases; the tavern serves whenever it is claimed and has a menu.

All of the 2026-12-07 changes pass the tests and are **untested in Studio**.

Open questions for you:
- The Smoker can still be bought (900g) but nothing in the alpha needs it. Switch it off?
- Goblin Slinger, Sneak, Bomber and Shaman (level 10–14) spawn in Meadow Edge (level 1–8). Keep them?
- Mother Briar (Meadow world boss) drops a tier 3 syrup no alpha dish uses. Change the drop?

### 2.1 Core and saving
| Feature | Status |
|---|---|
| Emberhollow hub (square, Waygate, Guild Hall, Library, market stalls, Blacksmith building, 6 tavern plots) | ✅ (greybox and art redesign steps 1–6, checked by you 2026-12-06); step 7 townsfolk and night lights ⬜ |
| Plot claiming, one tavern per player, released on leave | ✅ |
| ProfileStore saving, session lock, migrations (schema v4), kick on lost session | ✅ |
| Net layer: rate limits, arity and type checks, each handler isolated | ✅ |
| Studio-only debug tools (gold, items, spawn monster/customer, reset) | ✅ gated by `RunService:IsStudio()` |

### 2.2 Cooking (66 ingredients, 66 dishes, 6 stations)
Design: [docs/HEARTHBOUND_13](docs/HEARTHBOUND_13_Butchering_and_Easier_Cooking.md) (easier cooking; its hand butchering is post-alpha). Kitchen front end: [docs/COOKING_IMMERSIVE_PLAN.md](docs/COOKING_IMMERSIVE_PLAN.md) (phases 0 and 1 built; you played it 2026-12-07 and liked the simpler version). Earlier plan and progress: [docs/COOKING_IMPLEMENTATION_PLAN.md](docs/COOKING_IMPLEMENTATION_PLAN.md).

The Kitchen window is gone. At a station you press E, your avatar hides and the camera goes first-person over it; a one-line instruction, a right panel and a bottom bar are the only UI (details in [COOKING.md](COOKING.md) section 3).

| Feature | Status |
|---|---|
| Pantry, market (staples and cart), sell-back | ✅; 🟡 seasonings and preserve buttons removed since |
| Immersive kitchen: station focus, bottom bar (click an ingredient and it goes into the pot or pan), Off/Low/Medium/High heat buttons and 3D dial, doneness bars, Serve | ✅ played by you 2026-12-07, including the first-person camera and avatar hiding (Taste removed since) |
| No chores: pan counts as oiled, pot fills with water and fryer with oil on the first item, pantry items arrive washed and gutted | ✅ tested by you |
| Prep at the Cutting Board / Pantry: butcher (one click), grind, cut (rhythm minigame, now slower and forgiving: 3 to 8 taps, 0.8 to 1.2 s beat, 120 ms slack) | ✅ tested by you; still a button panel, not the immersive boards (plan phase 2 and 4) |
| Heat physics: pan/pot temperature lag, boil plateau, browning, burning, smoke point, carryover, infusion | ✅ |
| Cook speed x3 (`Config.CookSpeed`), so a pot dish takes minutes, not many | ✅ tested by you |
| Tender folded into doneness (tough cuts stall at Medium until long moist heat; stays Done in a pot) | ✅ tested by you; Crisp Fried Rabbit now uses loin |
| Doneness bar (six segments, no raw numbers) | ✅ seen in the panel |
| Stations: Pan, Pot (starter); Oven, Fryer, Smoker (upgrades; Second Stove off for alpha) | ✅ Pot tested; 🟡 Pan, upgrade stations (not confirmed) |
| Preservation (salted, pickled, dried, smoked), flavour only | ✅ built, off for alpha |
| Serve at a stove (everything in it as one dish) or plate counter dishes at the Pass; grading F–S | ✅ graded dish reveal seen; 🟡 scoring forgiveness (plan step 3) |
| Hidden recipe discovery, rustic variants, hints, Journal with clues | ✅; near-miss now needs the dish's main ingredient (no more "Plain Boiled Crayfish" without crayfish) ✅ |
| Easier seasoning: Balanced threshold 1.0, two-gap taste text, free spoon (plan step 4) | ⬜ post-alpha |
| Journal remembers best seasoning (plan step 5) | ⬜ post-alpha |
| Library hint books (tier 1 only for alpha) | ✅; 🟡 single book since |
| Thornwood Vale ingredient set and 40 generated dishes (only the tier 1 ones are on) | 🟡 |

### 2.3 Tavern (P6)
| Feature | Status |
|---|---|
| Always open (no day cycle), HUD line, 12-minute payday | 🟡 |
| 6 customer archetypes (farmer, guard, adventurer, merchant, noble, critic) | 🟡 |
| Menu panel (up to 6 dishes, price 1×–4× base, overprice warnings) | 🟡 |
| Pass panel: orders, patience, live dish cooling | 🟡 |
| Ledger: reputation tiers, running books, 6 upgrade purchases | 🟡 |
| Customer routing, speech bubbles, request clues | 🟡 |

### 2.4 Guild and adventurers (P4)
| Feature | Status |
|---|---|
| Recruit board (4 candidates, 20 min refresh), roster 8, party 4 | ✅ |
| 4 classes (Hunter, Forager, Angler, Warden), 12 traits, 19 perks, stats and levels | ✅ |
| Gear (16 items, 9 slots), rations, consumables, injuries and treatment | ✅ |
| Gathering skills and gathering AI with pathfinding | ✅ |

### 2.5 Expeditions and combat (P5, Doc 15)
| Feature | Status |
|---|---|
| Waygate dispatch, Overview Map (M), fog of war, commands, recall, Return Scroll | ✅ |
| Server-resolved stat combat, downed/knocked out, Lost Pack on wipe | ✅ |
| Thornwood Vale: 4 zones (Meadow Edge, Whisperwood, Riverbend, Old Grove), nodes, lairs, per-zone lighting | 🟡 |
| 67 monsters (incl. 16 of my own design), traits, loot tables, gold and trophy drops | 🟡 |
| Mini bosses (30 s respawn) and world bosses (global MemoryStore pool, 60 s respawn) | 🟡 |
| Goblin skill system (cone, dash, shot lane, blast circle) with telegraphs and bone animation, 6 goblins and 2 bosses | 🟡 |
| Trophy Hall in the Journal | 🟡 |
| Slime appearance and animation | 🟡 |

### 2.6 Art
| Feature | Status |
|---|---|
| Blender pipeline, mobkit, asset registry (`Assets.luau`) with greybox fallback | ✅ |
| FBX exported: hub, Vale, tavern kit, interior, stations | 🟡 not uploaded or imported |
| Mobs, bosses, lairs, trophies, food, wildlife | 🎨 asset id 0 |
| Audio and icons | ⬜ all ids `0` |

---

## 3. Known issues and risks
1. Preservation and seasoning code is still on the server, only the buttons are gone.
2. Kitchen state isn't persisted (untouched raw items return to pantry on leave, the rest is lost).
3. Prep (butcher, grind, cut styles) is still a button panel at the Cutting Board; wash and gut no longer exist (auto), so the quality penalties for unwashed or ungutted food are unused code.
4. Customers have no sitting pose; Shaman's heal and the bomber's bomb release have no animation.
5. Hand butchering (the 4-stage board), Butchering skill, byproducts and chefs are not built (HEARTHBOUND_13 §1, 2, 6). You wanted a real chopping board eventually; butchering is one click for now.
6. Cooking tuning (checked by you, fine for now): `Config.CookSpeed` 3, `Cook.TENDER_AT` 0.5, heat button values 0 / 0.3 / 0.6 / 0.9. Crisp Fried Rabbit now uses rabbit loin (a fried leg can't tenderise).
7. Kitchen UI leftovers: the "Medium" heat button label wraps onto two lines; Serve at a stove plates everything in that stove as one dish (to combine pan and pot, lift food out and plate at the Pass); the dial prop orientation is unverified; the camera offsets (3.4 up, 5 back) may need tuning for the other stations.
8. Mastery unlocks (batch cooking at 25, hired cook at 50, Signature Dish at 100) are tracked but do nothing.
9. 16 Doc 14 monsters and trait numbers are placeholders from my own design (Doc 14 never supplied).
10. 12 new Vale ingredients have no dishes yet.
11. `PROGRESS_REPORT.md` is retired; this file is the only status.
12. Monsters tick at 4 Hz and clients glide, so damage lands about 0.25 s after the windup.

---

## 4. Roadmap

### Phase A: Alpha gate (do first, in order)
Goal: a build strangers can play for 30 minutes without hitting a wall.
- [x] **A1. Studio verification pass.** Confirmed good by you.
- [ ] **A2. Import art.** Upload hub, tavern, interior and stations to `ServerStorage/Art/*`, fill ids in `Assets.luau`, tick `BLENDER_PRESET_LIST.md`. Mobs may stay greybox for alpha.
- [ ] **A2b. Finish the cooking pass.** Step 3 (scoring forgiveness) is built: one doneness stage off now scores 0.65, two off 0.25; its flavour half waits for seasoning. Left: play README steps 6 to 12 and the remaining 2.2 🟡 rows (Pan and upgrade stations, tier 1 Vale dishes). Exit: one full loop buy → prep → cook → serve → Journal entry, every 2.2 row ✅.
- [ ] **A3. First-10-minutes guide.** 🟡 Built (`GuideController`): claim → cook → serve → hire → dispatch, with a Skip button. Check it in Studio.
- [ ] **A4. Minimum audio.** Sizzle, Boil, Chop, GradeStamp, Discovery, Coins (ids must be owned or free).
- [x] **A5. Stack ids on pantry remotes.** The remotes already take a stack uid.
- [ ] **A6. Balance sanity pass.** Gold sources vs sinks, XP curve, gather rates, customer prices; one 30-minute playthrough with notes.
- [x] **A7. Exploit pass.** Non-debug remotes reviewed; fixed one hole (`Dispatch` could pack more rations than the limit). Debug handlers only register in Studio. Not load- or exploit-tested live.
- [ ] **A8. Feedback channel.** 🟡 Join message points testers to the game page; remote handler errors now reach the Creator Dashboard error report. **You:** add the report link on the game page.
- [x] **A9. Refresh docs.** PROGRESS_REPORT retired; this file is the status.

### Phase B: Alpha polish (after first tester feedback)
- [ ] Mobile and gamepad UX pass (UI scale, tap targets, kitchen layout).
- [ ] Persist kitchen state; customer sitting pose; customer reaction polish.
- [ ] Remaining animation gaps (Shaman heal, bomber bomb, weapon tilt at hit frames, Snaggletooth cleaver).
- [ ] Upload mobs, bosses, lairs, trophies, food and wildlife; replace greybox.
- [ ] Dishes for the 12 new Vale ingredients; replace Doc 14 placeholders if the doc arrives.
- [ ] Icons for HUD and Journal; townsfolk and night lights (hub step 7).

### Phase C: Beta features (original spec)
- [ ] **Turn tier 2 and 3 back on** (zones, dishes, Library books, Second Stove).
- [ ] **Seasoning:** Taste, condiments, preservation, flavour grading, plan steps 4 and 5, and the seasoning hints removed from tier 1 dishes.
- [ ] **P9a Blacksmith crafting** (gear from materials).
- [ ] **Immersive kitchen phases 2 to 5** ([plan](docs/COOKING_IMMERSIVE_PLAN.md)): cutting board and plating at the Pass as 3D interactions, the other stations, remove the leftover button panels, mobile/gamepad pass, props in `BLENDER_PRESET_LIST.md` (`Stations.StoveDial` listed so far).
- [ ] **Hand butchering and Butchering skill, byproducts, chefs** (HEARTHBOUND_13 §1, 2, 6; the 4-stage board needs a save migration to v5).
- [ ] **P9b Mastery unlocks:** batch cooking, hired cook, Signature Dish on the menu board.
- [ ] **P8 Offline expeditions:** abstract simulation on leave, capped at 2 h at 60% efficiency, "Welcome Back" report, offline parties can't be attacked.
- [ ] **P7 PvP** in Whisperwood, Riverbend, Old Grove: stances, winner takes 50% of the bag; protections: safe Meadow, 2 h new-player shield, level-gap loot reduction, bounty flag for repeat gankers (`gankCount` already in the template).
- [ ] Soft enrage and war-camp waves for bosses (skipped in Doc 15).

### Phase D: Release hardening (P10)
- [ ] Full balance tables (XP, gear, gather, prices).
- [ ] Anti-exploit audit and load test with 6 players.
- [ ] Monetization: game passes for convenience and cosmetics only.
- [ ] Analytics and crash reporting.

### Phase E: Content expansion (only when asked)
Marsh, Shore, Frostpeak, Emberdune biomes and fusion dishes (Recipe Book Parts 4–8). Do not build until requested.

---

## 5. Working rules (from CLAUDE.md)
- Each phase needs your Studio confirmation before the next starts.
- Every new feature adds its Blender presets to `BLENDER_PRESET_LIST.md` and an id-`0` entry in `Assets.luau`.
- Read and update `COOKING.md` with any cooking change.
- Never bump Rojo without reinstalling the Studio plugin.
- Claude never pushes to GitHub; you do.
