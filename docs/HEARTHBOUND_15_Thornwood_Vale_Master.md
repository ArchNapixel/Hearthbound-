# Hearthbound 15: Thornwood Vale Master

**Status: PROPOSED (2026-12-06). Not locked.** Everything that lives in the first biome: zones, animals, gathering nodes, all hostile monsters, 16 mini bosses, 5 world bosses and every loot drop. Written at the user's request, who also asked for goblins, orcs and similar monsters ("feel free to add by yourself"), so most of the new content is Claude's own design for the user to review.

**What is built and what is not:**
- Built in the code (State for recipe design): 4 monsters, 4 zones (Old Grove is empty), the existing gathering nodes.
- Designed earlier, not built: 16 monsters (Hearthbound 14), 15 ingredients and their nodes (Recipe Book 1, section 3.1 and 4).
- New in this doc, not built: 24 monsters, 16 mini bosses, 5 world bosses, 10 boss ingredients, 27 materials, two new drop kinds.

**Not verified:** all combat numbers are relative to the existing four monsters and the curve in Hearthbound 14, section 2. The adventurer stat curve is not in the docs (Open Decisions B2/E1), so nothing here is tuned against real parties.

Related: Hearthbound 14 (the 20 original monster stat sheets, traits and statuses), Recipe Book 1 (ingredients and nodes), State for recipe design (current code).

---

## 1. The Vale at a glance

| Zone | Tier, levels | Mood | Status | Regular monsters | Mini bosses | World boss |
|---|---|---|---|---|---|---|
| **Meadow Edge** | T1, Lv 1 to 8 | Sunny farmland edge, hedgerows, a goblin burrow | Built | 7 | 3 | Mother Briar |
| **Whisperwood** | T2, Lv 8 to 18 | Dim, humid forest, hollows and glades | Built | 15 | 5 | Hollowhorn |
| **Riverbend** | T2, Lv 8 to 18 | Bright river, reeds, a bandit camp | Built | 8 | 3 | Old Snapjaw |
| **Old Grove** | T3, Lv 18 to 30 | Dusk-lit ancient wood, barrows, orc palisades | **Stubbed** (no nodes, `cap = 0`, not dispatchable) | 14 | 5 | Thornfather, Gorgrim Ironjaw |

Totals: **44 regular monsters, 16 mini bosses, 5 world bosses**, plus 5 huntable animals, 4 kinds of fish and about 14 kinds of ambient wildlife.

Note: Meadow Edge is `safe = true` in `Zones.luau` yet already has slimes. This doc assumes `safe` means "no PvP", not "no monsters" (Open Decisions G9).

### 1.1 Landmarks and lairs

Lairs are fixed sites on the overview map where a boss lives. Names only; no coordinates yet.

| Zone | Lair | Occupant |
|---|---|---|
| Meadow Edge | Goblin Burrow | Snaggletooth (mini) |
| Meadow Edge | Jelly Pond | Jellyking Plop (mini) |
| Meadow Edge | Old Red's Den | Old Red (mini) |
| Meadow Edge | The Briar Heart | Mother Briar (world) |
| Whisperwood | Wasp Hollow | Queen Vespa (mini) |
| Whisperwood | Ashfang's Ridge | Ashfang (mini) |
| Whisperwood | Skarg's Hollow | Skarg Eyegouger (mini) |
| Whisperwood | The Webbed Glade | Silkmother Vyra (mini) |
| Whisperwood | The Thornback Wallow | Old Tusk (mini) |
| Whisperwood | Hollowhorn's Moonglade | Hollowhorn (world) |
| Riverbend | Redhand Camp | Redhand Rafe (mini) |
| Riverbend | Mudclaw Shallows | Mudclaw (mini) |
| Riverbend | Gar's Pool | Gar (mini) |
| Riverbend | Snapjaw's Deep | Old Snapjaw (world) |
| Old Grove | The Orc Palisade | Brakka Skullsplitter (mini) |
| Old Grove | The Ruined Chapel | Sir Aldric (mini) |
| Old Grove | Lantern Glade | The Lanternbearer (mini) |
| Old Grove | Moss Bridge | Grogg (mini) |
| Old Grove | Barrow Hill | Skarn (mini) |
| Old Grove | Thornfather's Heart | Thornfather (world) |
| Old Grove | The Ironjaw War Camp (event) | Gorgrim Ironjaw (world) |

---

## 2. Animals

### 2.1 Huntable animals (Hunt nodes)

Huntable animals are not monsters: they do not fight back and have no aggro. A Hunt-focus party finds them at Hunt nodes (section 3). Whole carcasses are butchered by hand by the player (Hearthbound 13); wood pigeon and pheasant breast cuts follow Recipe Book 1.

| Animal | Zone | Node | Gives | Status |
|---|---|---|---|---|
| Wild Rabbit | Meadow Edge | `meadow_warren` | `rabbit` (carcass: 2 loin, 2 leg) | Built |
| Wood Pigeon | Meadow Edge | `meadow_warren` | `wood_pigeon` | Planned |
| Pheasant | Whisperwood | `pheasant_brush` | `pheasant` (carcass), `pheasant_egg` | Planned |
| Red Deer | Whisperwood | `deer_trail` | `deer` (carcass: 2 loin, 2 shank) | Built |
| Golden Boar | Old Grove | `boar_wallow` | `golden_boar` (carcass: 2 chop, 2 belly) | Planned |

### 2.2 Fish (Fish nodes)

| Fish | Zone | Node | Status |
|---|---|---|---|
| River Trout | Riverbend | `fishing_spot` | Built |
| Crayfish | Riverbend | `fishing_spot` | Built |
| River Perch | Riverbend | `fishing_spot` | Planned |
| Black Lake Eel | Old Grove | `black_lake` | Planned |

### 2.3 Ambient wildlife (cosmetic only)

Visual only: they cannot be attacked, gathered or killed, and they drop nothing. They make the zone feel alive and cost almost nothing to build.

| Zone | Wildlife |
|---|---|
| Meadow Edge | Butterflies, bumblebees, songbirds, field mice, grasshoppers |
| Whisperwood | Squirrels, woodpeckers, drifting fireflies at dusk |
| Riverbend | Frogs, herons, ducks, damselflies |
| Old Grove | Ravens, moths, glowing fungus patches, cold fireflies |

---

## 3. Gathering nodes and loot tables

Format follows `LootTables.luau`: **(weight, min to max)**. "Built" entries copy the code; "Planned" entries come from Recipe Book 1; "Proposed" counts and respawn times are new here.

### 3.1 Meadow Edge

| Node | Kind | Count / respawn | Loot | Status |
|---|---|---|---|---|
| `meadow_herbs` | Forage | 26 / 75 s | thyme (5, 1 to 2), wild_garlic (3, 1 to 2), bramble_berry (4, 2 to 4), sorrel (3, 1 to 2), elderflower (2, 1 to 2) | Built, last 2 planned |
| `meadow_warren` | Hunt | 10 / 120 s | rabbit (1, 1), wood_pigeon (2, 1) | Built, pigeon planned |
| `apple_tree` | Chop | 14 / 150 s | apple_wood (3, 1 to 2), apple (2, 1 to 3) | Built |
| `field_roots` | Forage | 12 / 90 s | wild_parsnip (1, 1 to 3) | Planned, count proposed |
| `hazel_thicket` | Forage | 10 / 100 s | hazelnut (1, 2 to 4) | Planned, count proposed |

