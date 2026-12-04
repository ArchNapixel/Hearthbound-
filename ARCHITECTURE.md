# Hearthbound — Architecture

3D fantasy tavern + adventurer-expedition game. Rojo 7.4.4 · Wally · Luau (`--!strict`) · ProfileStore.

## Toolchain

| Tool | Purpose | Command |
|---|---|---|
| Rokit | pins tool versions (`rokit.toml`) | `rokit install` |
| Rojo 7.4.4 | sync to Studio / build | `rojo serve`, `rojo build -o Hearthbound.rbxl` |
| Wally | packages (`wally.toml`) | `wally install` (creates `ServerPackages/`) |
| luau-lsp | type-check | `rojo sourcemap -o sourcemap.json` then `luau-lsp analyze --defs=<roblox defs> --sourcemap=sourcemap.json src` |
| luau | pure-logic tests | `luau tests/cook.test.luau`, `tests/adv.test.luau`, `tests/migration.test.luau` |

## Folder tree

```
default.project.json        Rojo tree (ServerPackages mapped into ServerScriptService)
wally.toml / rokit.toml
tests/*.test.luau            runnable checks: cooking math, adventurer math, profile migrations (no Studio needed)
src/
  shared/                    -> ReplicatedStorage.Shared
    Types.luau               typed schemas (Ingredient, Dish, Adventurer, Gear, PartyExpedition, PlayerProfile)
    Net.luau                 remote contract + guarded wrappers (rate limit, arg validation)
    Config.luau              tuning knobs
    Cooking/Cook.luau        PURE simulation: heat, doneness, flavor, taste, matching, grading
    Expedition/Adv.luau      PURE adventurer math: stats, derived, XP curves, perks, gather rolls, recruits, gear rolls
    Data/                    all content, data-only
      Ingredients.luau  Dishes.luau  Stations.luau  Upgrades.luau  Library.luau  WorldLayout.luau
      Assets.luau (name -> asset id registry: Food per ingredient x cut, Stations, Props, Nature, Monsters, Sounds, Icons)
      Classes.luau  Traits.luau  Perks.luau  Gear.luau  Zones.luau  LootTables.luau  Names.luau
      (later: Monsters P5, Customers P6)
  server/                    -> ServerScriptService.Server
    init.server.luau         bootstrap: require Services/*, Init() all, then Start() all
    Data/Migrations.luau     PURE profile migrations (v1 -> v2: stack uids, dish platedAt/servedTemp)
    World/                   Part-based greybox generators (read WorldLayout/Zones only)
      AssetLoader.luau  preloads registry art; Get/Place/Fit/Move/Tint/Fade; greybox fallback when an id is 0
      Greybox.luau  HubBuilder.luau  TavernBuilder.luau  ValeBuilder.luau
    Services/
      DataService            ProfileStore sessions, migrations, State replication, gold
      WorldService           builds the map, base lighting
      PlotService            6 plots, claim/release, tavern (re)build, InOwnPlot check
      InventoryService       pantry stacks, freshness, storage moves, preservation, pinches, dishes
      MarketService          staples + farmer's cart, sell-back
      KitchenService         authoritative cooking sim, station visuals, kitchen intents
      RecipeService          discovery, journal, hints, mastery, Library, recipe scraps
      GuildService           recruit board, hiring, roster/party, stats, perks, equipment, Quartermaster, bench upkeep, Blacksmith stub prompt
      ExpeditionService      dispatch, pawns, gathering FSM + cached pathfinding, needs/rations, recall, loot deposit, Waygate/Vale teleports
      DebugService           Studio-only debug remotes
  client/                    -> StarterPlayerScripts.Client
    init.client.luau         bootstrap: same Init/Start lifecycle for controllers
    UI/Make.luau             UI helpers + theme (1920x1080 reference, touch-sized)
    Controllers/
      StateController        mirror of replicated profile slices
      UIController           root gui + UIScale, HUD, toasts, panel manager, windows
      InventoryController    Market + Pantry panels
      KitchenController      kitchen UI, cutting rhythm overlay, plating overlay
      GradeController        grade reveal stamp + breakdown
      JournalController      Recipe Journal (J) + Old Library panel
      GuildController        Guild panel (recruits, Quartermaster) + Party panel (P)
      ExpeditionController   Waygate expedition panel + HUD party status
      ZoneLightingController per-zone lighting/fog in the Vale
      DebugController        Studio-only debug panel (F8)
```

Planned services/controllers (later phases): CombatService + MapController (P5), TavernService/CustomerAI (P6), PvPService (P7), OfflineService (P8), BlacksmithService (P9).

## Rules every module follows

