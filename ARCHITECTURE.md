# Hearthbound — Architecture

3D fantasy tavern + adventurer-expedition game. Rojo 7.4.4 · Wally · Luau (`--!strict`) · ProfileStore.

## Toolchain

| Tool | Purpose | Command |
|---|---|---|
| Rokit | pins tool versions (`rokit.toml`) | `rokit install` |
| Rojo 7.4.4 | sync to Studio / build | `rojo serve`, `rojo build -o Hearthbound.rbxl` |
| Wally | packages (`wally.toml`) | `wally install` (creates `ServerPackages/`) |
| luau-lsp | type-check | `rojo sourcemap -o sourcemap.json` then `luau-lsp analyze --defs=<roblox defs> --sourcemap=sourcemap.json src` |
| luau | pure-logic tests | `luau tests/cook.test.luau`, `tests/adv.test.luau`, `tests/combat.test.luau`, `tests/migration.test.luau` |

## Folder tree

```
default.project.json        Rojo tree (ServerPackages mapped into ServerScriptService)
wally.toml / rokit.toml
tests/*.test.luau            runnable checks: cooking, adventurer and combat math, Lost Pack split, water-avoiding routes, tavern-day math, profile migrations (no Studio needed)
src/
  shared/                    -> ReplicatedStorage.Shared
    Types.luau               typed schemas (Ingredient, Dish, Adventurer, Gear, PartyExpedition, PlayerProfile)
    Net.luau                 remote contract + guarded wrappers (rate limit, arg validation)
    Config.luau              tuning knobs
    Cooking/Cook.luau        PURE simulation: heat, doneness, flavor, taste, matching, grading
    Expedition/Adv.luau      PURE adventurer math: stats, derived, XP curves, perks, gather rolls, recruits, gear rolls
    Expedition/Combat.luau   PURE combat math: attack rolls (dodge, crit, armor), stances/flee, Lost Pack split, injury timers, drops
    Expedition/Route.luau    PURE routing: chases and flights detour over the bridge / around the lake shore
    Tavern/Tavern.luau       PURE tavern-day math: day clock, plate cooling, ordering, satisfaction, payment, reputation, requests
    Data/                    all content, data-only
      Ingredients.luau  Dishes.luau  Stations.luau  Upgrades.luau  Library.luau  WorldLayout.luau
      Assets.luau (name -> asset id registry: Food per ingredient x cut, Stations, Props, Nature, Monsters, Sounds, Icons)
      Classes.luau  Traits.luau  Perks.luau  Gear.luau  Zones.luau  LootTables.luau  Names.luau
      Monsters.luau (P5: stats, aggro, leash, attack interval, drops, material names)  Consumables.luau (Return Scroll, Recipe Scrap)
      Customers.luau (P6: archetypes, reputation tiers, request wording, reaction lines)
  server/                    -> ServerScriptService.Server
    init.server.luau         bootstrap: require Services/*, Init() all, then Start() all
    Data/Migrations.luau     PURE profile migrations (v2: stack uids, dish platedAt/servedTemp; v3: reset lastPaidDay for tavern-day wages; v4: strip stack t/s, refund Icebox/Cellar)
    World/                   Part-based greybox generators (read WorldLayout/Zones only)
      AssetLoader.luau  preloads registry art; Get/Place/Fit/Move/Tint/Fade; greybox fallback when an id is 0
      Greybox.luau  HubBuilder.luau  TavernBuilder.luau  ValeBuilder.luau
    Services/
      DataService            ProfileStore sessions, migrations, State replication, gold
      WorldService           builds the map, base lighting
      PlotService            6 plots, claim/release, tavern (re)build, InOwnPlot check
      InventoryService       pantry stacks, preservation (flavour), pinches, dishes
      MarketService          staples + farmer's cart, sell-back
      KitchenService         authoritative cooking sim, station visuals, kitchen intents
      RecipeService          discovery, journal, hints, mastery, Library, recipe scraps
      GuildService           recruit board, hiring, roster/party, stats, perks, equipment, Quartermaster, bench upkeep, Blacksmith stub prompt
      ExpeditionService      dispatch, pawns (4 Hz sim + Field snapshots), gathering/combat FSM, cached pathfinding, needs/rations,
                             map commands, revive/knockout/wipe, scouting, Return Scroll, combat-log linger, loot deposit, teleports
      TavernService          tavern day clock (prep/open), customers (4 Hz, Diners snapshot), serving, menu/prices, upgrades, wages at closing
      MonsterService         monsters (spawn near parties, aggro/leash AI, damage), Lost Packs, client model templates (FieldModels)
      DebugService           Studio-only debug remotes
  client/                    -> StarterPlayerScripts.Client
    init.client.luau         bootstrap: same Init/Start lifecycle for controllers
    UI/Make.luau             UI helpers + theme (1920x1080 reference, touch-sized)
    Controllers/
      StateController        mirror of replicated profile slices
      UIController           root gui + UIScale, HUD, toasts, panel manager, windows
      InventoryController    Market + Pantry panels
      KitchenController      kitchen UI, cutting rhythm overlay, serving tray
      GradeController        grade reveal stamp + breakdown
      JournalController      Recipe Journal (J) + Old Library panel
      GuildController        Guild panel (recruits, Quartermaster) + Party panel (P)
      ExpeditionController   Waygate expedition panel + HUD party status
      FieldController        renders pawns + monsters (Field) and tavern customers (Diners) from snapshots (interpolated), hit flashes, damage numbers
      MapController          Overview Map (M / Scrying Table): fog, markers, commands, live loot panel
      ZoneLightingController per-zone lighting/fog in the Vale
      TavernController       HUD day line, Menu Board panel, Pass panel (live plate temperatures), Ledger panel
      DebugController        Studio-only debug panel (F8)
```