### 3.2 Whisperwood

| Node | Kind | Count / respawn | Loot | Status |
|---|---|---|---|---|
| `mushrooms` | Forage | 18 / 100 s | chanterelle (1, 1 to 3), cep (2, 1 to 2) | Built, cep planned |
| `beehive` | Forage | 7 / 180 s | honey (1, 1) | Built |
| `deer_trail` | Hunt | 7 / 200 s | deer (1, 1) | Built |
| `oak_tree` | Chop | 18 / 160 s | oak_wood (1, 1 to 2) | Built |
| `pheasant_brush` | Hunt | 6 / 200 s | pheasant (3, 1), pheasant_egg (2, 1 to 3) | Planned, count proposed |
| `blackthorn` | Forage | 10 / 120 s | sloe (1, 2 to 4) | Planned, count proposed |

### 3.3 Riverbend

| Node | Kind | Count / respawn | Loot | Status |
|---|---|---|---|---|
| `fishing_spot` | Fish | 4 / 90 s | trout (5, 1), crayfish (4, 1 to 3), river_perch (4, 1) | Built, perch planned |
| `watercress_bed` | Forage | 12 / 80 s | watercress (1, 1 to 3), wild_mint (2, 1 to 2) | Built, mint planned |

### 3.4 Old Grove (all planned; counts proposed)

| Node | Kind | Count / respawn | Loot |
|---|---|---|---|
| `truffle_patch` | Forage | 6 / 240 s | truffle (1, 1) |
| `boar_wallow` | Hunt | 4 / 300 s | golden_boar (1, 1) |
| `black_lake` | Fish | 3 / 120 s | lake_eel (1, 1) |
| `moonleaf_glade` | Forage | 6 / 200 s | moonleaf (1, 1 to 2) |
| `ironbark_tree` | Chop | 10 / 220 s | ironbark (1, 1 to 2) |

---

## 4. Monsters

### 4.1 Seven families

| Family | Members | Where | Identity |
|---|---|---|---|
| **Slimes** | 5 (Hearthbound 14) | Everywhere | Slow, soft, steady; gel and berries |
| **Beasts** | 5 + 3 new | Meadow Edge to Old Grove | Fast, burst damage, packs, meat and pelts |
| **Flyers** | 5 + 1 new | Everywhere | Fragile, high dodge, status effects |
| **Shells** | 5 | Everywhere | Slow, armoured, long fights |
| **Humanoids** | 14 new | All zones | Goblins, outlaws, orcs: they fight in groups, use tricks, drop **gold** and carry **farm food and meat** |
| **Undead** | 3 new | Old Grove | Resilient, resist or return; drop bone and spirit materials |
| **Plants** | 3 new | Whisperwood, Old Grove | Slow tanks and mushrooms; drop wood, bark, mushrooms |

### 4.2 The full roster (44)

The 20 original monsters keep their stat sheets in **Hearthbound 14, section 5** (not copied here, so there is one source of truth). The 24 new monsters have full stat sheets in sections 4.4 to 4.7.

| # | Monster | Family | Zone | Lv | Stats in |
|---|---|---|---|---|---|
| 1 | Dustwing Moth | Flyer | Meadow Edge | 1 | HB14 |
| 2 | Meadow Slime *(built)* | Slime | Meadow Edge | 2 | HB14 |
| 3 | Field Fox | Beast | Meadow Edge | 3 | HB14 |
| 4 | **Goblin Scout** | Humanoid | Meadow Edge | 4 | here |
| 5 | Bramble Slime | Slime | Meadow Edge | 5 | HB14 |
| 6 | **Bandit Cutpurse** | Humanoid | Meadow Edge | 5 | here |
| 7 | Meadow Beetle | Shell | Meadow Edge | 6 | HB14 |
| 8 | **Sporeling** | Plant | Whisperwood | 8 | here |
| 9 | **Goblin Scrapper** | Humanoid | Whisperwood | 8 | here |
| 10 | Giant Wasp *(built)* | Flyer | Whisperwood | 9 | HB14 |
| 11 | Grey Wolf *(built)* | Beast | Whisperwood | 10 | HB14 |
| 12 | Moss Slime | Slime | Whisperwood | 10 | HB14 |
| 13 | **Goblin Slinger** | Humanoid | Whisperwood | 10 | here |
| 14 | **Goblin Sneak** | Humanoid | Whisperwood | 11 | here |
| 15 | **Dusk Bat** | Flyer | Whisperwood | 11 | here |
| 16 | Barkshell Beetle | Shell | Whisperwood | 12 | HB14 |
| 17 | **Giant Spider** | Beast | Whisperwood | 13 | here |
| 18 | **Goblin Bomber** | Humanoid | Whisperwood | 13 | here |
| 19 | Thornback Boar | Beast | Whisperwood | 14 | HB14 |
| 20 | **Goblin Shaman** | Humanoid | Whisperwood | 14 | here |
| 21 | **Sapling Treant** | Plant | Whisperwood | 15 | here |
| 22 | Hollow Owl | Flyer | Whisperwood | 16 | HB14 |
| 23 | River Otter | Beast | Riverbend | 9 | HB14 |
| 24 | **Bandit Poacher** | Humanoid | Riverbend | 9 | here |
| 25 | River Crab *(built)* | Shell | Riverbend | 11 | HB14 |
| 26 | Brook Slime | Slime | Riverbend | 12 | HB14 |
| 27 | **Bandit Thug** | Humanoid | Riverbend | 12 | here |
| 28 | Riverbend Dragonfly | Flyer | Riverbend | 13 | HB14 |
| 29 | **Razorfin Pike** | Beast | Riverbend | 14 | here |
| 30 | Riverbed Terrapin | Shell | Riverbend | 16 | HB14 |
| 31 | **Orc Grunt** | Humanoid | Old Grove | 18 | here |
| 32 | **Barrow Skeleton** | Undead | Old Grove | 19 | here |
| 33 | Grove Wisp *(planned)* | Flyer | Old Grove | 20 | HB14 |
| 34 | **Orc Raider** | Humanoid | Old Grove | 20 | here |
| 35 | Spore Slime | Slime | Old Grove | 22 | HB14 |
| 36 | **Orc Berserker** | Humanoid | Old Grove | 22 | here |
| 37 | **Hollow Wraith** | Undead | Old Grove | 23 | here |
| 38 | **Orc Warcaller** | Humanoid | Old Grove | 24 | here |
| 39 | **Gnarlroot Treant** | Plant | Old Grove | 24 | here |
| 40 | **Dire Wolf** | Beast | Old Grove | 24 | here |
| 41 | Mossback Bear *(planned)* | Beast | Old Grove | 26 | HB14 |
| 42 | **Gravebound Knight** | Undead | Old Grove | 26 | here |
| 43 | **Orc Brute** | Humanoid | Old Grove | 27 | here |
| 44 | Elder Tortoise | Shell | Old Grove | 28 | HB14 |

Counts: Meadow Edge 7, Whisperwood 15, Riverbend 8, Old Grove 14 = **44**. 4 are built, 16 are designed in Hearthbound 14 beyond those, 24 are new here.

