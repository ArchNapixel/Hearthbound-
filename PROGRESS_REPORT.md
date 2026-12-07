# Hearthbound: Progress Report (handoff)

> **Retired.** Out of date; [ALPHA.md](ALPHA.md) is the current status and roadmap.

**Date:** 2026-12-04
**Covers:** the original 10-phase spec prompt (P1–P10)
**Companion docs in the repo:** `ARCHITECTURE.md` (design and contracts) and `README.md` (setup and the Studio test checklist)

## 1. Summary

| | |
|---|---|
| Spec step 1 (architecture, folder tree, schemas, remote contract) | **Done**: `ARCHITECTURE.md` and `src/shared/Types.luau` |
| P1 Hub greybox, plot claiming, ProfileStore saving | **Code complete, NOT tested in Studio** |
| P2 Ingredients, cutting board, stove, pot, grading, dishes | **Code complete, NOT tested in Studio** |
| P3 Recipe discovery, Journal UI, taste feedback | **Code complete, NOT tested in Studio** |
| P4–P10 | **Not started** |

The phases were gated on the user confirming each one in Studio, as the original prompt requires. So far it has only been checked by:
- static type-checking (luau-lsp, Roblox definitions, all of `src` reports 0 errors);
- a successful `rojo build`;
- a runnable test of the pure cooking math (`luau tests/cook.test.luau`, passing).

**Next step:** the user runs the 16-step checklist in `README.md` and reports any Output errors. Fix those, then start P4.

## 2. Environment and toolchain

- Windows. The repo is at `c:\Users\Arch Coles\Desktop\github\Hearthbound-`, on branch `main`.
- **Git:** there are **no commits yet**, and every file is untracked. The user pushes to GitHub themselves; never push.
- **Rokit** (`rokit.toml`) pins these tools:
  - `rojo-rbx/rojo@7.4.4`. It was deliberately pinned down from 7.7.1, because the user's Studio Rojo plugin is 7.4.4 (installed for their other game, `Fantasy-Tavern-Roblox`). With 7.7.1 the plugin failed with "Can't parse JSON". Don't bump Rojo without reinstalling the plugin.
  - `UpliftGames/wally@0.3.2`
  - `JohnnyMorganz/luau-lsp@1.70.1`
  - `luau-lang/luau` (the CLI used for the tests)
- **Wally** (`wally.toml`): server dependency `ProfileStore = "lm-loleris/profilestore@1.0.3"`. It installs into `ServerPackages/`, which is gitignored, so run `wally install` after cloning.
- **Rojo tree** (`default.project.json`):

  | Source folder | Lands in |
  |---|---|
  | `src/shared` | `ReplicatedStorage.Shared` |
  | `src/server` | `ServerScriptService.Server` |
  | `ServerPackages` | `ServerScriptService.ServerPackages` |
  | `src/client` | `StarterPlayer.StarterPlayerScripts.Client` |

  `Workspace.StreamingEnabled = true` and `Lighting.Technology = Future`. The default Baseplate was removed from the project, and the server also destroys it at runtime.