Planned services/controllers (later phases): PvPService (P7), OfflineService (P8), BlacksmithService (P9).

## Rules every module follows

- **Server-authoritative.** Clients send intents only (`Net.Send`). Every C2S remote is declared in `Net.Contract` with a rate (token bucket, burst 2×) and argument types; NaN/inf, long strings and nested tables are rejected before a handler runs. Handlers re-validate ownership, location (`PlotService.InOwnPlot`, market/library range) and resources.
- **Content is data.** Adding an ingredient, dish, station, upgrade or book = editing `src/shared/Data/*`. No code changes.
- **Timestamps, not ticks.** Time-based state (plate cooling, injury recovery) is computed from stored timestamps, never ticked. Ingredients don't decay.
- **No god-scripts.** Services own their data; others call their public functions.

## Schemas

See `src/shared/Types.luau` for the authoritative definitions:
`IngredientDef`, `DishArchetype` (+ `DishComponentReq`), `StationDef`, `IngredientStack`, `DishItem`, `JournalEntry`, `Adventurer`, `Gear`, `PartyExpedition`, `CustomerDef`, `TavernData`, `DaySummary`, `PlayerProfile`.
Profile migrations live in `src/server/Data/Migrations.luau` (`Steps[n]` upgrades v(n-1) to vn; current version 4). `DataService` runs `Reconcile()` then the migrations.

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
| KitchenPlate | C→S | entries[] (serve: up to 6 counter items or vessels) | 2 |
| LibraryRead | C→S | bookId | 2 |
| ScrapRead | C→S | – | 2 |
| ExpeditionState | S→C | live party summary or false (~1 Hz): members (HP, state), bag, materials, log, stance, scrolls, monsters/packs within Perception, waypoint | – |
| Field | S→C (all) | 4 Hz snapshot: pawns `{k,o,n,c,x,z,s,hp,mh}`, monsters `{k,kind,x,z,hp,mh}`, hits `{k,d,c,m}` | – |
| Diners | S→C (all) | 4 Hz: tavern customers `{k,c,n,x,y,z,s}` (s = speech bubble) | – |
| TavernState | S→C | ~1 Hz to the owner: day, phase, seconds left, hasPlot, seats, diners, orders `{k,who,dish?,request?,price,left,patience}`, tier | – |
| MenuSet | C→S | dishIds[] (prep only, discovered, ≤ 6) | 2 |
| PriceSet | C→S | dishId, price (prep only, 1..4× base) | 8 |
| ServeDish | C→S | customerKey, dishUid | 4 |
| BuyUpgrade | C→S | upgradeId (reputation gate + gold) | 1 |
| GuildHire | C→S | board slot 1..4 | 2 |
| GuildDismiss | C→S | adventurerId | 2 |
| GuildBuyGear | C→S | gearId or consumableId (Return Scroll) | 4 |
| PartySet | C→S | adventurerId, inParty | 4 |
| SpendStat | C→S | adventurerId, stat, points | 8 |
| ChoosePerk | C→S | adventurerId, perkId | 2 |
| Equip | C→S | adventurerId, gearUid, slot | 6 |
| Unequip | C→S | adventurerId, slot | 6 |
| TreatInjury | C→S | adventurerId, restorative dishUid | 2 |
| Dispatch | C→S | zoneId, focus, rationDishUids[] | 1 |
| Recall | C→S | – | 1 |
| MapCommand | C→S | kind ("move" x z · "gather" nodeId · "focus" · "stance" · "retreat" · "recall"), text?, x?, z? | 4 |
| UseReturnScroll | C→S | – | 1 |
| DebugGold / DebugGive / DebugUnlockAll / DebugJournal / DebugReset / DebugRecruits / DebugAdvXP / DebugMonster / DebugPartyHp / DebugInjure / DebugConsumable / DebugDay / DebugCustomer / DebugReputation | C→S | Studio only (rejected elsewhere) | 1–8 |