### 4.3 New traits (13)

These add to the 19 traits and 4 status effects in Hearthbound 14, section 3 (Poison, Bleed, Slow, Stagger). Monsters that reuse a Hearthbound 14 trait use it with the same rule. All must work in the offline simulation, so each is a number or a timer.

| Trait | Used by | Rule |
|---|---|---|
| **Rabble** | Goblin Scout, Scrapper, Slinger | Spawns in a group of 2 to 3 of the same kind (each counts toward the zone cap) |
| **Warband** | Orcs | +5% attack per other living orc within 20 studs (max +15%); orcs spawn in groups of 2 to 3 |
| **Ranged** | Goblin Slinger, Bandit Poacher | Starts the fight with two free attacks (the party is closing the distance), then fights normally |
| **Dirty Trick** | Bandit Cutpurse | 25% chance on hit to Slow |
| **Death Puff** | Sporeling | On death, Slows every adventurer within 6 studs for 3 s |
| **Web** | Giant Spider | The first hit of a fight Slows the target for 6 s |
| **Drain** | Dusk Bat | Heals itself for 30% of the damage it deals |
| **Blast** | Goblin Bomber | At 30% HP it detonates, hitting every adventurer within 6 studs for 150% of its attack, and dies (its drops still roll) |
| **Hex** | Goblin Shaman | Every 8 s, Slows a random adventurer for 4 s |
| **Mend Ally** | Goblin Shaman | Every 6 s, heals the ally with the lowest HP% within 12 studs for 12% of that ally's max HP. Kill it first |
| **Reassemble** | Barrow Skeleton | The first time it dies in a fight it rises again after 4 s at 30% HP, once |
| **Spectral** | Hollow Wraith | Ignores 50% of the target's defence |
| **War Cry** | Orc Warcaller | Every 10 s, every orc within 20 studs gets +15% attack for 6 s |

Reused unchanged from Hearthbound 14: Dust, Sting, Pounce, Pack Bond, Bite, Charge, Ambush, Water Dash, Maul, Enrage, Thorns, Mend, Harden, Daze (20% Stagger on hit).

### 4.4 New monsters: Meadow Edge

| Monster | Lv | hp | atk | def | crit | dodge | speed | aggro | leash | int | xp | Trait |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Goblin Scout | 4 | 50 | 9 | 3 | 0.06 | 0.06 | 12 | 24 | 70 | 1.8 | 18 | Rabble |
| Bandit Cutpurse | 5 | 64 | 11 | 4 | 0.10 | 0.08 | 13 | 24 | 80 | 1.6 | 21 | Dirty Trick |

| Monster | Drops |
|---|---|
| Goblin Scout | `gold` 2 to 5 60% · `rusty_iron` Mat 40% · `goblin_ear` Mat 50% · `potato`, `onion`, `carrot`, `apple` 20% each (1 to 2) · `recipe_scrap` 8% |
| Bandit Cutpurse | `gold` 3 to 8 75% · `outlaw_badge` Mat 40% · `rusty_iron` Mat 30% · `recipe_scrap` 8% |

### 4.5 New monsters: Whisperwood

| Monster | Lv | hp | atk | def | crit | dodge | speed | aggro | leash | int | xp | Trait |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Sporeling | 8 | 80 | 12 | 4 | 0.03 | 0.04 | 6 | 16 | 50 | 2.2 | 28 | Death Puff |
| Goblin Scrapper | 8 | 100 | 15 | 6 | 0.06 | 0.04 | 12 | 28 | 80 | 1.7 | 30 | Rabble |
| Goblin Slinger | 10 | 98 | 18 | 5 | 0.12 | 0.08 | 11 | 34 | 90 | 2.0 | 38 | Rabble, Ranged |
| Goblin Sneak | 11 | 105 | 20 | 6 | 0.18 | 0.22 | 15 | 30 | 90 | 1.4 | 44 | Ambush |
| Dusk Bat | 11 | 90 | 18 | 3 | 0.10 | 0.28 | 18 | 30 | 90 | 1.4 | 40 | Drain |
| Giant Spider | 13 | 140 | 21 | 8 | 0.08 | 0.10 | 13 | 30 | 90 | 1.7 | 50 | Sting, Web |
| Goblin Bomber | 13 | 120 | 17 | 5 | 0.05 | 0.04 | 14 | 26 | 80 | 2.0 | 48 | Blast |
| Goblin Shaman | 14 | 130 | 22 | 6 | 0.06 | 0.06 | 10 | 32 | 90 | 2.2 | 56 | Hex, Mend Ally |
| Sapling Treant | 15 | 250 | 20 | 14 | 0.03 | 0.00 | 6 | 18 | 60 | 2.5 | 62 | Thorns |

| Monster | Drops |
|---|---|
| Sporeling | `chanterelle` 60% (1 to 2) · `spore_cap` Mat 40% · `recipe_scrap` 10% |
| Goblin Scrapper | `gold` 5 to 12 75% · `rusty_iron` Mat 50% · `goblin_ear` Mat 50% · `carrot`, `onion`, `apple` 20% each (1 to 2) · `recipe_scrap` 10% |
| Goblin Slinger | `gold` 7 to 15 75% · `rusty_iron` Mat 40% · `goblin_ear` Mat 45% · `potato` 20% (1 to 2) · `recipe_scrap` 10% |
| Goblin Sneak | `gold` 8 to 18 80% · `rusty_iron` Mat 40% · `goblin_ear` Mat 45% · `recipe_scrap` 12% |
| Dusk Bat | `bat_wing` Mat 50% · `recipe_scrap` 10% |
| Giant Spider | `spider_silk` Mat 55% (1 to 2) · `recipe_scrap` 12% |
| Goblin Bomber | `gold` 9 to 20 80% · `rusty_iron` Mat 50% (1 to 2) · `goblin_ear` Mat 40% · `recipe_scrap` 12% |
| Goblin Shaman | `gold` 10 to 22 80% · `goblin_ear` Mat 50% · `thyme`, `wild_garlic` 30% each (1 to 2) · `recipe_scrap` 12% |
| Sapling Treant | `treant_bark` Mat 55% · `apple` 40% (1 to 3) · `oak_wood` 50% (1 to 2) · `recipe_scrap` 12% |

**Notes:**
- The goblins are a combined-arms group: Scrappers soak, Slingers hurt from range, Sneaks pick on the weakest adventurer, Bombers punish clumping, Shamans heal and slow. A mixed goblin group is a real puzzle for a party.
- The Sporeling is a walking mushroom: a safe, slow monster that is also a second source of `chanterelle`.

### 4.6 New monsters: Riverbend

| Monster | Lv | hp | atk | def | crit | dodge | speed | aggro | leash | int | xp | Trait |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Bandit Poacher | 9 | 90 | 17 | 5 | 0.12 | 0.08 | 12 | 34 | 90 | 2.0 | 34 | Ranged |
| Bandit Thug | 12 | 190 | 19 | 11 | 0.06 | 0.02 | 11 | 26 | 80 | 2.0 | 48 | Daze |
| Razorfin Pike | 14 | 140 | 24 | 6 | 0.14 | 0.16 | 17 | 20 | 40 | 1.3 | 56 | Water Dash, Bite |

