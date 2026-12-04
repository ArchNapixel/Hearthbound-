# Hearthbound: Progress Report (handoff)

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
| `Data/Ingredients.luau` | 39 ingredients:<br>• pinch staples: salt, sugar, vinegar, pepper, oil, butter, milk<br>• free water<br>• pantry staples: flour, egg<br>• farmer's cart: onion, carrot, potato, apple, whole rabbit<br>• Meadow (T1): thyme, wild garlic, bramble berry, rabbit loin/leg, apple wood, slime gel<br>• Whisperwood (T2): chanterelle, honey, oak wood, deer, venison loin/shank<br>• Riverbend (T2): trout, crayfish, watercress, river crab<br>• Old Grove (T3): truffle, golden boar, boar chop/belly, lake eel, moonleaf, ironbark wood<br>Fields include flavor vector, moisture, toughness, protein, wash/gut needs, half-life, thickness, cook model (Temp or Dose), doneness thresholds, burn rate, smoke point, butchering yields and market price. |
| `Data/Dishes.luau` | **26** hidden archetypes: T1 ×10, T2 ×11, T3 ×5. Each has components (category or ingredient, method, doneness, crust, tender), a flavor target, serving temperature, garnish, base price, a rustic name and 3 hints each. |
| `Data/Stations.luau` | Pan1 and Pot1 (starter), plus Pan2, Oven, Fryer and Smoker (unlocked by upgrades), with heat constants and tavern slot positions. |
| `Data/Upgrades.luau` | 8 upgrades: oven, second stove, fryer, icebox, cellar, smoker, and two seating upgrades. They have costs and reputation gates, but there is **no way to buy them yet**. |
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
| `Services/InventoryService.luau` | Pantry stacks (stacks harvested within 10 minutes merge, keeping the older timestamp; cap 120), pinches, dishes (cap 60), and freshness calculated from timestamps. Handles `PantryStore` (Pantry/Icebox/Cellar, with a rebased timestamp) and `PantryPreserve` (Salted/Pickled/Dried/Smoked, with costs). |
| `Services/MarketService.luau` | Prompts on the 4 stalls and the sell stall. Buys staples at ★★★ and cart items at ★★, sells dishes at their value, and sells raw ingredients back at 40% × quality × freshness. Checks the player is within 90 studs. |
| `Services/KitchenService.luau` | The authoritative kitchen (section 5). Also drives station visuals at 2 Hz: glow colour by temperature, food parts that darken as they brown, smoke and steam emitters, and a sizzle loop pitched by temperature when an id is configured. |
| `Services/RecipeService.luau` | `Record()` (discovery, mastery, personal best, journal notes, near-miss hint unlocks), `RevealHint()`, the Library prompt plus `LibraryRead`, and `ScrapRead`. |

### Client (`src/client`)

| File | What it is |
|---|---|
| `init.client.luau` | Same Init/Start bootstrap for `Controllers/*`. |
| `UI/Make.luau` | Theme and helpers: frame, text, button (Selectable, so gamepads can use it), list, grid, bar, stars, clear. |
| `Controllers/StateController.luau` | Mirror of the replicated slices, with `On(key, fn)`. |
| `Controllers/UIController.luau` | ScreenGui with UIScale (1920×1080 reference, minimum 0.42 for phones); HUD with gold, reputation and menu buttons; toasts; a one-panel-at-a-time manager; Escape or gamepad B closes. `Window()` is the standard window helper. |
| `Controllers/InventoryController.luau` | Market panel (Buy/Sell tabs) and Pantry panel (storage and preservation, freshness bars computed with the server clock). |
| `Controllers/KitchenController.luau` | Kitchen UI with three columns:<br>• Pantry: tap to take an item.<br>• Counter: cards updated in place, plus an action panel.<br>• Stations: temperature, a heat slider with drag and −/+ buttons, fat/fill/wood buttons, and content chips.<br>Also the plate tray, a 3×3 plating overlay, and a cutting rhythm overlay (a shrinking ring; CHOP button, Space, gamepad A or R2). |
| `Controllers/GradeController.luau` | Grade reveal: animated stamp, discovery or personal-best banner, 6-part score bars, value, hint or new clue, mastery line. |
| `Controllers/JournalController.luau` | Journal (J key or HUD button): discovered dishes with best grade, mastery and notes; undiscovered dishes show as `???` with collected clues. Also the Old Library panel. |

### Other files

| File | What it is |
|---|---|
| `tests/cook.test.luau` | Cooking math checks:<br>• Seared rabbit is discovered after about 62 s, grade B (~80).<br>• Root stew at a simmer is discovered after about 186 s, grade B.<br>• A cold pan makes meat stick; garlic burns in about 40 s.<br>• Taste text is correct.<br>• Cut consistency is unaffected by latency.<br>• Freshness rebasing doesn't refresh food retroactively. |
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
4. Season by the pinch, taste, add to the plate tray, place on the 3×3 grid, serve.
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

There is no recipe list. A plate is matched against all 26 archetypes:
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
- **Grading weights:** quality and freshness 20, doneness 25 (× cut consistency), flavor 25 (RMS similarity), texture 10, serving temperature 10 (asymmetric: too cold is penalised more), plating 10 (spread, centring, garnish last).
- **Letters:** S ≥ 92, A ≥ 82, B ≥ 68, C ≥ 52, D ≥ 36. **Value:** base price × grade multiplier (S 1.6 … F 0.35).
- **Matching:** greedy identity × method similarity (Sear≈Saute 0.6, Boil≈Simmer 0.7, Roast≈Bake 0.9), with −0.12 per unwanted extra component. Score = 0.6 structure + 0.25 flavor + 0.15 doneness.
  - **Discovered:** score ≥ 0.72 and structure ≥ 0.85.
  - **Rustic:** score ≥ 0.4.
- **Cut rhythm:** scored from the intervals between taps as the server received them, with 40 ms of jitter forgiven. Taps faster than 80 ms are ignored. The session times out after taps × beat + 4 s.

## 6. Known gaps, limits and risks in what exists

1. **Nothing has run in Studio.** Runtime errors are likely somewhere: UI layout, prompt placement, the WedgePart roof orientation, the ProfileStore path. The first job is to fix whatever the user reports.
2. **Only 4 dishes can be cooked today** with Market goods and the starter Pan and Pot: Seared Rabbit Loin, Hearty Root Stew, Sunny Fried Egg, and Rabbit & Root Stew.
   - Herb Potatoes, Garlic Rabbit, Bramble Compote and Meadow Salad need Meadow forage (P4).
   - Oven, fryer and smoker dishes need upgrades that can't be bought until P6.
   - A Herb garnish isn't available yet either. It's needed only for the full plating score, not for discovery.
3. **Tavern upgrades can't be bought.** No Ledger/TavernService exists, so the Oven, Fryer, Smoker, Second Stove, Icebox and Cellar can't be reached in play. Wood has no source either, so smoking and "Smoked" preservation can't be tested.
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
   - Plating is a 3×3 placement with a garnish-last rule.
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
