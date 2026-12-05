# Hearthbound Recipe Book, Part 1: Biomes and Ingredients

This is the design spec for everything that can be gathered, hunted or dropped in Hearthbound's five biomes. The recipe docs (Parts 3–8) use only the ingredients defined here plus the existing 39.

**Already decided:**
- Ingredient decay is removed. There is no freshness, half-life, Icebox or Cellar.
- The plating step is removed. There is no 3×3 grid and no garnish; the player picks the items and presses **Serve**.
- Recipes from different biomes can be mixed freely. Category-based requirements ("any Root") accept a matching ingredient from any biome.

---

## 1. The five biomes

| # | Biome | Theme | Zones (tier, adventurer levels) | Signature wood |
|---|---|---|---|---|
| 1 | **Thornwood Vale** (existing) | Temperate meadow, forest, river | Meadow Edge (T1, 1–8) · Whisperwood (T2, 8–18) · Riverbend (T2, 8–18) · Old Grove (T3, 18–30) | Apple, Oak, Ironbark |
| 2 | **Mirefen Marsh** | Fog-choked swamp, reedbeds, black water | Reedmere (T1, 15–22) · Sunken Bog (T2, 22–30) · Blackwater Hollow (T3, 30–40) | Peat Block |
| 3 | **Gullcrest Shore** | Tidal flats, sea cliffs, a sunken reef | Tidewrack Flats (T1, 22–28) · Gullcrest Cliffs (T2, 28–36) · Sunken Reef (T3, 36–45) | Driftwood |
| 4 | **Frostpeak Highlands** | Pine slopes, alpine meadows, glacier | Pinefoot Slopes (T1, 30–38) · Snowcap Meadows (T2, 38–46) · Glacier Crown (T3, 46–55) | Pine Wood |
| 5 | **Emberdune Wastes** | Salt pans, a palm oasis, a volcanic caldera | Saltpan Verge (T1, 40–48) · Ember Oasis (T2, 48–56) · Cinder Caldera (T3, 56–65) | Emberwood |

**Progression:**
- Each biome has its own T1/T2/T3 zones, so it supports cheap and expensive dishes alike. The biome order is what gates progression.
- Today zone levels are display only. I recommend making a biome dispatchable only when the party's average level reaches the biome's lowest number.
- Ingredient `tier` stays 1–3 everywhere, so the Library books, customer tier weights and the quality roll formula keep working unchanged.

---

## 2. New ingredient categories

Most new ingredients use the existing categories. Three new ones are needed:

| Category | What it is | Cook model / doneness | Oven method | Request phrase (add to Customers.request.place) |
|---|---|---|---|---|
| `Nut` | Hazelnut, pine nut | Dose / LEAF, no wash | Bake | "with toasted nuts" |
| `Greens` | Kelp, samphire, sea beet, wild cabbage, palm heart | Dose / LEAF (kelp, cabbage, palm heart: PLANT), wash | Bake | "with fresh greens" |
| `Insect` | Dune scarab | Temp / GAME, protein, wash | Bake | "with a proper crunch" |

Also add a request phrase for `Dairy`: "made with cream".

---

## 3. Ingredient roster

**How to read the tables:**
- **Flavour** uses the existing axes, 0–10: sa salty, sw sweet, so sour, bi bitter, um umami, fa fat, he heat, ar aroma.
- **Value** is the raw gold value at quality 3.
- **Notes:**
  - **tough x:** the `toughness` value. Over 0.4 means it needs long moist heat.
  - **vol:** volatile aroma, which fades with heat.
  - **grind:** can be ground (Herb and Allium only).
  - **butcher →** the cuts it splits into.
- **Defaults:** anything not listed in Notes takes the category's usual values from the existing module. For example, Fish needs wash and gut and uses FISH doneness; Herbs are volatile and use LEAF doneness.

### 3.1 Thornwood Vale: 15 new ingredients (+ the 39 existing)