| Monster | Drops |
|---|---|
| Bandit Poacher | `gold` 6 to 14 75% · `rusty_iron` Mat 30% · `outlaw_badge` Mat 35% · `rabbit` 25% (1) · `deer` 8% (1) · `recipe_scrap` 10% |
| Bandit Thug | `gold` 9 to 20 75% · `outlaw_badge` Mat 40% · `rusty_iron` Mat 40% · `recipe_scrap` 10% |
| Razorfin Pike | `trout` 50% (1 to 2) · `river_perch` 40% (1) · `pike_fin` Mat 45% · `recipe_scrap` 12% |

**Notes:**
- The Poacher carries what it poached. A whole `rabbit` or `deer` from a Poacher is a carcass that the player butchers by hand, like any hunted animal.
- The Pike lives only in the river (leash 40, aggro 20), so it only meets parties fishing or foraging near the water.

### 4.7 New monsters: Old Grove

| Monster | Lv | hp | atk | def | crit | dodge | speed | aggro | leash | int | xp | Trait |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orc Grunt | 18 | 250 | 29 | 15 | 0.06 | 0.02 | 11 | 30 | 100 | 2.0 | 74 | Warband |
| Barrow Skeleton | 19 | 190 | 28 | 18 | 0.05 | 0.02 | 10 | 26 | 70 | 1.9 | 70 | Reassemble |
| Orc Raider | 20 | 255 | 33 | 14 | 0.12 | 0.06 | 14 | 34 | 110 | 1.6 | 84 | Warband, Charge |
| Orc Berserker | 22 | 240 | 40 | 10 | 0.15 | 0.02 | 13 | 32 | 100 | 1.5 | 98 | Warband, Enrage, Bite |
| Hollow Wraith | 23 | 190 | 38 | 6 | 0.10 | 0.25 | 12 | 34 | 100 | 1.7 | 100 | Spectral, Dust |
| Orc Warcaller | 24 | 270 | 30 | 15 | 0.05 | 0.04 | 10 | 36 | 110 | 2.2 | 112 | Warband, War Cry |
| Gnarlroot Treant | 24 | 400 | 34 | 24 | 0.03 | 0.00 | 6 | 20 | 60 | 2.6 | 108 | Thorns, Mend |
| Dire Wolf | 24 | 300 | 41 | 16 | 0.12 | 0.10 | 16 | 38 | 120 | 1.5 | 118 | Pack Bond, Bite |
| Gravebound Knight | 26 | 360 | 38 | 32 | 0.06 | 0.00 | 9 | 24 | 70 | 2.2 | 128 | Harden, Daze |
| Orc Brute | 27 | 420 | 41 | 28 | 0.05 | 0.00 | 9 | 28 | 100 | 2.6 | 132 | Warband, Maul |

| Monster | Drops |
|---|---|
| Orc Grunt | `gold` 12 to 28 80% · `rusty_iron` Mat 50% · `orc_tusk` Mat 40% · `boar_chop` 12% (1) · `recipe_scrap` 12% |
| Barrow Skeleton | `bone_dust` Mat 55% · `rusty_iron` Mat 40% · `recipe_scrap` 12% |
| Orc Raider | `gold` 14 to 32 80% · `orc_hide` Mat 45% · `rusty_iron` Mat 50% · `boar_belly` 10% (1) · `recipe_scrap` 12% |
| Orc Berserker | `gold` 16 to 36 80% · `orc_tusk` Mat 45% · `rusty_iron` Mat 50% · `recipe_scrap` 12% |
| Hollow Wraith | `wraith_ectoplasm` Mat 50% · `moonleaf` 12% (1) · `recipe_scrap` 12% |
| Orc Warcaller | `gold` 20 to 40 85% · `orc_horn` Mat 40% · `rusty_iron` Mat 50% · `boar_chop` 12% (1) · `recipe_scrap` 12% |
| Gnarlroot Treant | `gnarl_heartwood` Mat 50% · `ironbark` 50% (1 to 2) · `truffle` 8% (1) · `recipe_scrap` 12% |
| Dire Wolf | `dire_pelt` Mat 55% · `wolf_fang` Mat 40% (1 to 2) · `recipe_scrap` 12% |
| Gravebound Knight | `grave_plate` Mat 50% · `bone_dust` Mat 40% · `rusty_iron` Mat 40% · `recipe_scrap` 12% |
| Orc Brute | `gold` 24 to 50 85% · `orc_tusk` Mat 50% · `rusty_iron` Mat 50% · `boar_chop` 15% (1) · `recipe_scrap` 12% |

**Notes:**
- The orcs are the Old Grove's main threat. A band of Grunts, Raiders and a Warcaller is the toughest regular fight in the Vale; the Warcaller's War Cry is the trigger to kill first.
- Orcs carry roast boar: `boar_chop` and `boar_belly` drops are a second source of the tier 3 cuts, so those can be cooked without a Golden Boar carcass.
- The Skeleton and the Knight make the Old Grove's barrows feel haunted. The Wraith ignores half the target's defence, so armour helps less against it.

### 4.8 Spawn caps and weights (proposed)

**This replaces the spawn table in Hearthbound 14, section 6.** Weights are expressed by repeating an id in `kinds` (works only if `MonsterService` picks randomly; Open Decisions G6). Group traits (Rabble, Warband) spawn several at once, and each counts toward the cap.

| Zone | Cap | Kinds, with weights |
|---|---|---|
| Meadow Edge | 6 | Dustwing Moth 3 · Meadow Slime 3 · Field Fox 2 · Bramble Slime 2 · Goblin Scout 2 · Bandit Cutpurse 1 · Meadow Beetle 1 |
| Whisperwood | 9 | Giant Wasp 2 · Grey Wolf 2 · Moss Slime 2 · Sporeling 2 · Goblin Scrapper 2 · Barkshell Beetle 1 · Thornback Boar 1 · Hollow Owl 1 · Goblin Slinger 1 · Goblin Sneak 1 · Dusk Bat 1 · Giant Spider 1 · Goblin Bomber 1 · Goblin Shaman 1 · Sapling Treant 1 |
| Riverbend | 6 | River Otter 2 · River Crab 2 · Brook Slime 2 · Bandit Poacher 2 · Riverbend Dragonfly 1 · Riverbed Terrapin 1 · Bandit Thug 1 · Razorfin Pike 1 |
| Old Grove | 8 | Grove Wisp 2 · Spore Slime 2 · Orc Grunt 2 · Barrow Skeleton 2 · Mossback Bear 1 · Elder Tortoise 1 · Orc Raider 1 · Orc Berserker 1 · Hollow Wraith 1 · Orc Warcaller 1 · Gnarlroot Treant 1 · Dire Wolf 1 · Gravebound Knight 1 · Orc Brute 1 |

The zone's lowest-level monsters are the most common and the hardest are rare.

---

## 5. Mini bosses (16)

### 5.1 Rules (proposed)