Planned (added with their phase): `LootPack` (P7); `ExpeditionReport` S→C (P8); `CraftGear` (P9).

## Cooking math (src/shared/Cooking/Cook.luau)

- **Vessel heat:** first-order lag toward the knob setpoint, `T += (set − T)(1 − e^(−dt/τ))`. Water is clamped at 100 °C; surplus burner power evaporates it, which concentrates broth flavor.
- **Food heat:** a two-node lumped model. The surface approaches the medium temperature at a contact rate (pan > fryer > water > oven air). The core approaches the surface at `KCORE / thickness²`, because diffusion time grows with the square of thickness. Cutting smaller cooks faster.
- **Moisture plateau:** a wet surface is pinned at about 100 °C until its water evaporates. That is why a sear only browns after the steam stops.
- **Doneness:** for proteins it follows the maximum core temperature reached, which is irreversible. For plants it follows thermal dose (degree-seconds above 70 °C), so they soften over time. Carryover happens because the core keeps chasing a cooling surface after the food comes off the heat.
- **Browning:** the rate is proportional to (surface − 140 °C) × the ingredient's burn rate. It is golden around 0.5, deep at 1.0, and burnt at 1.35. Garlic and honey burn fast.
- **Faults:** cold or dry pan sticking, fat past its smoke point (acrid), frying below 160 °C (oil soak), and over-temperature proteins drying out. Volatile aromatics and acids fade above 80 °C, so acid goes in at the end.
- **Taste:** the mass-weighted mean flavor vector is compared to the closest archetype. The largest sensitivity-weighted gap maps to vague phrases.
- **Matching:** greedy assignment of served components to required components, scoring identity × method similarity. Overall match = 0.6 structure + 0.25 flavor + 0.15 doneness. A match of ≥ 0.72 with structure ≥ 0.85 discovers the dish; ≥ 0.4 gives a rustic variant plus a hint.
- **Grade:** ingredient quality 20%, doneness 30% (× cut consistency), flavor 30%, texture 10%, serving temperature 10%. Every component the dish doesn't call for is an extra (−0.12 structure), raw herbs included. Letter thresholds are S ≥ 92, A ≥ 82, B ≥ 68, C ≥ 52, D ≥ 36.
- **Cut rhythm:** the score is based on the intervals between taps received by the server (40 ms of jitter is forgiven). Constant latency cancels out, and client timestamps are never trusted.