| id | Name | Category | Tier | Flavour | Value | Source | Notes |
|---|---|---|---|---|---|---|---|
| `sorrel` | Sheep Sorrel | Herb | 1 | so 4, ar 3, bi 0.5 | 4 | `meadow_herbs` (Meadow Edge) | vol, grind |
| `elderflower` | Elderflower | Herb | 1 | sw 2, ar 6 | 5 | `meadow_herbs` | vol |
| `wild_parsnip` | Wild Parsnip | Root | 1 | sw 3.5, ar 1.5, um 0.5 | 4 | new node `field_roots` (Forage, Meadow Edge) | PLANT |
| `hazelnut` | Hazelnut | Nut | 1 | fa 5, sw 1.5, um 1.5, ar 2 | 5 | new node `hazel_thicket` (Forage, Meadow Edge) | |
| `wood_pigeon` | Wood Pigeon Breast | Meat | 1 | um 6, fa 1, bi 0.3 | 7 | `meadow_warren` (Hunt) | GAME doneness |
| `pheasant` | Whole Pheasant | Carcass | 2 | um 5, fa 2 | 18 | new node `pheasant_brush` (Hunt, Whisperwood) | butcher → 2 breast, 2 leg; GAME |
| `pheasant_breast` | Pheasant Breast | Meat | 2 | um 6, fa 1.5, sw 0.5 | 9 | butchering | GAME |
| `pheasant_leg` | Pheasant Leg | Meat | 2 | um 6, fa 2.5 | 6 | butchering | GAME, tough 0.6 |
| `pheasant_egg` | Pheasant Egg | Egg | 2 | um 3, fa 3.5, sa 0.5 | 5 | `pheasant_brush` | EGG |
| `cep` | Cep Mushroom | Fungi | 2 | um 7, ar 4, fa 0.5 | 9 | `mushrooms` (Whisperwood) | |
| `sloe` | Sloe Berry | Fruit | 2 | so 6, bi 1.5, sw 2, ar 2 | 5 | new node `blackthorn` (Forage, Whisperwood) | LEAF |
| `river_perch` | River Perch | Fish | 2 | um 5, fa 2, sa 1, sw 0.5 | 8 | `fishing_spot` (Riverbend) | |
| `wild_mint` | Water Mint | Herb | 2 | ar 8, sw 0.5 | 5 | `watercress_bed` (Riverbend) | vol, grind |
| `wisp_nectar` | Wisp Nectar | Sweetener | 3 | sw 6, ar 5 | 22 | monster drop: Grove Wisp | |
| `bear_haunch` | Mossback Haunch | Meat | 3 | um 7, fa 4 | 26 | monster drop: Mossback Bear | tough 0.7 |