- **Lair:** a fixed site on the overview map (section 1.1). The boss spawns there with its escorts. The player sends a party with a "Lair" focus; the lair must be scouted first, like gathering nodes today.
- **Respawn:** real-time minutes after the kill (30 to 90). The timer keeps running while the player is offline.
- **Offline expeditions never target a lair.** Mini bosses are deliberate, watched fights.
- **Leash is a reset:** if the party flees or is knocked down, the boss walks home and heals fully, and its escorts respawn.
- **Boss building blocks** (all data, all simulated offline): **Escort** (starts with named monsters), **Summon** (adds monsters at a time or HP threshold, with a cap), **Phase** (an effect at an HP threshold), **Untargetable window** (a few seconds where it cannot be hit), **Pulse** (a periodic area effect). Everything else reuses the traits and statuses of Hearthbound 14 and section 4.3.
- **Loot:** every boss drop is rolled with `Combat.rollDrops`. "Guaranteed" below means 100% chance. Ingredient drops use the monster-level quality rule in section 7.1, and **bosses add +1 star (proposed, capped at 5)**.
- **Trophies:** every boss drops a unique **Trophy**, a tavern decoration. 100% on a player's first kill of that boss, then 10%. What a trophy does is an open question (H3).
- **Recipe scraps:** guaranteed, 1 to 2 per boss (a clue for any undiscovered dish).

### 5.2 Stat sheets

HP is about 5 to 7 times a regular monster of the same level; attack about 1.2 to 1.3 times.

| # | Boss | Zone | Lv | hp | atk | def | crit | dodge | speed | aggro | leash | int | xp | Respawn |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Snaggletooth, Goblin Chief | Meadow Edge | 7 | 460 | 16 | 7 | 0.08 | 0.05 | 12 | 30 | 90 | 1.8 | 140 | 30 min |
| 2 | Jellyking Plop | Meadow Edge | 8 | 530 | 15 | 8 | 0.03 | 0.02 | 6 | 24 | 70 | 2.2 | 160 | 30 min |
| 3 | Old Red, the Great Fox | Meadow Edge | 8 | 410 | 19 | 6 | 0.15 | 0.20 | 18 | 36 | 110 | 1.4 | 165 | 45 min |
| 4 | Queen Vespa | Whisperwood | 15 | 990 | 30 | 11 | 0.15 | 0.18 | 14 | 36 | 100 | 1.6 | 380 | 60 min |
| 5 | Ashfang, the Pack Lord | Whisperwood | 16 | 1,150 | 32 | 13 | 0.12 | 0.10 | 17 | 40 | 130 | 1.5 | 420 | 60 min |
| 6 | Skarg Eyegouger, Goblin Warchief | Whisperwood | 15 | 1,040 | 29 | 12 | 0.10 | 0.05 | 12 | 34 | 100 | 1.8 | 380 | 60 min |
| 7 | Silkmother Vyra | Whisperwood | 17 | 1,050 | 33 | 12 | 0.10 | 0.12 | 12 | 30 | 90 | 1.7 | 450 | 60 min |
| 8 | Old Tusk, King of the Thornbacks | Whisperwood | 16 | 1,330 | 30 | 20 | 0.06 | 0.02 | 12 | 30 | 100 | 2.0 | 440 | 60 min |
| 9 | Redhand Rafe, Bandit Captain | Riverbend | 12 | 880 | 25 | 12 | 0.15 | 0.12 | 14 | 34 | 100 | 1.6 | 300 | 45 min |
| 10 | Mudclaw, the Crab King | Riverbend | 14 | 1,180 | 25 | 24 | 0.05 | 0.02 | 8 | 22 | 80 | 2.2 | 360 | 45 min |
| 11 | Gar, the Razorfin Tyrant | Riverbend | 16 | 1,050 | 36 | 10 | 0.18 | 0.20 | 18 | 24 | 50 | 1.3 | 420 | 60 min |
| 12 | Brakka Skullsplitter, Orc Chieftain | Old Grove | 24 | 1,950 | 46 | 26 | 0.10 | 0.03 | 11 | 36 | 110 | 2.0 | 900 | 90 min |
| 13 | Sir Aldric, the Hollow Knight | Old Grove | 27 | 1,870 | 48 | 38 | 0.08 | 0.00 | 9 | 28 | 80 | 2.2 | 1,000 | 90 min |
| 14 | The Lanternbearer | Old Grove | 23 | 1,340 | 42 | 8 | 0.12 | 0.30 | 15 | 36 | 100 | 1.5 | 760 | 90 min |
| 15 | Grogg, the Moss Troll | Old Grove | 26 | 2,110 | 47 | 28 | 0.06 | 0.00 | 9 | 30 | 90 | 2.4 | 1,000 | 90 min |
| 16 | Skarn, the Barrow Warden | Old Grove | 29 | 2,010 | 52 | 26 | 0.10 | 0.05 | 10 | 34 | 90 | 2.0 | 1,150 | 90 min |

### 5.3 Mechanics

| # | Boss | Escort | Mechanics |
|---|---|---|---|
| 1 | Snaggletooth | 2 Goblin Scouts | **Summon:** at 50% HP, 2 more Goblin Scouts (once). Fights from the middle of his burrow, so the escorts must be handled first. |
| 2 | Jellyking Plop | none | **Split:** at 70% and 40% HP, 2 Slimelets each time (Meadow Slime stats ×0.6, no drops except gel 30%). A slow, forgiving first boss. |
| 3 | Old Red | none | **Pounce** opens the fight. **Vanish:** at 66% and 33% HP it is untargetable for 3 s, then returns with another Pounce. |
| 4 | Queen Vespa | none | **Sting.** **Summon:** 2 Giant Wasps every 20 s (max 4 alive). **Frenzy:** below 40% HP, attack interval 25% shorter. |
| 5 | Ashfang | none | **Pack Bond, Bite, Ambush** on the lowest-HP adventurer. **Howl** at 75%, 50% and 25% HP: 1 Grey Wolf each time. |
| 6 | Skarg | 2 Goblin Slingers, 1 Goblin Shaman | **War Cry** every 12 s (goblins +15% attack for 6 s). **Blast:** every 15 s a bomb on the lowest-HP adventurer, 120% attack. |
| 7 | Silkmother Vyra | none | **Sting, Web.** **Summon:** 3 Spiderlings (Giant Spider stats ×0.35) at 66% and 33% HP. |
| 8 | Old Tusk | none | **Charge** opens the fight. **Phase 50% HP:** after a 5 s wind-up, a second charge for ×2 damage in a line (the party can step aside in the real game; offline, it hits the front adventurer). High defence. |
| 9 | Redhand Rafe | 2 Bandit Thugs, 1 Bandit Poacher | **Dirty Trick.** **Phase 50% HP:** smoke bomb, Slows the whole party for 4 s. |
| 10 | Mudclaw | none | **Harden** twice (75% and 40% HP). **Crush:** every 4th attack deals ×1.5 and applies Bleed. **Summon:** 2 River Crabs at 50% HP. |
| 11 | Gar | none | **Water Dash, Bite.** **Dive** at 50% HP: untargetable for 4 s, then returns with a ×1.6 hit. Only reachable near the water. |
| 12 | Brakka | 2 Orc Grunts, 1 Orc Warcaller | **Warband, War Cry** every 12 s, **Maul**, **Enrage** below 30% HP. |
| 13 | Sir Aldric | none | **Harden, Daze.** **Reassemble:** rises once at 30% HP with 40% HP back. **Summon:** 2 Barrow Skeletons at 60% HP. |
| 14 | The Lanternbearer | none | **Daze.** **Lantern Pulse:** every 12 s, 60% attack to every adventurer and Slow for 3 s. **Summon:** 2 Grove Wisps at 50% HP. |
| 15 | Grogg | none | **Regeneration:** heals 1.5% max HP per second; it stops for 6 s if it takes 15% of its max HP within 3 s (burst it). **Maul, Enrage.** |
| 16 | Skarn | none | **Summon:** 2 Barrow Skeletons every 20 s (max 4). **Bone Ward:** takes 40% less damage while 3 or more skeletons are alive. **Death Cloud:** Poison pulse every 8 s (like Spore Cloud). |