## Combat (P5, src/shared/Expedition/Combat.luau)

- **Attack roll:** the defender's dodge (AGI) is rolled first; then crit (×1.75); damage = attack × U(0.85, 1.15) × 50 / (50 + DEF), at least 1. Adventurers attack every 1.6 s / (1 + 1% AGI) (≥ 0.8 s); monsters use their own interval.
- **Stances:** Aggressive hunts monsters within min(Perception, 45) studs; Defensive fights back and helps allies being hit within 35 studs; Evasive never fights and runs when hit. Flee thresholds (HP fraction): Aggressive 10%, Defensive 25%, + the trait `flee` mod (Coward +30%, and Cowards never start fights).
- **Downed → knocked out:** at 0 HP an adventurer bleeds out for 30 s. The nearest free ally walks over and channels 5 s (any hit on the reviver restarts it) to revive at 30% HP. Bleeding out = knocked out: `injuredUntil = now + 10 min`, the pawn leaves the field. Injured adventurers can't be dispatched; benching rescales the remaining time ×1/1.5, and a restorative dish (soups/stews, `Dishes.restorative`) cuts it by 10–60% by grade.
- **Wipe:** when nobody is left standing, 30% of the bag's item count (largest-remainder split) drops as a Lost Pack for 5 minutes; any party that sees it loots it. The party comes home injured with the rest.
- **Drops:** each monster drop is rolled independently: ingredients into the bag (weight-capped), materials into `exp.materials`, recipe scraps straight into `profile.consumables`.
- **Combat-log rule:** `exp.lastCombatAt` is set on every hit given or taken. If the owner leaves within 30 s of it, the party stays in the world (still simulated, still vulnerable) for 30 s, and `DataService.Hold` keeps the profile loaded until it deposits. P7 (PvP) and P8 (offline) build on this: a PvP-flagged party should linger the same way, and the offline simulation should start only after the linger ends.

## Field networking (P5)

Pawns and monsters are plain server tables simulated at 4 Hz (`ExpeditionService` loop, which also drives `MonsterService.Tick`). Each tick one `Field` snapshot goes to every client; `FieldController` clones `ReplicatedStorage.FieldModels.<Pawn|monsterId>` and interpolates each entity from its drawn position to the new one over 0.25 s. There are no server-side pawn or monster Instances, so nothing writes a CFrame per frame.

## Tavern day (P6, src/shared/Tavern/Tavern.luau)

- **Day clock:** 4 min prep (menu and prices can change), then 8 min open. Each player's clock (`profile.tavern.clock`) advances only while they are online. At closing: wages (`GuildService.PayWages`), `tavern.last` = today's books, day + 1.
- **Plate cooling:** Newton cooling from `servedTemp` at `platedAt`, τ = 480 s, computed from timestamps. Customers score it with the shared `Cook.tempScore`.
- **Ordering:** weighted pick by appeal = cosine flavor match × tier weight × expected grade × price score, only offers within the rolled budget. Some archetypes instead ask for an undiscovered dish in vague words (a Journal clue); any dish sharing its strongest flavor and the named category fulfils it.
- **Satisfaction:** quality 40%, flavor preference 20%, temperature 15%, wait 10%, price 15%, + 0.25 for a fulfilled request. Price costs nothing up to 1.0× fair value and reaches 0 at 1.6×.
- **Payment and reputation:** below 0.3 satisfaction they pay half; tips start above 0.6 (doubled for a fulfilled request). Reputation moves by (sat − 0.55) × 8 × archetype weight (critic × 6), minus 1 per 10% above 1.3× fair value; a walkout costs 2 × weight.
- **Customers** are server tables like pawns: Enter → order → Wait (patience) → Eat (15 s) → Leave. They walk door → front aisle → the gap beside their table column → behind their chair (`TavernBuilder.tableAt` is the shared grid) and leave the way they came. Closing time sends waiting customers home without penalty.