**Filling Old Grove** (currently empty, so tier-3 Vale dishes can't be cooked):

| Node | Kind | Loot |
|---|---|---|
| `truffle_patch` | Forage | `truffle` 1 |
| `boar_wallow` | Hunt | `golden_boar` 1 |
| `black_lake` | Fish | `lake_eel` 1 |
| `moonleaf_glade` | Forage | `moonleaf` 1–2 |
| `ironbark_tree` | Chop | `ironbark` 1–2 |

### 3.2 Mirefen Marsh: 21 ingredients

| id | Name | Category | Tier | Flavour | Value | Source | Notes |
|---|---|---|---|---|---|---|---|
| `cattail_root` | Cattail Root | Root | 1 | sw 2, um 1, ar 1 | 3 | `reed_bed` (Forage, Reedmere) | PLANT |
| `wild_rice` | Wild Rice | Grain | 1 | um 1, sw 1, ar 1.5 | 3 | `reed_bed` | PLANT |
| `swamp_leek` | Swamp Leek | Allium | 1 | sw 2, ar 4, he 0.5, um 1 | 4 | `reed_bed` | grind |
| `bog_cranberry` | Bog Cranberry | Fruit | 1 | so 6, sw 3, bi 0.5, ar 2 | 4 | `berry_hummock` (Forage, Reedmere) | LEAF |
| `bog_myrtle` | Bog Myrtle | Herb | 1 | ar 6, bi 1.5 | 4 | `berry_hummock` | vol, grind |
| `frog_legs` | Marsh Frog Legs | Meat | 1 | um 5, fa 1, sw 0.5 | 6 | `frog_pond` (Hunt, Reedmere) | thin (0.3) |
| `fen_snail` | Fen Snail | Shellfish | 1 | um 5, fa 1, ar 0.5 | 5 | `frog_pond` | |
| `peat_jelly` | Peat Jelly | Sweetener | 1 | sw 3, um 1, bi 0.5 | 3 | drop: Peat Slime | wash |
| `bog_duck` | Whole Bog Duck | Carcass | 2 | um 6, fa 4 | 20 | `duck_blind` (Hunt, Sunken Bog) | butcher → 2 breast, 2 leg; GAME |
| `duck_breast` | Duck Breast | Meat | 2 | um 6, fa 5, sw 0.5 | 10 | butchering | GAME |
| `duck_leg` | Duck Leg | Meat | 2 | um 6, fa 5 | 7 | butchering | GAME, tough 0.65 |
| `mud_crab` | Mud Crab | Shellfish | 2 | um 6, sw 2, sa 1.5 | 10 | `crab_burrow` (Fish, Sunken Bog) | |
| `water_chestnut` | Water Chestnut | Root | 2 | sw 3, ar 0.5 | 5 | `reed_bed_deep` (Forage, Sunken Bog) | stays crunchy |
| `water_pepper` | Water Pepper | Herb | 2 | he 5, ar 3, bi 0.5 | 5 | `reed_bed_deep` | not volatile, grind |
| `peat_block` | Peat Block | Wood | 2 | smoke: ar 2, bi 0.5, um 0.5, sa 0.2 | 3 | `peat_cutting` (Chop, Sunken Bog) | |
| `snapper_meat` | Snapper Turtle Meat | Meat | 2 | um 6, fa 2 | 12 | drop: Swamp Snapper | tough 0.65 |
| `blackwater_catfish` | Blackwater Catfish | Fish | 3 | um 6, fa 4, sw 0.5 | 24 | `catfish_hole` (Fish, Blackwater Hollow) | |
| `lotus_root` | Bog Lotus Root | Root | 3 | sw 2.5, ar 3, um 1 | 18 | `lotus_pool` (Forage, Blackwater Hollow) | |
| `ghostcap` | Ghostcap | Fungi | 3 | um 7, ar 6, sw 0.5 | 30 | `ghostcap_ring` (Forage, Blackwater Hollow) | vol |
| `wyrm_tail` | Bog Wyrm Tail | Meat | 3 | um 8, fa 4, he 1 | 40 | drop: Bog Wyrm | tough 0.55 |
| `wyrm_roe` | Bog Wyrm Roe | Egg | 3 | sa 3, um 6, fa 2 | 34 | drop: Bog Wyrm | best served raw |

### 3.3 Gullcrest Shore: 18 ingredients

| id | Name | Category | Tier | Flavour | Value | Source | Notes |
|---|---|---|---|---|---|---|---|
| `mussel` | Blue Mussel | Shellfish | 1 | um 5, sa 3, sw 1.5 | 4 | `mussel_bed` (Forage, Tidewrack Flats) | |
| `razor_clam` | Razor Clam | Shellfish | 1 | um 5, sa 2.5, sw 2 | 5 | `mussel_bed` | |
| `kelp` | Sugar Kelp | Greens | 1 | sa 4, um 4, sw 0.5 | 3 | `kelp_wrack` (Forage, Tidewrack Flats) | PLANT |
| `samphire` | Marsh Samphire | Greens | 1 | sa 3, ar 2, so 0.5 | 4 | `kelp_wrack` | |
| `sea_beet` | Sea Beet | Greens | 1 | sw 1.5, bi 1, um 1 | 3 | `kelp_wrack` | |
| `sand_smelt` | Sand Smelt | Fish | 1 | um 4, fa 2, sa 1.5 | 4 | `surf_line` (Fish, Tidewrack Flats) | small, no gutting needed |
| `driftwood` | Driftwood | Wood | 1 | smoke: ar 1.2, sa 0.6 | 2 | `driftwood_pile` (Chop) | |
| `gull_egg` | Gull Egg | Egg | 2 | um 3, fa 3, sa 1 | 5 | `gull_nest` (Forage, Gullcrest Cliffs) | |
| `sea_buckthorn` | Sea Buckthorn | Fruit | 2 | so 7, sw 2, ar 2 | 6 | `cliff_scrub` (Forage, Gullcrest Cliffs) | LEAF |
| `cliff_fennel` | Cliff Fennel | Herb | 2 | ar 6, sw 1.5 | 6 | `cliff_scrub` | vol, grind |
| `wild_cabbage` | Wild Cabbage | Greens | 2 | sw 2, bi 1.5, um 1 | 5 | `cliff_scrub` | PLANT |
| `mackerel` | Silver Mackerel | Fish | 2 | um 5, fa 5, sa 1.5 | 9 | `cliff_pool` (Fish, Gullcrest Cliffs) | |
| `oyster` | Rock Oyster | Shellfish | 2 | sa 4, um 5, sw 1 | 10 | `oyster_rock` (Forage, Gullcrest Cliffs) | great raw |
| `shellback_claw` | Shellback Claw | Shellfish | 2 | um 7, sw 3, sa 2 | 13 | drop: Shellback Crab | |
| `reef_lobster` | Reef Lobster | Shellfish | 3 | um 7, sw 3, sa 2, fa 1 | 36 | `lobster_pot` (Fish, Sunken Reef) | |
| `sunfin_tuna` | Sunfin Tuna | Fish | 3 | um 7, fa 5, sa 1 | 38 | `deep_water` (Fish, Sunken Reef) | arrives as a loin, no gutting |
| `sea_urchin` | Sea Urchin | Shellfish | 3 | um 6, sw 2, sa 3, fa 3 | 30 | `urchin_reef` (Forage, Sunken Reef) | best raw |
| `kraken_tentacle` | Kraken Tentacle | Shellfish | 3 | um 6, sw 1, sa 2 | 34 | drop: Reef Kraken | tough 0.6 |

### 3.4 Frostpeak Highlands: 23 ingredients

| id | Name | Category | Tier | Flavour | Value | Source | Notes |
|---|---|---|---|---|---|---|---|
| `snow_hare` | Whole Snow Hare | Carcass | 1 | um 5, fa 1 | 12 | `hare_run` (Hunt, Pinefoot Slopes) | butcher → 2 loin, 2 leg; GAME |
| `hare_loin` | Snow Hare Loin | Meat | 1 | um 6, fa 1, sw 0.5 | 7 | butchering | GAME |
| `hare_leg` | Snow Hare Leg | Meat | 1 | um 6, fa 1.5 | 5 | butchering | GAME, tough 0.7 |
| `pine_nut` | Pine Nut | Nut | 1 | fa 5, sw 1.5, ar 2, um 1 | 5 | `pine_grove` (Forage, Pinefoot Slopes) | |
| `juniper_berry` | Juniper Berry | Herb | 1 | ar 7, bi 1.5, sw 1 | 4 | `pine_grove` | not volatile, grind |
| `spruce_tip` | Spruce Tip | Herb | 1 | ar 6, so 2 | 4 | `pine_grove` | vol |
| `highland_barley` | Highland Barley | Grain | 1 | um 1, sw 1, ar 1 | 3 | `barley_terrace` (Forage, Pinefoot Slopes) | PLANT |
| `pine_wood` | Pine Wood | Wood | 1 | smoke: ar 1.6, bi 0.5 | 2 | `pine_grove` (Chop) | |
| `frost_gel` | Frost Gel | Sweetener | 1 | sw 3, ar 1 | 3 | drop: Rime Slime | wash |
| `cloudberry` | Cloudberry | Fruit | 2 | sw 4, so 4, ar 3 | 7 | `berry_scree` (Forage, Snowcap Meadows) | LEAF |
| `mountain_chive` | Mountain Chive | Allium | 2 | ar 5, he 1, sw 1, um 1 | 5 | `alpine_meadow` (Forage, Snowcap Meadows) | LEAF, grind |
| `heather_honey` | Heather Honey | Sweetener | 2 | sw 7, ar 4, bi 0.5 | 10 | `heather_hive` (Forage, Snowcap Meadows) | burns ×2 like honey |
| `mountain_goat` | Whole Mountain Goat | Carcass | 2 | um 6, fa 2 | 28 | `goat_ledge` (Hunt, Snowcap Meadows) | butcher → 2 loin, 2 shank |
| `goat_loin` | Goat Loin | Meat | 2 | um 6, fa 2, bi 0.3 | 12 | butchering | |
| `goat_shank` | Goat Shank | Meat | 2 | um 6, fa 2.5 | 8 | butchering | tough 0.8 |
| `ptarmigan` | Ptarmigan Breast | Meat | 2 | um 6, fa 1, bi 0.5 | 9 | `goat_ledge` | GAME |
| `yak_milk` | Yak Milk | Dairy | 2 | sw 2, fa 4.5, um 1 | 6 | drop: Woolly Yak | pot liquid like milk (see §6) |
| `glacier_char` | Glacier Char | Fish | 2 | um 5, fa 4, sa 1 | 11 | `ice_hole` (Fish, Snowcap Meadows) | |
| `glacier_lily` | Glacier Lily Bulb | Root | 3 | sw 3, ar 3, um 0.5 | 20 | `lily_scree` (Forage, Glacier Crown) | |
| `frostcap` | Frostcap | Fungi | 3 | um 6, ar 5, sw 1 | 28 | `frostcap_cave` (Forage, Glacier Crown) | |
| `snow_lotus` | Snow Lotus | Herb | 3 | ar 9, sw 2, bi 0.3 | 30 | `lily_scree` | vol |
| `wyvern_steak` | Frost Wyvern Steak | Meat | 3 | um 8, fa 3, ar 1 | 45 | drop: Frost Wyvern | tender, sear it |

### 3.5 Emberdune Wastes: 21 ingredients

| id | Name | Category | Tier | Flavour | Value | Source | Notes |
|---|---|---|---|---|---|---|---|
| `date` | Desert Date | Fruit | 1 | sw 8, ar 2 | 4 | `date_palm` (Forage, Saltpan Verge) | no wash |
| `cactus_pear` | Cactus Pear | Fruit | 1 | sw 4, so 2, ar 1 | 4 | `cactus_patch` (Forage, Saltpan Verge) | |
| `desert_sage` | Desert Sage | Herb | 1 | ar 7, bi 1.5 | 4 | `cactus_patch` | vol, grind |
| `dune_onion` | Dune Onion | Allium | 1 | sw 3, he 1.5, ar 3, um 1 | 4 | `cactus_patch` | grind |
| `desert_millet` | Desert Millet | Grain | 1 | sw 1, um 0.5, ar 1 | 3 | `millet_scrub` (Forage, Saltpan Verge) | |
| `lizard_tail` | Sand Lizard Tail | Meat | 1 | um 5, fa 1 | 6 | `lizard_rocks` (Hunt, Saltpan Verge) | GAME |
| `sand_quail` | Sand Quail | Meat | 1 | um 5, fa 2, sw 0.5 | 7 | `lizard_rocks` | GAME, cooked whole (no carcass) |
| `scarab` | Dune Scarab | Insect | 1 | um 4, fa 2, ar 1 | 4 | drop: Dune Scarab | |
| `ember_pepper` | Ember Pepper | Herb | 2 | he 8, ar 3, sw 1 | 6 | `pepper_bush` (Forage, Ember Oasis) | not volatile, grind, burns ×2 |
| `oasis_fig` | Oasis Fig | Fruit | 2 | sw 6, ar 3 | 7 | `fig_grove` (Forage, Ember Oasis) | |
| `palm_heart` | Palm Heart | Greens | 2 | sw 2, um 1, so 0.5 | 6 | `fig_grove` (Chop) | PLANT |
| `oasis_carp` | Oasis Carp | Fish | 2 | um 4, fa 3, bi 0.5 | 8 | `oasis_pool` (Fish, Ember Oasis) | |
| `oryx` | Whole Oryx | Carcass | 2 | um 6, fa 1.5 | 30 | `oryx_trail` (Hunt, Ember Oasis) | butcher → 2 loin, 2 shank |
| `oryx_loin` | Oryx Loin | Meat | 2 | um 7, fa 1.5 | 13 | butchering | |
| `oryx_shank` | Oryx Shank | Meat | 2 | um 7, fa 2 | 9 | butchering | tough 0.8 |
| `scorpion_tail` | Giant Scorpion Tail | Shellfish | 2 | um 6, sw 2, he 1 | 12 | drop: Giant Scorpion | |
| `sunthread` | Sunthread | Herb | 3 | ar 9, bi 1, sw 1 | 32 | `sunthread_crocus` (Forage, Cinder Caldera) | vol |
| `magma_melon` | Magma Melon | Fruit | 3 | sw 6, he 2, ar 2 | 18 | `melon_vent` (Forage, Cinder Caldera) | |
| `salamander_tail` | Salamander Tail | Meat | 3 | um 7, fa 3, he 3 | 38 | drop: Cinder Salamander | |
| `phoenix_egg` | Roc Egg | Egg | 3 | um 5, fa 4, he 1.5, ar 2 | 36 | drop: Cinder Roc | |
| `emberwood` | Emberwood | Wood | 3 | smoke: ar 2, he 0.5, um 0.6 | 6 | `emberwood_snag` (Chop, Cinder Caldera) | |

That's **98 new ingredients**, for a total of 137.

---

## 4. Gathering nodes (new biomes)

Use the same format as `Zones.luau` and `LootTables.luau`. Counts and respawn times follow Thornwood Vale's pattern: common forage around 20 nodes / 75–100 s; hunts 7–10 / 120–200 s; fishing 4 / 90 s.

| Biome | Zone | Node | Kind | Loot (weight, min–max) |
|---|---|---|---|---|
| Marsh | Reedmere | `reed_bed` | Forage | cattail_root (5, 1–3), wild_rice (4, 2–4), swamp_leek (3, 1–2) |
| Marsh | Reedmere | `berry_hummock` | Forage | bog_cranberry (5, 2–4), bog_myrtle (3, 1–2) |
| Marsh | Reedmere | `frog_pond` | Hunt | frog_legs (5, 1–2), fen_snail (4, 2–4) |
| Marsh | Sunken Bog | `reed_bed_deep` | Forage | water_chestnut (4, 1–3), water_pepper (3, 1–2) |
| Marsh | Sunken Bog | `duck_blind` | Hunt | bog_duck (1, 1) |
| Marsh | Sunken Bog | `crab_burrow` | Fish | mud_crab (1, 1–2) |
| Marsh | Sunken Bog | `peat_cutting` | Chop | peat_block (1, 1–2) |
| Marsh | Blackwater Hollow | `catfish_hole` | Fish | blackwater_catfish (1, 1) |
| Marsh | Blackwater Hollow | `lotus_pool` | Forage | lotus_root (1, 1–2) |
| Marsh | Blackwater Hollow | `ghostcap_ring` | Forage | ghostcap (1, 1–2) |
| Shore | Tidewrack Flats | `mussel_bed` | Forage | mussel (5, 3–6), razor_clam (3, 1–3) |
| Shore | Tidewrack Flats | `kelp_wrack` | Forage | kelp (4, 1–3), samphire (4, 1–3), sea_beet (3, 1–2) |
| Shore | Tidewrack Flats | `surf_line` | Fish | sand_smelt (1, 2–4) |
| Shore | Tidewrack Flats | `driftwood_pile` | Chop | driftwood (1, 1–2) |
| Shore | Gullcrest Cliffs | `gull_nest` | Forage | gull_egg (1, 1–3) |
| Shore | Gullcrest Cliffs | `cliff_scrub` | Forage | sea_buckthorn (4, 2–4), cliff_fennel (3, 1–2), wild_cabbage (2, 1) |
| Shore | Gullcrest Cliffs | `cliff_pool` | Fish | mackerel (1, 1–2) |
| Shore | Gullcrest Cliffs | `oyster_rock` | Forage | oyster (1, 1–3) |
| Shore | Sunken Reef | `lobster_pot` | Fish | reef_lobster (1, 1) |
| Shore | Sunken Reef | `deep_water` | Fish | sunfin_tuna (1, 1) |
| Shore | Sunken Reef | `urchin_reef` | Forage | sea_urchin (1, 1–2) |
| Frost | Pinefoot Slopes | `hare_run` | Hunt | snow_hare (1, 1) |
| Frost | Pinefoot Slopes | `pine_grove` | Forage | pine_nut (5, 2–4), juniper_berry (4, 1–3), spruce_tip (3, 1–2) |
| Frost | Pinefoot Slopes | `pine_tree` | Chop | pine_wood (1, 1–2) |
| Frost | Pinefoot Slopes | `barley_terrace` | Forage | highland_barley (1, 2–4) |
| Frost | Snowcap Meadows | `berry_scree` | Forage | cloudberry (1, 2–4) |
| Frost | Snowcap Meadows | `alpine_meadow` | Forage | mountain_chive (1, 1–3) |
| Frost | Snowcap Meadows | `heather_hive` | Forage | heather_honey (1, 1) |
| Frost | Snowcap Meadows | `goat_ledge` | Hunt | mountain_goat (2, 1), ptarmigan (3, 1–2) |
| Frost | Snowcap Meadows | `ice_hole` | Fish | glacier_char (1, 1) |
| Frost | Glacier Crown | `lily_scree` | Forage | glacier_lily (3, 1–2), snow_lotus (1, 1) |
| Frost | Glacier Crown | `frostcap_cave` | Forage | frostcap (1, 1–2) |
| Ember | Saltpan Verge | `date_palm` | Forage | date (1, 2–5) |
| Ember | Saltpan Verge | `cactus_patch` | Forage | cactus_pear (4, 1–3), desert_sage (3, 1–2), dune_onion (3, 1–2) |
| Ember | Saltpan Verge | `millet_scrub` | Forage | desert_millet (1, 2–4) |
| Ember | Saltpan Verge | `lizard_rocks` | Hunt | lizard_tail (4, 1–2), sand_quail (3, 1) |
| Ember | Ember Oasis | `pepper_bush` | Forage | ember_pepper (1, 1–3) |
| Ember | Ember Oasis | `fig_grove` | Forage | oasis_fig (3, 1–3), palm_heart (1, 1) |
| Ember | Ember Oasis | `oasis_pool` | Fish | oasis_carp (1, 1) |
| Ember | Ember Oasis | `oryx_trail` | Hunt | oryx (1, 1) |
| Ember | Cinder Caldera | `sunthread_crocus` | Forage | sunthread (1, 1) |
| Ember | Cinder Caldera | `melon_vent` | Forage | magma_melon (1, 1) |
| Ember | Cinder Caldera | `emberwood_snag` | Chop | emberwood (1, 1–2) |

**Thornwood Vale additions:**
- `meadow_herbs`: add sorrel (3, 1–2) and elderflower (2, 1–2).
- New `field_roots` (Forage, Meadow Edge): wild_parsnip (1, 1–3).
- New `hazel_thicket` (Forage, Meadow Edge): hazelnut (1, 2–4).
- `meadow_warren`: add wood_pigeon (2, 1).
- New `pheasant_brush` (Hunt, Whisperwood): pheasant (3, 1) and pheasant_egg (2, 1–3).
- `mushrooms`: add cep (2, 1–2).
- New `blackthorn` (Forage, Whisperwood): sloe (1, 2–4).
- `fishing_spot`: add river_perch (4, 1).
- `watercress_bed`: add wild_mint (2, 1–2).
- Old Grove nodes: see §3.1.

---

## 5. Monsters

Stats follow the existing curve: **hp ≈ 11·level + 15**, **attack ≈ 1.3·level + 4**, defense and crit vary by monster style. Every monster also drops `recipe_scrap` at 8–12%, like the current four.

| Biome / zone | Monster | Level | Style | Ingredient drop | Material drop (P9 crafting) |
|---|---|---|---|---|---|
| Vale / Old Grove | Grove Wisp | 20 | fast, fragile, high dodge | wisp_nectar 70%, 1 | wisp_dust |
| Vale / Old Grove | Mossback Bear | 26 | slow tank | bear_haunch 85%, 1–2 | bear_pelt |
| Marsh / Reedmere | Peat Slime | 16 | slime | peat_jelly 80%, 1–2 | peat_core |
| Marsh / Sunken Bog | Swamp Snapper | 25 | very high defense | snapper_meat 85%, 1–2 | snapper_shell |
| Marsh / Blackwater | Bog Wyrm | 36 | boss-like | wyrm_tail 80%, 1; wyrm_roe 40%, 1 | wyrm_scale |
| Shore / Tidewrack | Rockhopper Gull | 24 | fast, pecks | gull_egg 30%, 1 | gull_feather |
| Shore / Cliffs | Shellback Crab | 32 | high defense | shellback_claw 90%, 1–2 | shellback_plate |
| Shore / Sunken Reef | Reef Kraken | 42 | grabs (stun) | kraken_tentacle 85%, 1–2 | kraken_ink |
| Frost / Pinefoot | Rime Slime | 32 | slime | frost_gel 80%, 1–2 | rime_core |
| Frost / Snowcap | Woolly Yak | 40 | passive until hit | yak_milk 90%, 1–2 | yak_wool |
| Frost / Glacier Crown | Frost Wyvern | 52 | flying, high crit | wyvern_steak 80%, 1 | wyvern_scale |
| Ember / Saltpan | Dune Scarab | 42 | swarm | scarab 80%, 2–4 | scarab_shell |
| Ember / Oasis | Giant Scorpion | 52 | poison | scorpion_tail 85%, 1 | scorpion_stinger |
| Ember / Caldera | Cinder Salamander | 58 | fire damage | salamander_tail 80%, 1 | salamander_scale |
| Ember / Caldera | Cinder Roc | 62 | flying boss | phoenix_egg 35%, 1 | roc_plume |

---

## 6. Small code changes the new content needs

These are for Claude Code, all data-driven:

1. **Pot liquids:** `KitchenFill` should accept any ingredient with `liquid = true`, not only water and milk, so Yak Milk works. Gathered liquids convert into pinches on deposit, the same as market milk (2 pinches per unit).
2. **Smoker woods:** `KitchenWood` should accept any ingredient of category `Wood`, so peat, driftwood, pine and emberwood work.
3. **Preservation:** allowing `PantryPreserve` on the new categories (Nut, Greens, Insect) is enough. Nothing else is needed.
4. **Customers:** add the request phrases from §2.
5. **Library:** with about 300 dishes, one book per tier gets crowded. Add one book per biome per tier (15 books). Each book only reveals hints for dishes whose main ingredient comes from its biome. Suggested names are in Part 2, §5.
6. **Dish ids:** keep the existing 26 dish ids unchanged, because saved journals are keyed by them.