### 5.4 Loot

"Guaranteed" drops have 100% chance. "Chance" drops are rolled independently. **NEW** marks a new ingredient (section 7.3). Every boss also drops `recipe_scrap` ×1 to 2 (Snaggletooth, Jellyking and Old Red ×1; the rest ×2) and its Trophy.

| # | Boss | Guaranteed | Chance | Trophy |
|---|---|---|---|---|
| 1 | Snaggletooth | `gold` 40 to 60 · `goblin_ear` (1 to 2) | `rusty_iron` 80% (2 to 4) · `potato` 90% (3 to 5) · `onion` 70% (2 to 3) · `carrot` 70% (2 to 3) · `apple` 70% (2 to 4) | Snaggletooth's Tooth |
| 2 | Jellyking Plop | `slime_gel` (5 to 8) · `slime_core` (2) | `bramble_berry` 60% (3 to 5) | Jelly Crown |
| 3 | Old Red | `fox_pelt` (2) · `rabbit` (2 to 3) | `wood_pigeon` 60% (2) · `thyme` 50% (2 to 3) | Old Red's Brush |
| 4 | Queen Vespa | `royal_jelly` **NEW** (1 to 2) · `honey` (3 to 5) · `wasp_stinger` (3) | none | Queen Vespa's Comb |
| 5 | Ashfang | `wolf_pelt` (2) · `wolf_fang` (3) · `ashfang_pelt` | `deer` 30% (1) | Ashfang's Hide |
| 6 | Skarg | `gold` 120 to 180 · `goblin_ear` (3) · `rusty_iron` (6) | `honey` 40% (1 to 2) · `wild_garlic` 60% (2 to 3) | Warchief's Banner |
| 7 | Silkmother Vyra | `spider_silk` (4 to 6) | `chanterelle` 50% (2 to 3) · `cep` 40% (1 to 2) | Silken Cocoon |
| 8 | Old Tusk | `thornback_haunch` (3 to 4) · `boar_tusk` (2) | `golden_boar` 70% (1) · `apple` 50% (2 to 3) | Old Tusk's Tusk |
| 9 | Redhand Rafe | `gold` 100 to 160 · `outlaw_badge` · `rusty_iron` (5) | `deer` 60% (1 to 2) · `honey` 80% (2 to 3) | Rafe's Red Glove |
| 10 | Mudclaw | `river_crab` (3 to 5) · `king_crab_claw` **NEW** (1 to 2) · `crab_shell` (4) | `crayfish` 60% (3 to 5) | Crab King's Claw |
| 11 | Gar | `trout` (3 to 4) · `river_perch` (2 to 3) · `pike_roe` **NEW** (1 to 2) · `pike_fin` (3) | none | Gar's Fin |
| 12 | Brakka | `gold` 300 to 450 · `orc_tusk` (3) · `orc_hide` (2) · `chieftain_blade` · `boar_belly` (2) · `boar_chop` (2) | `golden_boar` 40% (1) | Brakka's Skullsplitter |
| 13 | Sir Aldric | `grave_plate` (3) · `bone_dust` (4) · `hollow_crest` | `moonleaf` 40% (1) | Aldric's Helm |
| 14 | The Lanternbearer | `wisp_nectar` (3 to 4) · `wisp_dust` (4) · `lantern_core` | `moonleaf` 50% (1 to 2) | Everburning Lantern |
| 15 | Grogg | `troll_haunch` **NEW** (2 to 3) · `troll_hide` (2) · `gnarl_heartwood` (2) | `bear_haunch` 50% (1 to 2) · `ironbark` 60% (2 to 3) | Grogg's Club |
| 16 | Skarn | `bone_dust` (6) · `warden_sigil` · `truffle` (1 to 2) · `wraith_ectoplasm` (2) | `moonleaf` 80% (2) | Skarn's Skull |

---

## 6. World bosses (5)

### 6.1 Rules (proposed, needs the user's approval; Open Decisions H4)

A world boss is a **server event**, not a lair. Because each player normally has one party out at a time, a world boss is built to be fought by **several players' parties at once**.

- **Spawn:** on a server timer (every 3 to 6 real hours per boss, staggered). An announcement appears on the map and in Emberhollow. It stays for a **20-minute window**; if it is not killed, it leaves and the timer restarts.
- **Joining:** any player with an available party can send it. Recommended: three to six parties, each with an average level close to the boss's level. Level recommendations are not tuned (Section 2 of Hearthbound 14).
- **No offline fights:** world bosses are never targeted by offline expeditions.
- **Rewards by contribution** (damage dealt plus healing and soup support), so nobody races for a kill and nobody can steal loot:
  - **Participation** (1% or more): everyone rolls the participation table.
  - **Contributor** (5% or more): also rolls the contributor table, and receives the Trophy.
  - **Top 3:** also rolls the top-3 table (extra of the rarest items).
- **Soft enrage:** after 8 minutes of fighting, the boss's attack rises 5% every 30 seconds, so a weak group is pushed to retreat rather than stall.
- **Knockdown:** an adventurer who is knocked down is out for the rest of the fight (the existing 10 minutes of recovery still applies; soups cut it as today).
- **Leash:** the boss never resets for a retreating party; it keeps whatever damage it took, so parties can chip in over the 20 minutes.
- **Quality:** ingredient drops use the level rule in section 7.1, plus 1 star for world bosses (capped at 5).
- **Shared by the Vale:** these bosses belong to the Vale but can appear in a different zone's lair, as listed.

### 6.2 Stat sheets

HP is far above any mini boss (about 20 to 90 times a regular monster of its level), so one party cannot solo it.

| # | World boss | Zone | Lv | hp | atk | def | crit | dodge | speed | aggro | int | xp (split by share) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | **Mother Briar**, the Thorn Queen | Meadow Edge | 14 | 8,000 | 30 | 20 | 0.05 | 0.00 | 5 | 40 | 2.5 | 2,500 |
| 2 | **Hollowhorn**, the Wild Hunt Stag | Whisperwood | 22 | 14,000 | 44 | 22 | 0.12 | 0.15 | 18 | 44 | 1.8 | 4,500 |
| 3 | **Old Snapjaw**, the River Titan | Riverbend | 22 | 18,000 | 40 | 48 | 0.04 | 0.00 | 5 | 20 | 2.8 | 5,000 |
| 4 | **Thornfather**, the Elder Treant | Old Grove | 32 | 26,000 | 62 | 40 | 0.05 | 0.00 | 7 | 40 | 2.6 | 9,000 |
| 5 | **Gorgrim Ironjaw**, the Orc Warlord | Old Grove (war camp event) | 38 | 40,000 | 80 | 52 | 0.12 | 0.03 | 10 | 50 | 2.2 | 14,000 |