## Asset pipeline

- `src/shared/Data/Assets.luau` maps dotted names to ids: `Food.<ingredient>.<cut>`, `Stations.<kind>`, `Props.*`, `Nature.*`, `Monsters.*`, `Sounds.*`, `Icons.*`. An entry is a Model asset id (loaded with `InsertService:LoadAsset`) or `{ id, kind = "Mesh", texture? }` (built with `AssetService:CreateMeshPartAsync`). 0 means none.
- `AssetLoader.Preload` runs once in `WorldService.Init`. It loads all non-zero ids in parallel (15 s timeout), anchors them, and keeps templates. Failures fall back to greybox with a warning. `Get`/`Place` never yield.
- Builders call `Greybox.asset(parent, name, cf, size, fallback)`. The art is uniformly scaled to fit the greybox box and centred on it; otherwise the fallback builds the greybox.
- **Stations:** the root Part (prompt host, `Station` attribute) always exists. With art, it turns invisible and the art sits inside it. A `Glow` BasePart inside the art becomes the heat plate; otherwise the greybox plate is added.
- **Food:** `Food.<ing>.<cut>`, else `Food.<ing>.Whole`, else a block. The size scales with the cut. Browning is applied with `AssetLoader.Tint` from each part's original colour (SurfaceAppearance.Color for textured meshes).
- **Gathering nodes:** the whole node art fades (`AssetLoader.Fade`) while the node regrows.
- **Pawns and monsters:** `Props.Pawn` and `Monsters.*` become `ReplicatedStorage.FieldModels` templates (pivot at the bottom centre, non-colliding, with an AnimationController + Animator added when missing). A part named `Body` in the pawn is tinted with the class colour. `Props.LostPack` is the Lost Pack.
- **Not routed (still plain parts):** ground, roads, the town square, water, plot lots and fences, seats, the waygate/arrival portal planes, and invisible anchors.

## Defaults chosen (instead of blocking questions)

