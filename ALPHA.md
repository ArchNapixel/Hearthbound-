# Hearthbound: Alpha Release and Roadmap

Written for: the developer (you). Last updated 2026-12-06. This is the single place for "what exists" and "what's next". Update it whenever a feature ships or a test result comes in.

Status legend: ✅ verified in Studio · 🟡 built, **untested in Studio** · ⬜ not built · 🎨 greybox (asset id 0)

---

## 1. What the game is
A Roblox tavern + adventurer-expedition game. You cook physically-modelled dishes, discover recipes by experiment, run a tavern for customers, and send a hired adventurer party into Thornwood Vale to gather ingredients and fight monsters, which feeds back into the kitchen.

Stack: Rojo 7.4.4 (pinned to match the Studio plugin), Wally (ProfileStore), Luau, Blender pipeline for all art. Tests: `luau tests/<name>.test.luau` (8 files, all pass). Details: [ARCHITECTURE.md](ARCHITECTURE.md), [COOKING.md](COOKING.md), [README.md](README.md) (Studio checklists).

---

## 2. Alpha feature list

### 2.1 Core and saving
| Feature | Status |
|---|---|
| Emberhollow hub (square, Waygate, Guild Hall, Library, market stalls, Blacksmith building, 6 tavern plots) | ✅ (greybox and art redesign steps 1–6, checked by you 2026-12-06); step 7 townsfolk and night lights ⬜ |
| Plot claiming, one tavern per player, released on leave | ✅ |
| ProfileStore saving, session lock, migrations (schema v4), kick on lost session | ✅ |
| Net layer: rate limits, arity and type checks, handlers in pcall | ✅ |
| Studio-only debug tools (gold, items, day skip, spawn monster/customer, reset) | ✅ gated by `RunService:IsStudio()` |

### 2.2 Cooking (66 ingredients, 66 dishes, 6 stations)
Design changes: [docs/HEARTHBOUND_13](docs/HEARTHBOUND_13_Butchering_and_Easier_Cooking.md). Plan and progress: [docs/COOKING_IMPLEMENTATION_PLAN.md](docs/COOKING_IMPLEMENTATION_PLAN.md). Alpha keeps one-click butchering.

| Feature | Status |
|---|---|
| Pantry, market (staples and cart), sell-back | ✅ |
| Prep: wash, gut, butcher, grind, cut (rhythm minigame) | ✅ |
| Heat physics: pan/pot temperature lag, boil plateau, browning, burning, smoke point, carryover, infusion | ✅ |
| Tender folded into doneness (tough cuts stall at Medium until long moist heat; tests pass) | 🟡 built 2026-12-06 |
| Doneness bar (six segments, no raw numbers; vessel heat as Cold/Warm/Hot/Very hot) | 🟡 built, UI not seen in Studio |
| Stations: Pan, Pot (starter); Pan 2, Oven, Fryer, Smoker (upgrades) | ✅ Pan/Pot; 🟡 upgrade stations |
| Preservation (salted, pickled, dried, smoked), flavour only | ✅ |
| Serve tray and grading F–S (quality, doneness, flavour, texture, temperature) | 🟡 (reworked after last verified test; forgiveness tuning, step 3, ⬜) |
| Easier seasoning: Balanced threshold, 2-gap taste text, free spoon (plan step 4) | ⬜ |
| Journal remembers best seasoning (plan step 5) | ⬜ |
| Hidden recipe discovery, rustic variants, hints, Journal with clues | ✅ |
| Library hint books (3 tiers) | ✅ |
| Thornwood Vale ingredient set and 40 generated dishes | 🟡 |