### 6.3 Mechanics

| # | Boss | Mechanics |
|---|---|---|
| 1 | Mother Briar | **Thorns** (reflects 15% of damage, up to 12 per hit). **Root Snare:** every 12 s, three random adventurers are Staggered and Slowed for 4 s. **Bramble Burst:** every 20 s, a Poison pulse of 80% attack to everyone. **Summon:** 6 Bramble Slimes at 66% and 33% HP. A gentle introduction to world bosses: it is slow and low-level. |
| 2 | Hollowhorn | **Wild Hunt:** at 75%, 50% and 25% HP it calls 3 Grey Wolves and, at 25%, a Dire Wolf. **Antler Charge:** every 15 s, a line attack of ×2.2 that Staggers whoever it hits. **Moonlit:** at 50% HP it is untargetable for 5 s and heals 5%. Fast, so its aggro range is wide. |
| 3 | Old Snapjaw | **Withdraw** at 75%, 50% and 25% HP: defence ×2 for 5 s and heals 3%. **Tidal Slam:** every 14 s, an area attack of 90% attack that Staggers everyone. **Snap:** every 3rd bite ×1.5 and Bleed. **Summon:** 2 Riverbed Terrapins at 66% and 33% HP. The slowest, tankiest boss: a damage race against its Withdraw. |
| 4 | Thornfather | **Thorns**, **Mend** (heals 1% max HP per second while a Gnarlroot Treant is alive). **Summon:** 2 Gnarlroot Treants at 80%, 55% and 30% HP. **Spore Cloud** every 7 s. **Entangle:** every 18 s, the whole party is Slowed for 4 s. Kill the Treants first to stop the healing. |
| 5 | Gorgrim Ironjaw | **A war camp event:** 5 waves of orcs (Grunts and Raiders, then Berserkers and Brutes, then Warcallers), each wave about 2 minutes apart. After wave 5 Gorgrim arrives. **Warband, War Cry** every 10 s (all orcs +15% attack). **Maul** every 3rd hit. **Warlord's Roar:** at 70% and 40% HP, 4 Orc Brutes. **Berserk:** below 30% HP, attack +30% and interval 20% shorter. The Vale's final exam. |

### 6.4 Loot

| # | Boss | Participation (everyone, 1%+) | Contributor (5%+, and the Trophy) | Top 3 (extra) | Trophy |
|---|---|---|---|---|---|
| 1 | Mother Briar | `gold` 150 to 250 · `bramble_berry` (8 to 12) · `apple` (4 to 6) · `briar_thorn` (2) · `recipe_scrap` (2) | `briar_syrup` **NEW** (2 to 3) · `slime_core` (3) | `briar_syrup` +3 | Mother Briar's Bloom |
| 2 | Hollowhorn | `gold` 300 to 500 · `deer` (2) · `spectral_antler` (1) · `recipe_scrap` (2) | `hollowhorn_loin` **NEW** (2 to 3) · `wolf_pelt` (3) | `hollowhorn_loin` +2 · `spectral_antler` +2 | Hollowhorn's Crown |
| 3 | Old Snapjaw | `gold` 300 to 500 · `river_crab` (6 to 8) · `crayfish` (6 to 10) · `terrapin_shell` (4) · `recipe_scrap` (2) | `snapjaw_meat` **NEW** (2 to 3) · `titan_egg` **NEW** (1 to 2) · `titan_plate` (1) | `titan_egg` +2 · `snapjaw_meat` +2 | Old Snapjaw's Shell |
| 4 | Thornfather | `gold` 600 to 900 · `truffle` (1 to 2) · `ironbark` (4 to 6) · `recipe_scrap` (3) | `elder_sap` **NEW** (2 to 3) · `elder_bark` (1 to 2) · `moonleaf` (3 to 4) | `elder_sap` +3 · `truffle` +2 | Thornfather's Heartwood |
| 5 | Gorgrim Ironjaw | `gold` 1,000 to 1,600 · `boar_belly` (3) · `boar_chop` (3) · `rusty_iron` (10) · `recipe_scrap` (3) | `orc_grog` **NEW** (3 to 4) · `golden_boar` (2) · `ironjaw_plate` (1) | `orc_grog` +3 · `golden_boar` +2 | Gorgrim's Iron Jaw |

---

## 7. Loot index

### 7.1 Drop kinds and quality

Drop kinds in `Monsters.luau` today: `Ingredient` (party bag), `Material` (crafting, P9) and `Consumable` (`recipe_scrap`). This doc needs **two more**:
- **`Gold`:** a gold amount added to the party's take. Humanoid monsters and bosses drop it. It is modest by design (a Goblin Scout drops 2 to 5 g next to a 14 to 38 g tier 1 dish) and is not tuned (Open Decisions H2).
- **`Trophy`:** a unique tavern decoration (Open Decisions H3).

**Ingredient quality from a monster:** `clamp(1 + floor(level / 5), 1, 5)`, as in the code today.

| Monster level | Stars |
|---|---|
| 1 to 4 | 1 |
| 5 to 9 | 2 |
| 10 to 14 | 3 |
| 15 to 19 | 4 |
| 20 and above | 5 |

Bosses get **+1 star (proposed, capped at 5)**.

### 7.2 Ingredients: where each comes from

Market staples (salt, sugar, vinegar, pepper, oil, butter, milk, water, flour, egg) are omitted. Gathering nodes are the main source of every ingredient; monsters and bosses add second sources.

| Ingredient | Nodes | Monsters and bosses |
|---|---|---|
| `thyme` | meadow_herbs | Goblin Shaman, Old Red |
| `wild_garlic` | meadow_herbs | Goblin Shaman, Skarg |
| `bramble_berry` | meadow_herbs | Bramble Slime, Jellyking, Mother Briar |
| `sorrel`, `elderflower` | meadow_herbs | none |
| `wild_parsnip` | field_roots | none |
| `hazelnut` | hazel_thicket | none |
| `rabbit` | meadow_warren | Poacher, Old Red |
| `wood_pigeon` | meadow_warren | Old Red |
| `apple` | apple_tree | Goblins, Sapling Treant, Snaggletooth, Old Tusk, Mother Briar |
| `apple_wood` | apple_tree | none |
| `potato`, `onion`, `carrot` | Farmer's cart | Goblins, Snaggletooth |
| `slime_gel` | none | All five slimes, Jellyking |
| `chanterelle` | mushrooms | Sporeling, Silkmother |
| `cep` | mushrooms | Silkmother |
| `honey` | beehive | Giant Wasp, Queen Vespa, Skarg, Rafe |
| `oak_wood` | oak_tree | Sapling Treant |
| `deer` | deer_trail | Poacher, Ashfang, Rafe, Hollowhorn |
| `pheasant`, `pheasant_egg` | pheasant_brush | none |
| `sloe` | blackthorn | none |
| `trout` | fishing_spot | Razorfin Pike, Gar |
| `crayfish` | fishing_spot | Mudclaw, Old Snapjaw |
| `river_perch` | fishing_spot | River Otter, Razorfin Pike, Gar |
| `river_crab` | none | River Crab, Mudclaw, Old Snapjaw |
| `watercress`, `wild_mint` | watercress_bed | none |
| `truffle` | truffle_patch | Spore Slime, Gnarlroot, Skarn, Thornfather |
| `golden_boar` | boar_wallow | Old Tusk, Brakka, Gorgrim |
| `boar_chop`, `boar_belly` | butchering a golden boar | Orcs, Brakka, Gorgrim |
| `lake_eel` | black_lake | none |
| `moonleaf` | moonleaf_glade | Elder Tortoise, Hollow Wraith, Aldric, Lanternbearer, Skarn, Thornfather |
| `ironbark` | ironbark_tree | Gnarlroot Treant, Grogg, Thornfather |
| `wisp_nectar` | none | Grove Wisp, Lanternbearer |
| `bear_haunch` | none | Mossback Bear, Grogg |
| `thornback_haunch` | none | Thornback Boar, Old Tusk |
| `terrapin_egg` | none | Riverbed Terrapin |