1. **Art and sounds:** every id in `Data/Assets.luau` ships as 0, so the game runs as pure greybox and plays no audio. Adding an id swaps in the art (or sound) with no code changes; see "Asset pipeline" below.
2. **Farmer's cart:** the Market also sells onion, carrot, potato, apple and whole rabbit at ★★ quality. This makes cooking testable before expeditions exist (P4); foraged goods will be better.
3. **Fats, salt, sugar, vinegar, pepper and milk** are pinch resources (bought by the unit, used by the pinch) rather than pantry items. Butter's role in recipes is expressed through the flavor target ("a little lean"), not as a required component.
4. **The pot's liquid counts as a served component** (category `Liquid` or `Dairy`), which is how stews and soups are matched.
5. **Leaving the server:** untouched raw items on the counter return to the pantry. Anything cut, seasoned or heated is lost.
6. **Max players:** set it to 6 in Game Settings → Places (it can't be set from Rojo).

## Phase status

| Phase | Status |
|---|---|
| P1 Hub greybox, plot claiming, ProfileStore | Verified in Studio |
| P2 Ingredients, cutting, stove, pot, grading, dishes | Verified in Studio (26 archetypes; Meadow/Whisperwood/Riverbend dishes become cookable with P4 loot) |
| P3 Discovery, Journal, taste feedback, Library | Verified in Studio |
| P4 Guild, adventurers, Thornwood Vale, gathering AI | Verified in Studio |
| Step 0 prep (asset registry, 4 Hz pawn networking, in-place Party panel) | Verified in Studio |
| P5 Overview Map, commands, monsters, combat, injuries, Lost Packs | Verified in Studio |
| Step 0 fixes (Return Scroll channel, water-avoiding routes) | Built, needs Studio test |
| P6 Customers, tavern day, menu, Pass, Ledger, reputation, upgrades | Built, needs Studio test |
| P7–P10 | Not started |

Already in place for later phases: oven, fryer and smoker simulation (they unlock with the P6 upgrades), preservation, mastery tracking, and the sizzle/steam/smoke/browning visuals.

## Monsters, bosses and traits (Doc 15)
- `Data/Monsters.luau` has a generated block (`tools/gen_monsters.py` reads `docs/HEARTHBOUND_15_Thornwood_Vale_Master.md`); edit the tool, not the block. A def may carry `family`, `traits`, `group`, `boss` (`mini` | `world`), `lair`, `escort`, `script`, `trophy`, `rewards`.
- **Monster skills (all goblins + both goblin bosses):** a def with `skills` (generated from `SKILLS` in `tools/gen_monsters.py`, type `Monsters.Skill`) fights with moves instead of one basic hit. `MonsterService` picks a ready skill by distance, cooldown and HP, stands still for its windup, then lands the hit(s) `Monsters.CAST_PAD` later on everything inside the shape it aimed at the moment it started, so side-stepping dodges it. Shapes (`kind`): cone (default), `dash` (charges along a lane), `shot` (a lane from a monster that stays put), `blast` (a circle on the spot the target stood). A def's `stand` (Slinger, Bomber, Shaman) makes it stop chasing at that distance instead of closing to melee. Chasing is full `speed` (sprint), wandering 0.4x (walk). The snapshot carries `cs` (skills started), `sk`, `cx`, `cz`. `FieldController.StartSkill` plays the clip through `shared/BoneAnimator.luau` and draws the ground mark (`client/Telegraph.luau`). Each goblin has its own clip set (`Data/GoblinAnims/<monster id>.json`, one weapon each, skill clip name = skill id), authored in Blender by `tools/mobs/goblin_anims.py` (scout) and `tools/mobs/goblin_sets.py` (the rest; `python tools/mobs/check_sets.py` checks every skill has a clip). Walk and Sprint share one gait phase driven by the measured ground speed, so they blend with no foot skating (cadence capped at 3.5 cycles/s for short-legged goblins); skills fade in and out over the locomotion. Bleed on a player is a per-second tick on the Humanoid.
- `Expedition/Traits.luau` is pure (no Roblox types): trait and boss-script rules (passive, start, hit, every, hp, death) and their acts. `MonsterService` runs it; pawn statuses (slow, stagger, poison, bleed) live on the pawn in `ExpeditionService`.
- Boss size: mini bosses 12x28x12 studs, world bosses 24x45x24 (5x-10x a 5 stud player; set in `tools/gen_monsters.py`). Bosses get `radius` (half the footprint): melee reach is `Combat.MELEE_RANGE + radius`, measured from the boss edge. `FieldController` renders anything taller than 15 studs from `150 + 3*height` studs instead of 70.
- Lairs: `WorldLayout.Vale.lairs`, drawn by `ValeBuilder`. Mini bosses respawn 30 s after death. The Lair focus makes the party hunt the nearest boss in its zone.
- World bosses: `WorldBossService` keeps one HP pool in MemoryStore (`WorldBosses`), batches damage every 2 s, pays by damage share when it hits 0 and re-arms 60 s later. Without MemoryStore the pool is local. Skipped for now: soft enrage, war-camp waves.
- Gold drops are carried in `exp.gold` and paid on deposit; trophies live in `profile.trophies` and show in the Journal's Trophy Hall.
- `WildlifeController` is client-only, cosmetic.