- **Manual Studio settings:**
  - Max Players = 6 (Rojo can't set it).
  - Enable "Studio Access to API Services" for real saves. Without it, ProfileStore automatically uses a mock store.
- **Type-check command:**
  1. `rojo sourcemap default.project.json -o sourcemap.json`
  2. `luau-lsp analyze --defs=<globalTypes.None.d.luau> --sourcemap=sourcemap.json --ignore="ServerPackages/**" --flag:LuauSolverV2=false src`

  Get the defs file from the luau-lsp repo under `scripts/`. The old type solver is used.

## 3. File inventory (about 5,800 lines of Luau)

### Shared (`src/shared`)

| File | What it is |
|---|---|
| `Types.luau` | Typed schemas: `IngredientDef`, `DishArchetype`/`DishComponentReq`, `StationDef`, `IngredientStack`, `DishItem`, `JournalEntry`, `Adventurer`, `Gear`, `SkillProgress`, `PartyExpedition`, `CustomerDef`, `PlayerProfile` (v1). The adventurer, gear, party and customer types exist, but nothing uses them yet. |
| `Net.luau` | Remote contract table and guarded wrappers. The server creates `ReplicatedStorage.Remotes`. Client-to-server calls go through a per-player, per-remote token bucket and typeof arity checks; NaN, infinity, strings over 64 characters and nested or oversized tables are rejected; handlers run inside `pcall`. API: `Net.On/Handle/Fire/FireAll` (server) and `Net.Listen/Send/Invoke` (client). |
| `Config.luau` | Kitchen tick 0.25 s, 4 Hz snapshots, counter cap 12, UI reference 1920×1080 with minimum scale 0.42. Sound ids are **empty**: the user must supply owned audio, and the code skips empty ids. |
| `Cooking/Cook.luau` | The core. Pure functions with no Roblox APIs (details in section 5). |
| `Data/Ingredients.luau` | 39 ingredients:<br>• pinch staples: salt, sugar, vinegar, pepper, oil, butter, milk<br>• free water<br>• pantry staples: flour, egg<br>• farmer's cart: onion, carrot, potato, apple, whole rabbit<br>• Meadow (T1): thyme, wild garlic, bramble berry, rabbit loin/leg, apple wood, slime gel<br>• Whisperwood (T2): chanterelle, honey, oak wood, deer, venison loin/shank<br>• Riverbend (T2): trout, crayfish, watercress, river crab<br>• Old Grove (T3): truffle, golden boar, boar chop/belly, lake eel, moonleaf, ironbark wood<br>Fields include flavor vector, moisture, toughness, protein, wash/gut needs, thickness, cook model (Temp or Dose), doneness thresholds, burn rate, smoke point, butchering yields and market price. |
| `Data/Dishes.luau` | **26** hidden archetypes: T1 ×10, T2 ×11, T3 ×5. Each has components (category or ingredient, method, doneness, crust, tender), a flavor target, serving temperature, base price, a rustic name and 3 hints each. |
| `Data/Stations.luau` | Pan1 and Pot1 (starter), plus Pan2, Oven, Fryer and Smoker (unlocked by upgrades), with heat constants and tavern slot positions. |
| `Data/Upgrades.luau` | 6 upgrades: oven, second stove, fryer, smoker, and two seating upgrades (Icebox and Cellar were removed with ingredient decay, see section 12). They have costs and reputation gates, but there is **no way to buy them yet**. |
| `Data/Library.luau` | 3 hint books, one per tier. |
| `Data/WorldLayout.luau` | Hub layout (used). The Thornwood Vale layout is **defined but not built**: zones, roads, river, 4 fishing spots, bridge, lake and boss arena, at X = 4000. |

### Server (`src/server`)

| File | What it is |
|---|---|
| `init.server.luau` | Bootstrap: requires `Services/*`, runs `Init()` in order (DataService, WorldService, then alphabetical), then `Start()` on each. |
| `World/Greybox.luau` | Part factory: part, wedge, road strip, signpost with SurfaceGui, building with doorway and roof, tree, and facing-direction helper. |
| `World/HubBuilder.luau` | Builds Emberhollow (see P1 below). Interaction points are invisible parts in `workspace.Hub.Anchors`: Waygate, GuildHall, Library, Blacksmith, MarketStall1–4, SellStall and MenuBoard. |
| `World/TavernBuilder.luau` | Tavern on a claimed plot: shell with see-through roof, sign, warm lights, and kitchen parts tagged with a `Station` attribute. The kitchen parts are Pantry, CuttingBoard, each unlocked station (with a Glow plate and Smoke/Steam emitters), Pass, ScryingTable and Ledger. Tables and disabled seats scale with the seating upgrades. |
| `Services/DataService.luau` | ProfileStore with session locking: store `Hearthbound_v1`, key `Player_<UserId>`. Template, `Reconcile`, a versioned migrations table (v1), and kick on lost session. Replicates whitelisted slices to the client with the `State` remote: gold, reputation, pantry, pinches, dishes, journal, hints, tavern, consumables, materials. Other services hook in with `OnLoaded`, `OnReleasing` (runs before save) and `AddGold` (never goes negative). |
| `Services/WorldService.luau` | Builds the hub and sets warm daylight lighting and atmosphere. |
| `Services/PlotService.luau` | 6 plots with a "Claim Tavern" ProximityPrompt and one plot per player. Released (tavern destroyed) on leave. API: `Get`, `InOwnPlot` (server-side position check), `Rebuild`, `OnClaimed`, `OnReleased`. |
| `Services/InventoryService.luau` | Pantry stacks (merged by id, quality and preservation; cap 120), pinches and dishes (cap 60). Handles `PantryPreserve` (Salted/Pickled/Dried/Smoked, with costs), which only changes flavour. |
| `Services/MarketService.luau` | Prompts on the 4 stalls and the sell stall. Buys staples at ★★★ and cart items at ★★, sells dishes at their value, and sells raw ingredients back at 40% × quality. Checks the player is within 90 studs. |
| `Services/KitchenService.luau` | The authoritative kitchen (section 5). Also drives station visuals at 2 Hz: glow colour by temperature, food parts that darken as they brown, smoke and steam emitters, and a sizzle loop pitched by temperature when an id is configured. |
| `Services/RecipeService.luau` | `Record()` (discovery, mastery, personal best, journal notes, near-miss hint unlocks), `RevealHint()`, the Library prompt plus `LibraryRead`, and `ScrapRead`. |

### Client (`src/client`)

| File | What it is |
|---|---|
| `init.client.luau` | Same Init/Start bootstrap for `Controllers/*`. |
| `UI/Make.luau` | Theme and helpers: frame, text, button (Selectable, so gamepads can use it), list, grid, bar, stars, clear. |
| `Controllers/StateController.luau` | Mirror of the replicated slices, with `On(key, fn)`. |
| `Controllers/UIController.luau` | ScreenGui with UIScale (1920×1080 reference, minimum 0.42 for phones); HUD with gold, reputation and menu buttons; toasts; a one-panel-at-a-time manager; Escape or gamepad B closes. `Window()` is the standard window helper. |
| `Controllers/InventoryController.luau` | Market panel (Buy/Sell tabs) and Pantry panel (preservation, described by its flavour change). |
| `Controllers/KitchenController.luau` | Kitchen UI with three columns:<br>• Pantry: tap to take an item.<br>• Counter: cards updated in place, plus an action panel.<br>• Stations: temperature, a heat slider with drag and −/+ buttons, fat/fill/wood buttons, and content chips.<br>Also the serving tray with a **Serve!** button, and a cutting rhythm overlay (a shrinking ring; CHOP button, Space, gamepad A or R2). |
| `Controllers/GradeController.luau` | Grade reveal: animated stamp, discovery or personal-best banner, 6-part score bars, value, hint or new clue, mastery line. |
| `Controllers/JournalController.luau` | Journal (J key or HUD button): discovered dishes with best grade, mastery and notes; undiscovered dishes show as `???` with collected clues. Also the Old Library panel. |

### Other files

| File | What it is |
|---|---|
| `tests/cook.test.luau` | Cooking math checks:<br>• Seared rabbit is discovered after about 62 s, grade B (~80).<br>• Root stew at a simmer is discovered after about 186 s, grade B.<br>• A cold pan makes meat stick; garlic burns in about 40 s.<br>• Taste text is correct.<br>• Cut consistency is unaffected by latency.<br>• A raw herb on the plate counts as an extra (−0.12 structure).<br>• Grading weights sum to 1; quality is q/5 with the wash/gut penalties. |
| `ARCHITECTURE.md`, `README.md` | Design docs and the test checklist. |

## 4. What each completed phase does

### P1: hub, plots, saving

**Emberhollow layout** (about 640×820 ground; north is −Z):
- **Centre:** town square with a fountain and the town menu board.
- **North:** cobbled road to the Waygate (stone arch, glowing portal, spectator platform).
- **East:** Guild Hall and Old Library.
- **West:** 4 market stalls, a sell stall and the Blacksmith.
- **South:** 6 plots of 120×120 in a 3×2 grid on a tavern street.
- Spawn is in the square, and the edges are decorated with trees.

**Claiming** a plot builds a tavern from the player's saved upgrades.

**ProfileStore** handles session locking, migrations, autosave and saving on leave.

### P2: cooking

**Flow:**
1. Pantry → counter.
2. Prep: wash, gut, butcher (carcass → cuts), grind (herbs and alliums), and cut with the rhythm minigame (Slice, Dice, Mince, Chunk, Fillet for fish).
3. Cook in the Stove Pan (knob, oil or butter) or the Stock Pot (water or milk, empty).
4. Season by the pinch, taste, add items to the serving tray, and press Serve.
5. The dish is graded F–S and stored as a `DishItem`, which can be sold at the Market.

**Physical faults** are modelled:
- cold or dry pan sticking;
- fat smoking (butter at about 150 °C, oil at about 205 °C);
- the boil plateau and reduction;
- surface browning and burning;
- overcooking dries meat;
- tough cuts need long moist heat;
- acid and fresh herbs fade with heat;
- fryer overcrowding causes oil soak (code ready, but the station is locked);
- carryover cooking while resting.

### P3: discovery

There is no recipe list. A served dish is matched against all 26 archetypes:
- **Strong match:** the dish is discovered (journal entry and banner).
- **Partial match:** a rustic variant at 0.55× value, a hint sentence about the biggest gap ("needed longer", "wanted a different method", "missing something – allium?", or a taste phrase), and the dish's next clue is unlocked into the Journal.
- **No match:** "Kitchen Experiment", valued from its raw ingredients.

Also included:
- the Taste action, with vague natural-language feedback plus remarks like "the middle is still underdone";
- Library books (25g, 70g and 200g, by tier) that reveal clues;
- mastery from 0 to 100 per dish (about score/18 per cook).

## 5. Cooking model, as built (Cook.luau)

- **Vessel temperature:** a first-order lag toward `ambient + knob × (maxTemp − ambient)`. Pot water is capped at 100 °C; boiling evaporates volume, which concentrates the broth.
- **Component:** surface temperature `Ts` approaches the medium temperature at the vessel's contact rate (a pan without fat is ×0.75). A wet surface is pinned at 100 °C until its water evaporates. Core temperature `Tc` approaches `Ts` at `0.0012 / thickness²`, where thickness = ingredient thickness × the cut factor (Whole 1, Chunk 0.6, Fillet 0.5, Slice 0.35, Dice 0.25, Mince 0.12).
- **Doneness:**
  - Proteins: the maximum core temperature reached. Thresholds by type (rare / medium / done / overcooked):

    | Type | Rare | Medium | Done | Overcooked |
    |---|---|---|---|---|
    | Meat | 52 | 60 | 70 | 80 |
    | Game | 55 | 63 | 72 | 82 |
    | Fish | 45 | 52 | 60 | 70 |
    | Egg | 60 | 65 | 72 | 85 |

  - Plants: thermal dose, ∫max(0, Tc − 70)dt / 10.
  - Burnt: browning ≥ 1.35.
- **Browning:** `(Ts − 140)/60 × 0.02 × burnRate` per second, ×0.7 for non-protein.
- **Infusion:** in liquid, a component's flavor relaxes toward the liquid's concentration, and the liquid leaches the component's flavor. The smoker adds the wood's flavor.
- **Grading weights:** ingredient quality 20 (q/5, ×0.75 unwashed, ×0.5 ungutted), doneness 30 (× cut consistency), flavor 30 (RMS similarity), texture 10, serving temperature 10 (asymmetric: too cold is penalised more).
- **Letters:** S ≥ 92, A ≥ 82, B ≥ 68, C ≥ 52, D ≥ 36. **Value:** base price × grade multiplier (S 1.6 … F 0.35).
- **Matching:** greedy identity × method similarity (Sear≈Saute 0.6, Boil≈Simmer 0.7, Roast≈Bake 0.9), with −0.12 per unwanted extra component (every unassigned component, raw herbs included). Score = 0.6 structure + 0.25 flavor + 0.15 doneness.
  - **Discovered:** score ≥ 0.72 and structure ≥ 0.85.
  - **Rustic:** score ≥ 0.4.
- **Cut rhythm:** scored from the intervals between taps as the server received them, with 40 ms of jitter forgiven. Taps faster than 80 ms are ignored. The session times out after taps × beat + 4 s.

## 6. Known gaps, limits and risks in what exists

1. **Nothing has run in Studio.** Runtime errors are likely somewhere: UI layout, prompt placement, the WedgePart roof orientation, the ProfileStore path. The first job is to fix whatever the user reports.
2. **Only 4 dishes can be cooked today** with Market goods and the starter Pan and Pot: Seared Rabbit Loin, Hearty Root Stew, Sunny Fried Egg, and Rabbit & Root Stew.
   - Herb Potatoes, Garlic Rabbit, Bramble Compote and Meadow Salad need Meadow forage (P4).
   - Oven, fryer and smoker dishes need upgrades that can't be bought until P6.
3. **Tavern upgrades can't be bought.** No Ledger/TavernService exists, so the Oven, Fryer, Smoker and Second Stove can't be reached in play. Wood has no source either, so smoking and "Smoked" preservation can't be tested.
4. **Parts with no behaviour yet:**
   - Waygate, Guild Hall and Blacksmith anchors have no prompts.
   - The Scrying Table and Ledger parts have no prompts.
   - The seats are disabled and there are no customers.
   - The menu board is only a sign.
5. **Mastery unlocks are tracked and displayed but not implemented:** batch cooking at 25, hired cook NPC at 50, Signature Dish at 100.
6. **Clue sources:** recipe scraps can be read but nothing drops them yet (monsters, P5). Customer-request clues aren't built (P6).
7. **Simplifications against the spec:**
   - Wash, gut and grind are instant buttons; there is no mortar minigame.
   - Uneven cuts scale the doneness and texture scores instead of simulating each piece.
   - The serving temperature is graded at plating time. Dishes don't cool on the pass afterwards: `DishItem` has no temperature or plated time, so P6 must add this.
   - Kitchen state isn't persisted. When a player leaves, untouched raw counter items go back to the pantry and everything else is lost.
8. **Known risk:** the pantry remotes take an *index*. If the pantry changes between the client rendering it and sending an action, the wrong stack could be targeted. Consider stack ids.
9. **Sounds:** every id in `Config.Sounds` is empty, so there is no audio until the user adds owned asset ids.
10. **Profile fields for later phases** are in the template but unused: roster, party, expedition, gearBag, materials, consumables, scouted, recruitSeed, recruitRefreshAt, gankCount, bountyUntil.
11. **A stale comment:** `WorldService` mentions a `ZoneLightingController` that doesn't exist yet. It's intended for P4.

## 7. Not yet built (P4–P10, from the original spec)

### P4: guild, adventurers, Thornwood Vale
- **Guild Hall recruit board:** 4 candidates, refreshed every 20 minutes, rarity Common to Epic, hire fee and daily wage.
- **Roster and party:** up to 8 on the roster, one active party of up to 4.
- **Classes:** Hunter, Forager, Angler, Warden, each with stat growth.
- **Stats:** STR/AGI/END/PER/FIN, with derived stats. Levels 1–30 give +3 points per level and a perk every 5 levels.
- **Gathering skills:** Hunting, Foraging, Fishing and Woodcutting, levels 1–20.
- **Equipment:** 9 slots, gear rarity, level requirements and stat rolls.
- **Traits:** 1–3 per adventurer.
- **Needs:** stamina, morale (quits at 0) and hunger (eats rations).
- **UI:** party, inventory and equipment, plus ration allocation.
- **Thornwood Vale greybox:** a `ValeBuilder` reading `WorldLayout.Vale`, with nodes and dens, signposts, and per-zone lighting and fog.
- **Gathering AI:** an FSM with PathfindingService, cached paths and a 0.5 s tick; nodes respawn on timers.
- **New data modules:** Classes, Traits, Perks, Gear, Zones, LootTables.
- **Waygate:** dispatching the party.

### P5: Overview Map and combat
- **Overview Map:** opened with the M key or the Scrying Table.
  - Shows zone tints, party icons with HP bars, and fog of war.
  - Enemy parties are visible only within Perception range.
  - Commands: move waypoint, gather target, focus, stance, retreat, recall.
  - Live loot panel with quality stars, freshness bars and carry weight.
  - Return Scroll for instant recall.
- **Combat:** server-resolved stat combat (attack, defense, crit, AGI dodge).
- **Downed and knocked out:** downed with a 30 s bleed-out and a 5 s revive; knocked out leaves the adventurer injured, with a recovery timer.
- **Party wipe by monsters:** a Lost Pack with 30% of the bag stays lootable for 5 minutes.
- **Monsters:** data-driven, not full Humanoids, and spawned only near parties. They drop materials and recipe scraps.

### P6: customers and the tavern day
- Customer archetypes, the daily menu and player prices (overpricing hurts reputation), and a 12-minute day cycle (8 open, 4 prep).
- Reputation unlocks, the Ledger with upgrade purchases (wiring up the existing `Upgrades.luau`), and dish cooling on the pass.
- Customer-request clues.

### P7: PvP
- PvP in Whisperwood, Riverbend and Old Grove; stances; the winner takes 50% of the bag.
- Protections: safe Meadow, a 2-hour new-player shield, reduced loot across level gaps, and a bounty flag for repeat gankers.

### P8: offline expeditions
- When a player leaves, their party is simulated abstractly. On rejoin, elapsed time is resolved (capped at 2 hours) at 60% efficiency.
- A "Welcome Back" report shows the results. Offline parties can't be attacked.

### P9: Tier 3, crafting, mastery, polish
- Old Grove content and the Thornback Boar mini-boss.
- Blacksmith gear crafting.
- Mastery unlocks: batch cooking, the hired cook, and Signature Dishes on the menu board.
- Juice and polish: customer reactions, sound ids, and so on.

### P10: balance and hardening
- Balance tables: XP curve, gear stats, gather rates and prices.
- An anti-exploit audit.
- A mobile UX pass.
- Monetization (game passes for convenience and cosmetics only).

## 8. Conventions to keep

- Every client-to-server remote is declared in `Net.Contract` with a rate and argument types. The handler also re-checks ownership, location and resources on the server.
- Content goes only in `src/shared/Data/*`. Adding content must not require code changes.
- Pure math goes in shared modules with no Roblox APIs, plus one runnable `tests/*.test.luau` check.
- Freshness and offline progress are computed from timestamps and never ticked.
- No TODO stubs. Anything out of scope is stated explicitly.
- Run the type-check and `rojo build` before handing anything over.

---

## 9. Update: Step 0 + P4 (2026-12-04)

**Status:** P1–P3 were verified in Studio and committed (`f9ce91d initial commit`). Step 0 and P4 are **code complete but NOT tested in Studio**. They pass the type check (0 errors), `rojo build`, and all three test files (`cook`, `adv`, `migration`). Nothing new is committed; the user commits and pushes. Rojo stays at 7.4.4.

This section supersedes the status lines in sections 1 and 6 where they differ.

### 9.1 Step 0 (prep)

| Item | What was done |
|---|---|
| Debug panel | `DebugService` (server) and `DebugController` (client; HUD "Debug" button or F8). The server registers the handlers only when `RunService:IsStudio()` and re-checks inside each one; the client builds the panel only in Studio. Remotes in `Net.Contract`: `DebugGold`, `DebugGive(id, qty, quality, freshness)` (freshness is turned into a back-dated harvest time; wood comes through the same remote), `DebugUnlockAll` (all upgrades plus a tavern rebuild), `DebugJournal("reveal"\|"reset")`, `DebugReset` (fresh template via `DataService.Reset`), and two extras for P4 testing: `DebugRecruits` (re-rolls the board) and `DebugAdvXP`. |
| Stack uids | `IngredientStack.uid` was added. `InventoryService.find(data, uid)`; `takeOne(data, uid)`; `addStack` assigns a uid to every new, non-merged stack. Every pantry remote now takes a uid: `KitchenTake`, `MarketSellIngredient`, `PantryStore`, `PantryPreserve`. Both clients send `s.uid`. |
| Dish fields | `DishItem.platedAt` and `DishItem.servedTemp` (from the new `Cook.Result.plateTemp`). Stored only; cooling on the pass is P6. |
| Migrations | Moved into the pure module `src/server/Data/Migrations.luau` (CURRENT = 2). The v1 → v2 step assigns stack uids and backfills `platedAt = cookedAt` and `servedTemp = 22`. `DataService` runs `Reconcile()` then `Migrations.run`. Test: `tests/migration.test.luau`. |
| Stale comment | Removed from `WorldService`; `ZoneLightingController` now exists. |
| Rate-limit fix | Each remote's token bucket now holds at least one call, `max(1, rate × 2)`. Before, any rate below 0.5 per second could never fire. |
| Bug found and fixed | The pattern `local _, a = if data then Find(...) else nil, nil` only took the if-expression's first value, so `a` was always nil. It was in the new Guild handlers and also in the P3-era `PantryStore`, `PantryPreserve` and `MarketSellIngredient` (introduced during the uid refactor, before any Studio run). All are rewritten as an early return followed by a plain call. |

### 9.2 P4: what exists now

**Data** (`src/shared/Data`):

| Module | Contents |
|---|---|
| `Classes` | Hunter, Forager, Angler, Warden: base stats, per-level growth, skill affinity ×1.3 for their specialty, default focus, starter kit by slot, perk pool, pawn colour |
| `Traits` | 12 traits: the 8 from the spec plus Strong Back, Lazy, Lumberjack and Quick Learner, each with good/bad and mods |
| `Perks` | 16 class perks and 3 general perks |
| `Gear` | 16 Common starter items across all 9 slot types (Accessory fits Accessory1/2), plus the rarity roll table |
| `Zones` | Tier, level band, safe flag, dispatchable flag, lighting and fog, tree density, and node specs. Old Grove has no nodes until P9 and is not dispatchable. |
| `LootTables` | 9 node tables: skill, time, XP and weighted entries |
| `Names` | Name pool for recruits |

The mod keys are documented in `Traits.luau`.

**Pure math** (`src/shared/Expedition/Adv.luau`, tested by `tests/adv.test.luau`):
- **Derived stats:**
  - HP = 50 + 8·END + 4·level
  - ATK = 5 + 2·STR + gear
  - DEF = 1.5·END + gear
  - Crit = 5% + 0.4%·FIN (max 50%)
  - Dodge = 0.4%·AGI (max 40%)
  - Move speed = 12 + 0.15·AGI studs/s (max 24)
  - Carry = 15 + 1.5·STR kg
  - GatherPower = (0.5·PER + 0.5·FIN + 2·skill level + tool power) × class affinity
  - GatherSpeed = 1 + 0.01·AGI + 0.01·FIN + 0.03·skill level

  Trait and perk mods apply on top.
- **XP:** a level needs ⌊50·L^1.6⌋ XP. Each level gives +3 stat points plus class growth, and every 5th level flags a perk choice. Max level 30.
- **Skills:** a skill level needs ⌊20·S^1.5⌋ XP. Max skill level 20.
- **Perk options:** two from the class pool and one general perk, deterministic per level.
- **Gather roll:** a weighted entry from the loot table. Count = base × (1 + power/40) × (1 + yield mod). Quality = round(1.5 + tier + (power − 6·tier)/15 + mods ± 0.6), clamped to 1–5.
- **Recruits:** rarity weights Common 60 / Uncommon 28 / Rare 10 / Epic 2.

  | Rarity | Stat budget | Traits | Fee | Wage |
  |---|---|---|---|---|
  | Common | 18–22 | 1 | 40g | 5g |
  | Uncommon | 22–26 | 1–2 | 90g | 12g |
  | Rare | 26–30 | 2 | 200g | 25g |
  | Epic | 30–34 | 2–3 | 450g | 50g |

  The hire fee also adds 2 × the stat total. Rare and Epic recruits mostly re-roll bad traits.
- **Gear rolls by rarity:** Common none; Uncommon 1 roll of +1–2; Rare 2 rolls of +2–3; Epic 3 rolls of +3–4.

**Server:**

*`GuildService`:*
- The board is generated per player and changes every 20 minutes, seeded by `recruitSeed` plus the board window; `recruitRefreshAt` is the next refresh time. Hired candidates are marked by id.
- The roster holds up to 8 and the party up to 4. New hires auto-join the party if there is room.
- Hiring builds the class kit at the adventurer's rarity and equips it.
- Other handlers: SpendStat, ChoosePerk (validated against `perkOptions`), Equip/Unequip (slot fit, level requirement, moving gear between adventurers), Dismiss (gear stays in the bag), and Quartermaster purchases.
- Hiring and buying require standing near the Guild Hall.
- Every 10 s, benched adventurers recover: stamina +2, hunger −2, morale +1.
- A wage is charged once per 12-minute "tavern day" while you're online. If it can't be paid, morale drops by 20. A benched adventurer at 0 morale quits.
- The Blacksmith prompt says it opens in P9.

*`ExpeditionService`:*
- **Prompts:** the Waygate has "Expedition" (opens the panel) and "Enter Thornwood Vale" (teleports the player, with `RequestStreamAroundAsync`). The Vale arrival arch has "Return to Emberhollow". Each tavern's Scrying Table has "Recall Party", as the temporary recall until the P5 map.
- **Dispatch:** done at the Waygate, one party at a time. It requires members with stamina ≥ 20 and a dispatchable zone. Up to 8 dishes can be packed as rations; they come back if not eaten.
- **Pawns:** each adventurer is an anchored, non-colliding block with a name and state billboard. There is no Humanoid, and pawns are moved every frame along path waypoints.
- **State machine,** ticked every 0.5 s: Travel → Seek → ToNode → Gather → … → Return → Arrived. Other states: Idle (no free node; retries after 3 s), Exhausted (stamina 0, walks back) and Resting.
  - Seek picks the nearest free node of the focus kind, falling back to any free node in the zone.
  - Nodes are claimed so two pawns never share one. A gathered node dims and respawns on a timer (75–200 s).
- **Pathfinding:** `PathfindingService` with `Costs = {Water = math.huge}`. The river and lake carry a "Water" `PathfindingModifier` volume with a gap at the bridge. Paths are cached by 24-stud start and end cells (up to 300 entries). If no path is found, the pawn walks in a straight line.
- **Needs:** hunger fills in about 10 minutes. At 60 the pawn eats the best-graded ration: hunger resets to 0, stamina +25, morale + a grade bonus, and a 5-minute gather-speed buff (S ×1.25 … F ×1.0). Morale drains about 1 per minute (×3 when starving) and never below 1 on a trip. Each gather costs 4 × staminaUse.
- **Bag:** the bag is party-wide and capped by the sum of members' carry. A full bag triggers the return.
- **XP:** each gather gives skill XP plus half as much character XP. Completion adds 10 XP per minute out, capped at 200 per adventurer.
- **Scouting:** nodes within 60 + 3·PER studs are written to `profile.scouted` (for the P5 fog of war).
- **Persistence:** the bag lives in `profile.expedition`. On return, the bag goes into the pantry through `addStack` (new uids), materials into `profile.materials`, and leftover rations back to the dishes.
- **Leaving or crashing:** leaving the server ends the trip at once and deposits the bag (offline simulation is P8). A crash leftover is deposited on the next load.
- **Live updates:** the live party summary streams to the client about once a second through `ExpeditionState`, and the roster replicates each second while a party is out.

*`ValeBuilder` (called by `WorldService`; nodes are exposed as `WorldService.Vale`):*
- 2000×2000 ground with zone tints and roads.
- The river (visual water plus two impassable volumes) and a bridge with rails.
- The 4 fishing docks are the Riverbend fishing nodes.
- The Old Grove lake (impassable) and the boss arena: a clearing, a ring of 12 stones and a sign. The fight itself is P9.
- The arrival arch and signposts.
- Decorative trees, seeded per zone.
- About 110 nodes (Meadow 50, Whisperwood 50, Riverbend 16, Old Grove 0), placed to avoid roads, water and each other. Each node model carries `NodeId`, `Kind` and `Zone` attributes.

**Client:**

| Controller | What it does |
|---|---|
| `GuildController` | Guild panel: recruit cards with a refresh countdown; the Quartermaster.<br>Party panel (P): roster cards (party badge, ★ level-up marker, stamina bar) and a detail view (XP bar, Bench/In-party toggle, two-step Dismiss, stats with + buttons, derived stats, skills with power and speed, needs, traits and perks with the perk picker, 9 equipment slots with Unequip, gear bag with Equip buttons). It keeps the scroll position on refresh. |
| `ExpeditionController` | Planning view: party, zone, focus and ration toggles, then Dispatch.<br>Live view: members, bag, weight bar, log, Recall.<br>HUD line under the gold. |
| `ZoneLightingController` | Tweens Lighting and Atmosphere to the zone's settings when the player crosses into it, and back to the hub look outside the Vale. |
| `DebugController` | The Studio debug panel described in 9.1. |

**DataService** now also replicates `roster`, `party`, `gearBag` and an `expedition` summary (or `false`).

**These existing profile fields are now used** (no duplicates were created): `roster`, `party`, `expedition`, `gearBag`, `materials`, `scouted`, `recruitSeed`, `recruitRefreshAt`. Still unused: `gankCount` and `bountyUntil` (P7), and `consumables` beyond recipe scraps.

### 9.3 P4 limits and things to watch in Studio

1. **Nothing in Step 0 or P4 has run in Studio yet.** The likeliest trouble spots:
   - pathfinding over long distances (a straight-line fallback exists);
   - pawns clipping through trees when the fallback is used;
   - billboard and pawn visuals;
   - the two prompts stacked on the Waygate (Expedition on E, Enter Vale on F);
   - zone lighting timing on first load;
   - Party panel performance while it re-renders every second during an expedition.
2. **No monsters or combat (P5).** Attack, defense, HP, crit, dodge and the "Coward" flee mod are computed but unused. Stance is stored as "Defensive". No materials drop yet, so `exp.materials` stays empty.
3. **No Overview Map (P5).** The only commands are dispatch with zone and focus, and recall. Scouting data is collected but not displayed.
4. **Hunting is gathering for now.** Rabbits and deer come from "warren" and "deer trail" nodes. In P5 they could become creatures.
5. **Offline expeditions (P8):** leaving returns the party at once.
6. **Wages:** charged only while the player is online, once per 12-minute day. When the P6 day cycle exists, wage timing should follow it.
7. **Recruit board:** a dismissed adventurer can reappear on the board until it refreshes (hired status is checked by id). Roster maximum is 8; the planned +2 game pass is P10.
8. **Injury:** `injuredUntil` exists but nothing sets it until knockouts in P5.
9. **Balance is first-pass** and needs P10 tuning: XP curve, wages, fees, gather times and respawns, hunger and morale rates.
10. **Dishes cookable after P4 loot:**
    - Meadow forage: Herb Potatoes, Garlic Rabbit, Bramble Compote, Meadow Salad, and Herb garnishes.
    - Whisperwood and Riverbend loot: Butter Mushrooms, Mushroom Soup, Venison Steak/Braise, Pan Trout, Crayfish Boil, Watercress Soup.
    - With Debug **Unlock all**, the oven, fryer and smoker dishes too.

    River crab (for Crab Cakes) and Tier 3 ingredients don't drop yet (P5/P9).

### 9.4 Next: P5

Overview Map (M key and Scrying Table) with fog of war from `profile.scouted`, the map commands, the live loot panel and Return Scrolls. Data-driven monsters (slimes, wolves, giant wasps, river crabs) that spawn only near parties. Server-resolved combat, the downed/revive/knockout rules, injuries, Lost Packs, and monster drops (materials and recipe scraps, which feed `ScrapRead`). Replace the temporary Scrying Table recall prompt with the map.

---

## 10. Update: Step 0 prep + P5 (2026-12-04)

**Status:** P4 was verified in Studio and committed (`85e8dd0 second`). Everything in this section is **code complete but NOT tested in Studio**: type check 0 errors, `rojo build` passes, and all four test files pass (`cook`, `adv`, `combat`, `migration`). The asset pipeline (10.1) is committed (`fb891ff`); everything from 10.2 on is uncommitted. The user commits and pushes. Rojo stays at 7.4.4. This section supersedes earlier status lines where they differ.

### 10.1 Asset pipeline (Step 0, item 1)


Every id is 0, so the game should look and behave exactly as the P4 greybox.

- **`src/shared/Data/Assets.luau`:** a name → asset id registry.
  - `Food` has an entry for every ingredient and every cut (Whole/Chunk/Fillet/Slice/Dice/Mince). It is generated from `Ingredients`; real ids go in `FoodOverrides`.
  - The other categories: `Stations` (Pan, Pot, Oven, Fryer, Smoker, Pantry, CuttingBoard, Pass, ScryingTable, Ledger), `Props`, `Nature` (one tree type per zone plus each node model), `Monsters` (for P5/P9), `Sounds` (moved out of `Config`) and `Icons`.
  - `Assets.content(id)` returns `"rbxassetid://id"`, or `""` when the id is 0.
- **`src/server/World/AssetLoader.luau`** (server only):

  | Function | What it does |
  |---|---|
  | `Preload` | Loads every non-zero id in parallel: Model ids via `InsertService:LoadAsset`, `{kind="Mesh"}` entries via `AssetService:CreateMeshPartAsync` |
  | `Has`, `Get(name, fallback?)` | Check for a template; clone it, or build the fallback |
  | `Place(parent, name, cf, size, fallback)` | Uniform-scales the art to the greybox box and centres it there, else runs the greybox fallback |
  | `Fit`, `Move` | Fit an instance into a box; move it by its bounding-box centre without rescaling |
  | `FoodName(ing, cut)` | The cut's art, falling back to Whole |
  | `Tint(inst, fn)` | Recolours from the original colour stored in a `BaseColor` attribute; also SurfaceAppearance.Color |
  | `Fade(inst, alpha)` | Fades from the original transparency stored in a `BaseTransparency` attribute |
  | `LargestPart` | Largest part by volume |

- **Refactored:**
  - `Greybox.sign`, `building` and `tree` go through the loader. A sign's text goes on the art's largest part.
  - Hub: fountain, Waygate arch, spectator platform, buildings, counters, market and sell stalls, trees. The menu board anchor is now a separate invisible part instead of the moved board.
  - Tavern: shell, lamps, every station (with an invisible root and an art `Glow` if provided), tables.
  - Vale: bridge, standing stones, arrival gate, per-zone trees (`Zones.treeAsset`), all 9 node models.
  - Kitchen food visuals: cut-aware art and browning tint. Glow is looked up recursively.
  - The sizzle and grade/discovery sounds now read `Assets.Sounds`.
  - Node depletion uses `AssetLoader.Fade` (the node's `marker` is now any Instance).
- **Not routed (still plain parts):** ground, roads, square, water volumes and planes, plot lots and fences (they're stretched, not uniformly scaled), seats, portal planes, anchors.
- **Limits:**
  - Art is scaled uniformly to fit inside the greybox box, so art with different proportions leaves gaps instead of stretching.
  - `InsertService` only loads assets owned by the experience's creator/group, or free ones.
  - Textured MeshParts without a SurfaceAppearance won't show browning, because Roblox ignores Color when a TextureID is set.
  - Icons are registered but no UI uses them yet.
- **P5 additions to the registry:** `Props.Pawn` (field adventurer; a part named `Body` gets the class colour), `Props.LostPack`, and the existing `Monsters.*` are now used. Pawn and monster art becomes client-cloneable templates in `ReplicatedStorage.FieldModels` (see 10.2).

### 10.2 Pawn networking (Step 0, item 2)

- Pawns are no longer server Instances. Each is a plain table simulated in one 4 Hz loop (`TICK = 0.25`, real `dt` from `task.wait`) that moves pawns, ticks monsters, runs the FSM, and sends one `Field` snapshot to every client: pawns `{k, o, n, c, x, z, s, hp, mh}`, monsters `{k, kind, x, z, hp, mh}`, and the hits since the last snapshot `{k, d, c, m}`. The server never writes a CFrame per frame (the old Heartbeat `PivotTo` is gone).
- `FieldController` (client) clones `ReplicatedStorage.FieldModels.<Pawn | monsterId>` into a local `Workspace.FieldClient` and glides each entity from its drawn position to the new target over one snapshot period (0.25 s), facing its movement. Downed pawns lie down. Name/state labels and HP bars are client BillboardGuis.
- Templates are built on the server by `MonsterService.Template(name, assetName, fallback)`: AssetLoader art or the greybox, pivot at the bottom centre, non-colliding, with an AnimationController + Animator added when missing ("AnimationController-ready").
- A path-request token (`pathId`) discards a late async path when the pawn has been given a new route meanwhile (chases and flights use straight lines).

### 10.3 Party panel (Step 0, item 3)

The panel rebuilds only when a structural signature changes (selection, dismiss arming, party list, expedition members, gear uids, restorative dishes, and per adventurer: level, stat points, pending perk, stats, perk count, equipment, injured or not). Otherwise `dyn` updaters refresh the stamina bars, XP bar and text, needs, and the injury countdown in place (every roster update, plus a 1 s ticker while open).

### 10.4 P5: what exists now

**Data:**

| Module | Contents |
|---|---|
| `Data/Monsters` (new) | slime (Meadow), wolf and giant wasp (Whisperwood), river crab (Riverbend): level, HP, attack, defense, crit, dodge, speed, aggro radius, leash, attack interval, XP, drops (Ingredient / Material / Consumable with chance and count), asset name, greybox look. Plus material display names. |
| `Data/Consumables` (new) | Return Scroll (80g at the Quartermaster), Recipe Scrap (drop only) |
| `Data/Zones` | `monsters = { cap, kinds }` per zone: Meadow 4, Whisperwood 6, Riverbend 4, Old Grove 0 |
| `Data/Dishes` | `restorative = true` on Hearty Root Stew, Rabbit & Root Stew, Creamy Mushroom Soup, Braised Venison Shank, Watercress Soup, Old Grove Feast Stew |
| `Data/WorldLayout` | `Vale.mapCell = 100` (fog-of-war cell size) |
| `Types` | `PartyExpedition.lastCombatAt?`, `DishArchetype.restorative?` (no migration needed: both optional) |

**Pure math** (`src/shared/Expedition/Combat.luau`, tested by `tests/combat.test.luau`):
- `roll`: dodge, then crit ×1.75, ±15% spread, armor `50 / (50 + DEF)`, minimum 1.
- `attackInterval` (1.6 s / (1 + 1%·AGI), ≥ 0.8 s), `shouldFlee`/`fleeThreshold` (Aggressive 10%, Defensive 25%, Evasive always when hit, + trait `flee`), `engages` (Evasive never; Aggressive non-cowards seek fights; anyone else only when attacked).
- `splitBag` (Lost Pack): drops exactly round(30% of the item count), floors per stack, the remainder to the largest fractional parts; conserves items. Tested on fixed and 500 random bags.
- `rebaseInjury` (bench ×1.5 recovery as a timestamp rebase), `treat` (S 60% … F 10% of the remaining time), `rollDrops`.

**Server:**

*`MonsterService` (new):* monsters are tables (no Humanoid, no server model). Spawning happens only in zones with standing adventurers: one every 6 s per zone up to the cap, 45–85 studs from a random adventurer, inside the zone, off the water, not within 120 studs of the arch, and not inside anyone's aggro range. A monster with no adventurer within 220 studs for 15 s despawns. AI: wander near home; aggro the nearest standing adventurer within its radius; chase in a straight line (it won't step into water); attack in melee range every `interval`; past its leash it walks home and heals fully. Lost Packs: a world object with a billboard, expiring after 5 minutes. It never requires ExpeditionService: hits on adventurers go through the `OnHit` hook that ExpeditionService sets.

*`ExpeditionService`:*
- **FSM priorities each tick:** Downed (bleed-out) → needs and HP regen (1%/s after 8 s unhit) → Flee → Revive a downed ally (nearest free adventurer not being hit) → Fight (stance rules; Defensive/Aggressive also help allies being hit within 35 studs; Aggressive hunts within min(Perception, 45)) → work (Travel, Move, Retreat, Seek, ToPack, ToNode, Gather, Return, Exhausted).
- **Combat:** adventurer attacks use `Adv.derived` attack/crit vs the monster's defense/dodge. Kills give every standing member the monster's XP and roll its drops: ingredients into the bag (quality from the monster level, weight-capped; a full bag starts the return), materials into `exp.materials`, recipe scraps into `profile.consumables` (they feed `ScrapRead`).
- **Downed / knocked out / wipe:** as in ARCHITECTURE "Combat". A KO sets `injuredUntil = now + 10 min`; the pawn leaves the field. When nobody is standing: Lost Pack with 30% of the bag, every member injured, the rest deposited.
- **Map commands** (`MapCommand`): move (waypoint; switches `exp.zone` when it's in another dispatchable zone and anchors node picking near it), gather (nearest free adventurer to a scouted node), focus, stance, retreat (stop fighting, walk up to 120 studs toward the arch, no new fights for 12 s, then gather again), recall (walk to the arch, still vulnerable). `UseReturnScroll` ends the trip at once and deposits everything (downed adventurers are rescued without injury).
- **Scouting:** each second, standing adventurers mark 100-stud map cells (`c<ix>_<iz>`) and nodes within Perception in `profile.scouted`, which now replicates. The node list (`valeNodes`) is sent once on load.
- **Summary** (`ExpeditionState`, 1 Hz) now carries HP, bleed timers, bag items with harvest time (for freshness bars), materials, stance, Return Scroll count, the monster ids and Lost Packs within any standing adventurer's Perception, and the waypoint.
- **Dispatch** refuses injured party members.
- **Scrying Table:** the temporary "Recall Party" prompt is replaced by "Overview Map".

*Combat-log rule (groundwork for P7/P8):* `exp.lastCombatAt` is set on every hit given or taken. If the owner leaves within 30 s of it, the party stays in the world for 30 s more (still simulated and attackable), then deposits. `DataService.Hold(player)` (new) keeps the profile loaded until then (cap 45 s); `Net.Fire` became a no-op for departed players. On server shutdown the linger is skipped. **For P7:** a PvP-flagged party should use the same path, and loot taken from a lingering party must be written before the hold is released. **For P8:** the offline simulation should start after the linger ends, not at leave time.

*`GuildService`:* PartySet rebases an injured adventurer's timer (bench ×1.5); `TreatInjury` (new remote) feeds a restorative dish; the Quartermaster sells consumables through `GuildBuyGear`.

*`DebugService`:* `DebugMonster` (spawn near your party), `DebugPartyHp` (± HP through the normal hit path), `DebugInjure` (seconds, 0 heals), `DebugConsumable` (Return Scrolls, scraps). The panel has a button per monster plus damage/heal, injure/heal and +1 scroll/scrap.

**Client:**

| Controller | What it does |
|---|---|
| `MapController` (new) | Map from `WorldLayout.Vale` (zones, names, roads, river, bridge, lake, arena, arch), fog cells, scouted node dots, adventurer markers with HP bars, monster and Lost Pack markers, waypoint. Tap = waypoint; tap within 16 px of a scouted node = gather. Side panel: focus, stance (with descriptions), Retreat, Recall, Return Scroll (count), adventurers with HP, bag with ★ and freshness bars, weight bar, materials, log. M key, HUD button, Scrying Table. |
| `FieldController` (new) | See 10.2; also hit flashes (Highlight) and floating damage numbers ("miss", yellow crits). |
| `ExpeditionController` | Live view shows HP and an "Open Overview Map" button; the HUD line shows "n in combat"; planning lists injured members. |
| `GuildController` | 10.3, the injury section with Treat buttons, an "injured" badge, Perception in Derived, consumables at the Quartermaster. |
| `DebugController` | P5 buttons. |

### 10.5 Bug fixed while doing this

- **Root cause:** `ExpeditionService` had its own `PlayerRemoving` handler that aborted the party *without* depositing, and Roblox doesn't guarantee it runs after DataService's release callback, so a leave could discard the bag. It is removed; DataService's release is now the only exit path.

### 10.6 Limits and things to watch in Studio

1. **Nothing in this section has run in Studio.** Likely trouble spots: the map tap coordinates (`input.Position − map.AbsolutePosition` under the ScreenGui's `IgnoreGuiInset`), billboard heights on the greybox models, pawn feet sinking 1 stud on the bridge deck (clients place models at ground height 0), and balance of the monster numbers.
2. **Monsters move in straight lines** and stop at water instead of pathfinding; chasing and fleeing adventurers also walk straight and can wade through the river.
3. **HP isn't persisted:** every trip starts at full HP; only injuries persist.
4. **Visibility:** the map filters monsters and packs by Perception on the server, but the 3D world shows every monster to anyone standing in the Vale. Enemy *parties* on the map are P7.
5. **Map controls are mouse/touch:** waypoints and node taps need a pointer; the side-panel buttons work with a gamepad.
6. **Lost Packs** are looted automatically by any party that sees one, and are lost on a server restart.
7. **Balance** (monster stats, spawn rates, drop chances, injury length, scroll price) is first-pass for P10.
8. **Old Grove** has no monsters until P9 (Thornback Boar).

### 10.7 Next: P6

Customers and the tavern day: archetypes, the daily menu and prices, the 12-minute day cycle, reputation, the Ledger with upgrade purchases, dish cooling on the pass, and customer-request clues.

---

## 11. Update: Step 0 fixes + P6 (PARTIAL, stopped at the weekly usage limit) (2026-12-04)

**Status:** P5 verified in Studio and committed (`dd2a149 p5`). The Step 0 fixes are done. P6 is **about 70% done**: the server side, data, pure math and tests are written, but the client panels aren't. **Don't run P6 in Studio yet.** The server will run and customers will walk in, but there is no UI to set the menu, serve orders or use the Ledger, so the loop can't be completed by hand (the Debug panel buttons are missing too).

Checks on the current tree: type check **0 errors**; `rojo build` passes; all 6 test files pass (`cook`, `adv`, `combat`, `migration`, `route` (new), `tavern` (new)). Nothing is committed. Rojo stays at 7.4.4.

### 11.1 Step 0 fixes (done)

1. **Return Scroll** (`ExpeditionService`):
   - It's refused within 10 s of `exp.lastCombatAt` ("wait Ns").
   - Otherwise it starts a 3 s channel (`party.scrollEnd`).
   - Any damage that lands on a party member (dodges don't count) cancels the channel, and the scroll isn't consumed.
   - The scroll is consumed and the trip ends only when the channel completes (in `tickParty`), so downed adventurers are rescued only then.
   - The summary carries `scrollLeft`, and the map button shows "Reading... Ns".
2. **Chases and flights avoid water:**
   - New pure module `src/shared/Expedition/Route.luau`, tested by `tests/route.test.luau`, including 400 random routes that must all stay dry.
   - A move whose path crosses the river is sent over the bridge: the route goes to the near bridge head, across, then on to the target.
   - A move through the lake follows the shore in 45° arcs.
   - The router is recursive, so a lake detour that then needs the bridge also works.
   - `setDirect` (chase, flee, revive) and the pathfinding "no route" fallback both use it.
   - `ValeBuilder.BRIDGE_GAP` is now exported.

### 11.2 P6 parts that are written

| Piece | State |
|---|---|
| `Data/Customers.luau` (new) | Six archetypes: farmer, guard, adventurer, merchant, noble, critic. Each has a budget range, patience, flavor likes, tier weights, reputation gate, spawn weight, tip rate, reputation weight, request chance and colour. Also 5 reputation tiers, request wording (flavor words, place words, templates) and reaction lines with emotes. |
| `Tavern/Tavern.luau` (new, pure) | Day phases (4 min prep, then 8 min open). Dish cooling: Newton cooling from `servedTemp`/`platedAt` with τ = 480 s, computed from timestamps. Cosine flavor preference. Price score: free up to 1.0× fair value, zero at 1.6×. Weighted menu choice (preference × tier × expected grade × price, budget-capped). Satisfaction: quality 40, preference 20, temperature 15, wait 10, price 15, plus 0.25 for a fulfilled request. Payment: half price below 0.3 satisfaction; tips above 0.6, doubled for a fulfilled request. Reputation change, with an extra penalty above 1.3× fair price and a critic weight of ×6. Walkout penalty, spawn interval by reputation, tier lookup, reaction key, and request traits, phrase and match. |
| `Cook.tempScore` | The asymmetric serving-temperature score is now shared by grading and by customers. |
| `tests/tavern.test.luau` (new) | Day clock, cooling (exact at τ, monotonic, a day-old dish is at room temperature, a chilled dish warms up), pricing and overpricing reputation, satisfaction and payment, reactions, ordering (preference, budget, grade, statistical weighting), tiers, and request phrase and match for all 26 dishes. |
| `TavernService.luau` (new) | **Day clock:** per player in `profile.tavern.day`/`clock`; it advances only while online and resumes on rejoin. At day end: wages through `GuildService.PayWages`, `tavern.last` summary, a toast, and a reset of `today`.<br>**Customers:** server tables at 4 Hz: Enter → order or request → Wait (patience) → Eat → Leave. They spawn only while open, with a non-empty menu and a free seat. Reputation-gated weighted archetypes. Seats are read from the tavern's `Seats` folder. Doors close at day end without penalty, and leaving the server removes customers without penalty.<br>**Requests** reveal the next Journal hint for that dish (`RecipeService.RevealHint(player, nil, dishId)`).<br>**`ServeDish`:** validates ownership and the order, removes the dish, computes the cooled temperature, satisfaction, payment, tip and reputation, then shows a bubble and toast. The critic's verdict toast shows stars.<br>**Remotes:** `MenuSet`/`PriceSet` (prep only, discovered dishes, ≤ 6 items, price 1..4× base) and `BuyUpgrade` (reputation gate, gold, `PlotService.Rebuild`).<br>**World:** menu board SurfaceGui text, an order-ticket billboard over the Pass, and prompts: Menu Board "Set Menu", Pass "Serve Orders" (F), Ledger "Open Ledger".<br>**Networking:** `Diners` snapshot to all clients; `TavernState` to the owner at 1 Hz. |
| `TavernBuilder` | `Base()`/`SIZE` exported, plus a `MenuBoard` station part (`Assets.Props.MenuBoard`). `Assets.Props.Customer` was added. |
| `GuildService` | Wages moved out of the 10 s upkeep into `PayWages` (called at day end). `Today()` was removed. |
| Migration v3 | Resets `lastPaidDay` (the old `os.time()//720` scale would have blocked wages forever). Tested. The new `tavern.day/clock/today/last` fields come from `Reconcile` (ProfileStore's is deep, which I checked). |
| `Net.Contract` | Added `Diners`, `TavernState`, `MenuSet`, `PriceSet`, `ServeDish`, `BuyUpgrade`, `DebugDay`, `DebugCustomer` and `DebugReputation`. |
| `DebugService` | Handlers for skip to open, end the day (back to prep), spawn by archetype (also used for the critic), and set reputation. |
| `FieldController` | A second entity set for diners from the `Diners` snapshot, with the same glide interpolation. Customers are tinted by archetype and have no HP bar; the label shows name plus bubble. |
| `Types` | `TavernData`, `DaySummary` and the real `CustomerDef` shape. |

### 11.3 What's missing (cut off by the usage limit)

1. **`src/client/Controllers/TavernController.luau`. This is the main gap.** It needs:
   - a HUD day line (phase and countdown from `TavernState`, around (360, 70));
   - a **Menu** panel (discovered dishes, an on/off toggle that sends the whole list with `MenuSet`, price −5/−1/+1/+5 with `PriceSet`, fair value and stock grade, and a prep-only notice);
   - a **Pass** panel (orders from `TavernState`, the matching stored dishes per order with a live temperature from `Tavern.dishTemp` and `workspace:GetServerTimeNow()`, sending `ServeDish`; rebuild only when the order keys or dish uids change);
   - a **Ledger** panel (reputation and tier, today's and the last day's books from the `tavern` slice, upgrade Buy buttons with gold and reputation gates, and what each tier unlocks).

   The server already sends `OpenPanel` "Menu", "Pass" and "Ledger".
2. **`DebugController` buttons:** skip to open, end day, spawn each archetype, spawn critic, and set reputation (a TextBox). The server side exists.
3. **Docs:** a README P6 Studio checklist; ARCHITECTURE updates (remote table, `TavernService`, the `Tavern.luau` math, phase status, test list).
4. **Not reviewed yet:** customer y-height on the floor and seats, and whether the walk from the door clips through tables (models don't collide, so it's only visual); bubble readability; the menu board's face direction.
5. **The memory note and the commit are up to the user.** Nothing is committed.

### 11.4 Next session

Write `TavernController` plus the debug buttons, then README/ARCHITECTURE, then the type check, build and tests. After that, the user runs the P6 checklist in Studio.

### 11.5 P6 finished (2026-12-05)

**Status:** P6 is code complete. **Not tested in Studio yet**: run the new README section "How to test the Step 0 fixes + P6 in Studio" (15 steps). Note: the P6 server work was on `main` (`1ee0d74 last for now`); there is no `p6-wip` branch. This session's changes are uncommitted; committing is up to the user.

Checks: type check **0 errors**; `rojo build` passes; all 6 test files pass. Rojo stays at 7.4.4. No server game logic changed; the client panels didn't expose any server bugs.

| Piece | What was done |
|---|---|
| `TavernController.luau` (new) | **HUD day line** at (360, 70): day, phase, countdown (ticks locally between the 1 Hz `TavernState`), and the open order count.<br>**Menu panel** ("Menu"): every discovered dish with fair value and stock (same rule as the server's `expected`), Add / On menu toggle (sends the whole list with `MenuSet`; a 7th is refused client-side too), price −5/−1/+1/+5 with `PriceSet` (clamped 1..4× base), above-fair / overpriced warnings. When open: read-only with a red notice; it re-renders when the phase flips.<br>**Pass panel** ("Pass"): one card per order (the request phrase for requests), a patience bar, and the matching stored dishes (any dish for a request) with live temperatures from `Tavern.dishTemp` + `workspace:GetServerTimeNow()`, coloured by `Cook.tempScore`. It rebuilds only when the order keys or dish uids change; otherwise the bars and temperatures refresh in place every 0.5 s.<br>**Ledger panel** ("Ledger"): reputation, tier and the distance to the next tier; today's and last day's books with net; upgrade cards (Built / Needs N rep / Buy); the tier list with what each unlocks (derived from `Customers.minReputation` and `Upgrades.reputation`). |
| `DebugController` | P6 row: Skip to opening, End day (back to prep), Spawn for each archetype (the Food Critic is one of them), a reputation TextBox plus Set reputation. |
| Visual fixes (11.3 item 4) | **Menu board** faced the front wall 7 studs away (text unreadable from inside): turned 180° so its Front face looks into the room.<br>**Customer height**: they walked at floor height (y 1) outside too, floating over the lot (0.6), and stood on top of the chair (y 2). Now: lot height outside, a step over the sill, floor height inside and at the chair (the greybox has no sitting pose).<br>**Door-to-seat walk**: a straight line from the door, which cut through front-row tables and chairs for back-row seats. Now `route()` goes door → front aisle → the gap beside the table column → behind the chair (so they end up facing the table), using the shared grid `TavernBuilder.tableAt(i)`. `leaveVia` walks the passed waypoints back in reverse, so a customer leaving mid-walk also retraces their path. A scratch check of every segment for all 8 seats against all furniture footprints (with the customer's half-width) found 0 overlaps.<br>**Bubble**: name and speech used to share one auto-scaled label, so long lines shrank everything. Now a small name line plus a separate speech bubble on a dark rounded backing (wraps, max text 26), `AlwaysOnTop` so walls and tables don't hide it, MaxDistance 70. |
| Docs | README: the P6 checklist. ARCHITECTURE: folder tree (Route, Tavern, Customers, TavernService, TavernController), schema version 3, P6 remotes in the contract table, a "Tavern day" math section, phase status (Step 0 prep and P5 marked verified per section 11). |

**Watch in Studio:** whether `AlwaysOnTop` bubbles feel noisy for players walking past another player's tavern (lower `MaxDistance` in `FieldController` if so); the Pass card height with many request matches (it scrolls sideways).

**Next:** the user runs the P6 checklist and reports Output errors; then P7 (PvP).

## 12. Update: plating and ingredient decay removed (2026-12-05)

Two mechanics are gone. Matching thresholds, method similarity, dish components and flavours, customers, cooling on the pass, rations and healing are unchanged.

**Plating → Serve.**
- The player adds up to 6 counter items or whole vessels (8 parts at most) to the serving tray and presses **Serve!**. There's no 3×3 grid, no positions and no garnish slot.
- `KitchenPlate(entries)` takes only the entry list. `Cook.platingScore` is deleted and `Cook.evaluate(dishes, plated)` lost its positions and garnish arguments.
- Grading weights: quality 0.20, doneness 0.30, flavour 0.30, texture 0.10, temp 0.10 (plating's 10% went to doneness and flavour).
- `garnish` is gone from the dish type and all 6 dishes that had it. `Cook.match` counts every unassigned component as an extra, so a raw herb on seared_rabbit, herb_potatoes (beyond its required herb), butter_mushrooms, venison_steak, pan_trout or roast_boar costs 0.12 structure. Hints that suggested a garnish were reworded.
- Player-facing "Plate" text is now "Serve" (kitchen tray, Pass prompt, Pass panel notice). The internal field `DishItem.platedAt` keeps its name.

**Ingredient decay.**
- Deleted: `Cook.decayMult`, `Cook.freshness`, `Cook.rebase`, `Cook.STORAGE_MULT`, `Cook.PRESERVE_MULT`, `halfLifeHours` on every ingredient, `Comp.fresh`, `Plated.fresh`, every freshness bar (Market, Pantry, Kitchen, Map bag), the `PantryStore` remote, and the Icebox and Cellar upgrades.
- Flavour scales by quality only; the quality grade part is `q/5` (×0.75 unwashed, ×0.5 ungutted), shown as "Ingredient quality". Sell-back is 40% × quality.
- `IngredientStack` has no `t` or `s`; stacks merge by id, quality and preservation. The 10-minute merge window is gone from `InventoryService` and the expedition bag.
- Preservation stays as a flavour technique only (`Cook.PRESERVE_FLAVOR`, same costs). The Smoker description and the Pantry panel text describe the flavour change.
- `DebugGive(id, qty, quality)`: no freshness argument.
- **Migration v4** (`Migrations.CURRENT = 4`) strips `t` and `s` from pantry and expedition-bag stacks and refunds 500 g (Icebox) / 450 g (Cellar) once to saves that bought them.

**Checks:** all 6 test files pass; the touched files type-check with no new errors. **Not tested in Studio.** Worth checking: the Serve button, the Pantry panel's shorter rows, and loading an old save (gold refund; old stacks that differed only by storage or harvest time stay separate, and new items merge into the first matching one).