### 7.3 New ingredients (12 in total)

Add these to Recipe Book 1. **2** come from Hearthbound 14 (`thornback_haunch`, `terrapin_egg`) and **10** are new here, all boss trophies. No dish uses them yet; dishes for them can be written after the recipe books are handed over (Open Decisions D1). This would take the ingredient total from 137 to **149**.

| id | Name | Category | Tier | Flavour | Value | Source | Notes |
|---|---|---|---|---|---|---|---|
| `thornback_haunch` | Thornback Haunch | Meat | 2 | um 6, fa 3, sw 0.5 | 14 | Thornback Boar, Old Tusk | tough 0.6 (HB14) |
| `terrapin_egg` | Terrapin Egg | Egg | 2 | um 4, fa 3, sa 1 | 6 | Riverbed Terrapin | EGG (HB14) |
| `royal_jelly` | Royal Jelly | Sweetener | 3 | sw 7, fa 2, ar 4, um 1 | 30 | Queen Vespa | burns ×2 like honey |
| `king_crab_claw` | King Crab Claw | Shellfish | 3 | um 7, sw 3.5, sa 2 | 34 | Mudclaw | |
| `pike_roe` | Razorfin Roe | Egg | 3 | sa 3, um 6, fa 2 | 28 | Gar | best served raw |
| `troll_haunch` | Troll Haunch | Meat | 3 | um 7, fa 3 | 32 | Grogg | tough 0.85, needs a very long simmer |
| `briar_syrup` | Briar Syrup | Sweetener | 3 | sw 8, so 3, ar 4 | 24 | Mother Briar | |
| `hollowhorn_loin` | Spirit Venison Loin | Meat | 3 | um 8, fa 2, ar 2 | 60 | Hollowhorn | tender, cook rare |
| `snapjaw_meat` | Snapjaw Meat | Meat | 3 | um 8, fa 3 | 55 | Old Snapjaw | tough 0.7 |
| `titan_egg` | Titan Egg | Egg | 3 | um 5, fa 5, sa 0.5 | 45 | Old Snapjaw | EGG |
| `elder_sap` | Elder Sap | Sweetener | 3 | sw 6, ar 6, um 1 | 50 | Thornfather | |
| `orc_grog` | Orc Grog | Liquid | 3 | he 3, ar 4, sw 2, um 1 | 30 | Gorgrim | a pot liquid; needs the "any liquid" change in Recipe Book 1, section 6 |

### 7.4 Crafting materials (46 in total)

Materials go to `profile.materials` for the Blacksmith and crafting (P9). Each needs a display name in the `materials` table in `Monsters.luau`.

| Group | Materials | Count |
|---|---|---|
| **Built** (code today) | `slime_core`, `wolf_pelt`, `wolf_fang`, `wasp_stinger`, `crab_shell` | 5 |
| **Hearthbound 14** | `moth_dust`, `fox_pelt`, `beetle_shell`, `moss_clump`, `bark_plate`, `boar_tusk`, `owl_feather`, `otter_pelt`, `dragonfly_wing`, `terrapin_shell`, `wisp_dust`, `spore_core`, `bear_pelt`, `tortoise_shell` | 14 |
| **New: regular monsters** | `rusty_iron` (goblins, outlaws, orcs, skeletons), `goblin_ear`, `outlaw_badge`, `spore_cap`, `spider_silk`, `bat_wing`, `treant_bark`, `pike_fin`, `bone_dust`, `orc_tusk`, `orc_hide`, `orc_horn`, `wraith_ectoplasm`, `gnarl_heartwood`, `dire_pelt`, `grave_plate` | 16 |
| **New: mini bosses** | `ashfang_pelt`, `chieftain_blade`, `hollow_crest`, `lantern_core`, `troll_hide`, `warden_sigil` | 6 |
| **New: world bosses** | `briar_thorn`, `spectral_antler`, `titan_plate`, `elder_bark`, `ironjaw_plate` | 5 |

Total: 5 + 14 + 16 + 6 + 5 = **46**. (This doc adds 27 on top of the 19 already counted.)

### 7.5 Gold, recipe scraps and trophies

- **Gold** comes from Humanoids and all bosses (section 4 and 5 tables). Rough range per regular monster: level × 0.6 to level × 1.4. A mini boss pays 40 to 450 g and a world boss 150 to 1,600 g.
- **Recipe scraps** (`recipe_scrap`): every monster 8 to 12%, every mini boss 1 to 2 guaranteed, every world boss 2 to 3 guaranteed.
- **Trophies:** 21 in total (16 mini, 5 world), listed in sections 5.4 and 6.4.

---

## 8. Counts

| Item | Count |
|---|---|
| Regular monsters | 44 (4 built, 16 in Hearthbound 14, 24 new) |
| Mini bosses | 16 |
| World bosses | 5 |
| Huntable animals | 5 |
| Fish | 4 |
| Ambient wildlife kinds | 14 |
| Gathering nodes | 5 + 6 + 2 + 5 existing or planned = 18 (Meadow Edge 5, Whisperwood 6, Riverbend 2, Old Grove 5) |
| Lairs and boss sites | 21 |
| New ingredients (Vale) | 12 (ingredient total 137 to 149) |
| Crafting materials | 46 |
| Trophies | 21 |
| New traits | 13 (on top of Hearthbound 14's 19) |
| New drop kinds | 2 (`Gold`, `Trophy`) |

---

## 9. Suggested build order for Claude Code

1. **Data only:** all 44 regular monsters (stats and drops), the new nodes, Old Grove filled, caps and weights. Traits switched off. The Vale is playable and fully populated.
2. **New drop kinds:** `Gold` and `Trophy`, plus the 12 new ingredients and 41 new materials in the data modules.
3. **Traits in stages** (Hearthbound 14, section 3.3), then the 13 new traits: status on hit first, groups and area effects last.
4. **Lairs and mini bosses:** a "Lair" focus, boss spawns with escorts, respawn timers, the boss building blocks.
5. **World boss events:** the server timer, the join window, contribution tracking and contribution-based loot. This is the largest new system, so it comes last.
6. **Dishes for the new ingredients:** after the recipe books are handed over (D1).

---

## 10. Open questions

All questions are in **Hearthbound 11 - Open Decisions, section H**, with suggested defaults. The main ones: approve the new monsters (H1), the new `Gold` and `Trophy` drop kinds (H2, H3), the world boss design (H4), mini boss lairs and respawns (H5), and the 10 new boss ingredients (H6).