- **Server-authoritative.** Clients send intents only (`Net.Send`). Every C2S remote is declared in `Net.Contract` with a rate (token bucket, burst 2×) and argument types; NaN/inf, long strings and nested tables are rejected before a handler runs. Handlers re-validate ownership, location (`PlotService.InOwnPlot`, market/library range) and resources.
- **Content is data.** Adding an ingredient, dish, station, upgrade or book = editing `src/shared/Data/*`. No code changes.
- **Timestamps, not ticks.** Freshness = `0.5^(effectiveHours / halfLife)` from the harvest time. Storage and preservation changes *rebase* the timestamp, so they only slow future decay.
- **No god-scripts.** Services own their data; others call their public functions.

## Schemas

See `src/shared/Types.luau` for the authoritative definitions:
`IngredientDef`, `DishArchetype` (+ `DishComponentReq`), `StationDef`, `IngredientStack`, `DishItem`, `JournalEntry`, `Adventurer`, `Gear`, `PartyExpedition`, `CustomerDef`, `PlayerProfile` (version 1).
Profile migrations live in `src/server/Data/Migrations.luau` (`Steps[n]` upgrades v(n-1) to vn; current version 2). `DataService` runs `Reconcile()` then the migrations.

## Remote contract (implemented)

| Remote | Dir | Args | Rate/s |
|---|---|---|---|
| State | S→C | key, value | – |
| Notify | S→C | text, tone | – |
| OpenPanel | S→C | panel, ...args | – |
| KitchenOpen / KitchenState | S→C | open / snapshot (4 Hz) | – |
| CutBeat | S→C | compId, style, beat, taps | – |
| GradeReveal | S→C | result | – |
| MarketBuy | C→S | ingredientId, units | 6 |
| MarketSellDish | C→S | dishUid | 6 |
| MarketSellIngredient | C→S | stackUid, count | 6 |
| PantryStore | C→S | stackUid, storage | 4 |
| PantryPreserve | C→S | stackUid, kind | 4 |
| KitchenClose | C→S | – | 4 |
| KitchenTake | C→S | stackUid | 6 |
| KitchenWash / Gut / Butcher / Grind / Discard | C→S | compId | 4 |
| KitchenCutStart | C→S | compId, style | 4 |
| KitchenCutTap | C→S | – (server timestamps receipt) | 12 |
| KitchenMove | C→S | compId, stationId \| "Counter" | 6 |
| KitchenKnob | C→S | stationId, 0..1 | 10 |
| KitchenFat / KitchenFill / KitchenWood | C→S | stationId, itemId | 4 |
| KitchenSeason | C→S | stationId \| compId, seasoningId | 8 |
| KitchenTaste | C→S fn | stationId \| compId → text | 2 |
| KitchenPlate | C→S | entries[], positions[], garnishId? | 2 |
| LibraryRead | C→S | bookId | 2 |
| ScrapRead | C→S | – | 2 |
| ExpeditionState | S→C | live party summary or false (~1 Hz) | – |
| GuildHire | C→S | board slot 1..4 | 2 |
| GuildDismiss | C→S | adventurerId | 2 |
| GuildBuyGear | C→S | gearId | 4 |
| PartySet | C→S | adventurerId, inParty | 4 |
| SpendStat | C→S | adventurerId, stat, points | 8 |
| ChoosePerk | C→S | adventurerId, perkId | 2 |
| Equip | C→S | adventurerId, gearUid, slot | 6 |
| Unequip | C→S | adventurerId, slot | 6 |
| Dispatch | C→S | zoneId, focus, rationDishUids[] | 1 |
| Recall | C→S | – | 1 |
| DebugGold / DebugGive / DebugUnlockAll / DebugJournal / DebugReset / DebugRecruits / DebugAdvXP | C→S | Studio only (rejected elsewhere) | 1–8 |

Planned (added with their phase): `MapCommand {move|gather|focus|stance|retreat|recall}`, `UseReturnScroll`, `MapState` S→C (P5); `MenuSet`, `PriceSet`, `BuyUpgrade`, `ServeDish`, `TavernState` S→C (P6); `LootPack` (P7); `ExpeditionReport` S→C (P8); `CraftGear` (P9).

## Cooking math (src/shared/Cooking/Cook.luau)