### 2.3 Tavern day (P6)
| Feature | Status |
|---|---|
| 12-minute day (8 open, 4 prep), HUD day line | 🟡 |
| 6 customer archetypes (farmer, guard, adventurer, merchant, noble, critic) | 🟡 |
| Menu panel (up to 6 dishes, price 1×–4× base, overprice warnings) | 🟡 |
| Pass panel: orders, patience, live dish cooling | 🟡 |
| Ledger: reputation tiers, daily books, 6 upgrade purchases | 🟡 |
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
1. Pantry remotes take an **index**, not a stack id; a stale client click can hit the wrong stack.
2. Kitchen state isn't persisted (untouched raw items return to pantry on leave, the rest is lost).
3. Wash, gut and grind are instant buttons (no mortar minigame).
4. Customers have no sitting pose; Shaman's heal and the bomber's bomb release have no animation.
5. Hand butchering, Butchering skill, byproducts and chefs are post-alpha (HEARTHBOUND_13 §1, 2, 6); butchering stays one click.
6. Crisp Fried Rabbit now uses rabbit loin (a fried leg can't tenderise); rabbit leg takes about 7.5 min to reach Done in a pot, tune `Cook.TENDER_AT` if too slow.
7. Mastery unlocks (batch cooking at 25, hired cook at 50, Signature Dish at 100) are tracked but do nothing.
8. 16 Doc 14 monsters and trait numbers are placeholders from my own design (Doc 14 never supplied).
9. 12 new Vale ingredients have no dishes yet.
10. `PROGRESS_REPORT.md` is stale (ends 2026-12-05); this file supersedes its status tables.
11. Monsters tick at 4 Hz and clients glide, so damage lands about 0.25 s after the windup.

---

## 4. Roadmap

### Phase A: Alpha gate (do first, in order)
Goal: a build strangers can play for 30 minutes without hitting a wall.
- [ ] **A1. Studio verification pass.** Run the README checklists for P6, Doc 15 monsters and goblins, and the hub/tavern redesigns. Fix every Output error. Tick the 🟡 rows above as they pass.
- [ ] **A2. Import art.** Upload hub, tavern, interior and stations to `ServerStorage/Art/*`, fill ids in `Assets.luau`, tick `BLENDER_PRESET_LIST.md`. Mobs may stay greybox for alpha.
- [ ] **A2b. Cooking changes.** Finish plan steps 3 to 6 (scoring forgiveness, seasoning and taste, Journal best seasoning, docs), then run the 14-row Studio pass in the plan so every 2.2 🟡 becomes ✅. Exit: one full loop buy → prep → cook → season → plate → serve → Journal.
- [ ] **A3. First-10-minutes guide.** Short scripted hints: claim plot → cook first dish → serve → hire → dispatch. Skippable.
- [ ] **A4. Minimum audio.** Sizzle, Boil, Chop, GradeStamp, Discovery, Coins (ids must be owned or free).
- [ ] **A5. Fix risk #1** (stack ids on pantry remotes).
- [ ] **A6. Balance sanity pass.** Gold sources vs sinks, XP curve, gather rates, customer prices; one 30-minute playthrough with notes.
- [ ] **A7. Exploit pass.** Re-check every non-debug remote for server-side range, ownership and cost validation; verify debug remotes never register outside Studio.
- [ ] **A8. Feedback channel.** A link or in-game note on where to report bugs; basic server-side error logging.
- [ ] **A9. Refresh docs.** Fold this file's status into PROGRESS_REPORT or retire the latter.

### Phase B: Alpha polish (after first tester feedback)
- [ ] Mobile and gamepad UX pass (UI scale, tap targets, kitchen layout).
- [ ] Persist kitchen state; customer sitting pose; customer reaction polish.
- [ ] Remaining animation gaps (Shaman heal, bomber bomb, weapon tilt at hit frames, Snaggletooth cleaver).
- [ ] Upload mobs, bosses, lairs, trophies, food and wildlife; replace greybox.
- [ ] Dishes for the 12 new Vale ingredients; replace Doc 14 placeholders if the doc arrives.
- [ ] Icons for HUD and Journal; townsfolk and night lights (hub step 7).

### Phase C: Beta features (original spec)
- [ ] **P9a Blacksmith crafting** (gear from materials).
- [ ] **Hand butchering and Butchering skill, byproducts, chefs** (HEARTHBOUND_13 §1, 2, 6).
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