- **Vessel heat:** first-order lag toward the knob setpoint, `T += (set − T)(1 − e^(−dt/τ))`. Water is clamped at 100 °C; surplus burner power evaporates it, which concentrates broth flavor.
- **Food heat:** a two-node lumped model. The surface approaches the medium temperature at a contact rate (pan > fryer > water > oven air). The core approaches the surface at `KCORE / thickness²`, because diffusion time grows with the square of thickness. Cutting smaller cooks faster.
- **Moisture plateau:** a wet surface is pinned at about 100 °C until its water evaporates. That is why a sear only browns after the steam stops.
- **Doneness:** for proteins it follows the maximum core temperature reached, which is irreversible. For plants it follows thermal dose (degree-seconds above 70 °C), so they soften over time. Carryover happens because the core keeps chasing a cooling surface after the food comes off the heat.
- **Browning:** the rate is proportional to (surface − 140 °C) × the ingredient's burn rate. It is golden around 0.5, deep at 1.0, and burnt at 1.35. Garlic and honey burn fast.
- **Faults:** cold or dry pan sticking, fat past its smoke point (acrid), frying below 160 °C (oil soak), and over-temperature proteins drying out. Volatile aromatics and acids fade above 80 °C, so acid goes in at the end.
- **Taste:** the mass-weighted mean flavor vector is compared to the closest archetype. The largest sensitivity-weighted gap maps to vague phrases.
- **Matching:** greedy assignment of plated components to required components, scoring identity × method similarity. Overall match = 0.6 structure + 0.25 flavor + 0.15 doneness. A match of ≥ 0.72 with structure ≥ 0.85 discovers the dish; ≥ 0.4 gives a rustic variant plus a hint.
- **Grade:** quality and freshness 20%, doneness 25% (× cut consistency), flavor 25%, texture 10%, serving temperature 10%, plating 10%. Letter thresholds are S ≥ 92, A ≥ 82, B ≥ 68, C ≥ 52, D ≥ 36.
- **Cut rhythm:** the score is based on the intervals between taps received by the server (40 ms of jitter is forgiven). Constant latency cancels out, and client timestamps are never trusted.

## Asset pipeline

- `src/shared/Data/Assets.luau` maps dotted names to ids: `Food.<ingredient>.<cut>`, `Stations.<kind>`, `Props.*`, `Nature.*`, `Monsters.*`, `Sounds.*`, `Icons.*`. An entry is a Model asset id (loaded with `InsertService:LoadAsset`) or `{ id, kind = "Mesh", texture? }` (built with `AssetService:CreateMeshPartAsync`). 0 means none.
- `AssetLoader.Preload` runs once in `WorldService.Init`. It loads all non-zero ids in parallel (15 s timeout), anchors them, and keeps templates. Failures fall back to greybox with a warning. `Get`/`Place` never yield.
- Builders call `Greybox.asset(parent, name, cf, size, fallback)`. The art is uniformly scaled to fit the greybox box and centred on it; otherwise the fallback builds the greybox.
- **Stations:** the root Part (prompt host, `Station` attribute) always exists. With art, it turns invisible and the art sits inside it. A `Glow` BasePart inside the art becomes the heat plate; otherwise the greybox plate is added.
- **Food:** `Food.<ing>.<cut>`, else `Food.<ing>.Whole`, else a block. The size scales with the cut. Browning is applied with `AssetLoader.Tint` from each part's original colour (SurfaceAppearance.Color for textured meshes).
- **Gathering nodes:** the whole node art fades (`AssetLoader.Fade`) while the node regrows.
- **Not routed (still plain parts):** ground, roads, the town square, water, plot lots and fences, seats, the waygate/arrival portal planes, and invisible anchors.

## Defaults chosen (instead of blocking questions)

1. **Art and sounds:** every id in `Data/Assets.luau` ships as 0, so the game runs as pure greybox and plays no audio. Adding an id swaps in the art (or sound) with no code changes; see "Asset pipeline" below.
2. **Farmer's cart:** the Market also sells onion, carrot, potato, apple and whole rabbit at ★★ quality. This makes cooking testable before expeditions exist (P4); foraged goods will be better.
3. **Fats, salt, sugar, vinegar, pepper and milk** are pinch resources (bought by the unit, used by the pinch) rather than pantry items. Butter's role in recipes is expressed through the flavor target ("a little lean"), not as a required component.
4. **The pot's liquid counts as a plated component** (category `Liquid` or `Dairy`), which is how stews and soups are matched.
5. **Leaving the server:** untouched raw items on the counter return to the pantry. Anything cut, seasoned or heated is lost.
6. **Max players:** set it to 6 in Game Settings → Places (it can't be set from Rojo).

## Phase status

| Phase | Status |
|---|---|
| P1 Hub greybox, plot claiming, ProfileStore | Verified in Studio |
| P2 Ingredients, cutting, stove, pot, grading, dishes | Verified in Studio (26 archetypes; Meadow/Whisperwood/Riverbend dishes become cookable with P4 loot) |
| P3 Discovery, Journal, taste feedback, Library | Verified in Studio |
| P4 Guild, adventurers, Thornwood Vale, gathering AI | Built, needs Studio test |
| P5–P10 | Not started |

Already in place for later phases: oven, fryer and smoker simulation (they unlock with the P6 upgrades), preservation, mastery tracking, and the sizzle/steam/smoke/browning visuals.
