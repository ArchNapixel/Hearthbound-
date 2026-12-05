# Hearthbound Recipe Book, Part 3: Thornwood Vale (66 dishes)

Notation and numeric rules are in Part 2. Ingredients are in Part 1.

## Existing dishes (26, keep the ids)

These stay exactly as they are in `Dishes.luau`, with three fixes:
- Remove the garnish fields (plating is removed).
- Add the missing liquid component to `herb_potatoes` and `bramble_compote`.
- Change the honey in `honey_venison` and the apple in `roast_boar` from Roast to Bake.

| Tier | Dishes |
|---|---|
| T1 (10) | seared_rabbit, root_stew, fried_egg, herb_potatoes, rabbit_stew, garlic_rabbit, bramble_compote, apple_crumble, meadow_salad, fried_rabbit |
| T2 (11) | butter_mushrooms, mushroom_soup, venison_steak, venison_braise, honey_venison, pan_trout, crayfish_boil, smoked_trout, watercress_soup, honey_cake, crab_cakes |
| T3 (5) | truffle_eggs, roast_boar, smoked_eel, grove_stew, venison_rare_truffle |

Rewrite the hints that mention a garnish:
- `seared_rabbit` hint 3: "Butter to finish, and a little pepper."
- `herb_potatoes` hint 3: "Butter and fresh herbs, stirred in after cooking." (The herb is a real component, not a garnish.)
- `butter_mushrooms` hint 3: "Salt them only once they've browned."
- `venison_steak`: no change needed.
- `pan_trout` hint 3: keep it.
- `roast_boar` hint 3: "Salt the crackling well."

## New dishes (40)

### Tier 1: Meadow Edge (13)

| id | Name | T | Components | Season | °C | Rustic | Clue |
|---|---|---|---|---|---|---|---|
| `seared_pigeon` | Seared Wood Pigeon | 1 | `wood_pigeon` Sear Rare crust 0.8 | S1 B0.7 P0.3 | 58 | Leathery Pigeon | "Pigeon is lean and dark - treat it like a tiny steak." |
| `pigeon_bramble` | Pigeon with Bramble Glaze | 1 | `wood_pigeon` Sear Medium crust 0.7 · `bramble_berry` Saute Done | S0.8 B0.5 | 58 | Sticky Pigeon | "The berries go into the same pan once the bird is resting." |
| `honey_parsnips` | Honey-Roasted Parsnips | 2 | `wild_parsnip` Bake Done crust 0.6 · `honey` Bake | S0.6 B0.6 | 65 | Charred Parsnips | "Honey goes on late or it burns black." |
| `parsnip_veloute` | Parsnip & Thyme Velouté | 1 | `wild_parsnip` Simmer Done · `thyme` Simmer · **Milk** Simmer | S1 B0.5 | 70 | Thin Parsnip Soup | "Dice the parsnip small and let the milk barely tremble." |
| `toasted_hazelnuts` | Honey-Toasted Hazelnuts | 2 | `hazelnut` Saute Done crust 0.6 · `honey` Saute | S0.3 | 40 | Scorched Nuts | "A dry, medium pan; keep them moving." |
| `elderflower_fritters` | Elderflower Fritters | 1 | `elderflower` Fry · **any Grain** Fry · **any Egg** Fry | Su0.8 | 50 | Soggy Flower Fritters | "A light batter and very hot oil, a few at a time." |
| `elderflower_posset` | Elderflower Posset | 2 | **Milk** Simmer · `elderflower` Simmer · `honey` Simmer | — | 30 | Curdled Posset | "Never let it boil, or the cream splits." |
| `bramble_apple_crumble` | Bramble & Apple Crumble | 1 | `bramble_berry` Bake Done · `apple` Bake Done · **any Grain** Bake Done crust 0.6 | Su0.8 B0.8 | 55 | Purple Mush Bake | "The berries bleed into the apple. That's the point." |
| `honey_baked_apples` | Baked Honey Apples with Hazelnuts | 2 | `apple` Bake Done · `honey` Bake · `hazelnut` Bake | B0.5 | 50 | Collapsed Apples | "Whole apples, the nuts and honey stuffed inside." |
| `thyme_rabbit_roast` | Roast Rabbit Loin with Thyme | 1 | `rabbit_loin` Roast Medium crust 0.6 · `thyme` Raw | S1 B0.5 | 60 | Dry Roast Rabbit | "Roast, don't sear - then fresh thyme over the top." |
| `rabbit_pie` | Meadow Rabbit Pie | 1 | `rabbit_leg` Simmer Done tender · `carrot` Simmer Done · **any Grain** Bake Done crust 0.6 · **Water** Simmer | S1.2 P0.3 | 68 | Soggy-Bottom Rabbit Pie | "Stew the filling first; the pastry only needs the oven." |
| `meadow_jelly` | Meadow Slime Jelly with Berries | 1 | `slime_gel` Simmer Done · `bramble_berry` Raw · **Water** Simmer | Su0.3 | 15 | Wobbly Goo | "Serve it cold - the berries go on fresh." |
| `sorrel_soup` | Sorrel & Potato Soup | 1 | `sorrel` Simmer · `potato` Simmer Done · `onion` Simmer Done · **Water** Simmer | S1 B0.5 | 68 | Sour Potato Water | "Sorrel turns olive-green in seconds - add it last." |

### Tier 2: Whisperwood & Riverbend (21)

| id | Name | T | Components | Season | °C | Rustic | Clue |
|---|---|---|---|---|---|---|---|
| `hazel_trout` | Hazel-Crusted Trout | 2 | `trout` Roast Done crust 0.6 · `hazelnut` Bake crust 0.5 | S1 B0.5 | 60 | Crumbled Trout | "Crush the nuts fine and press them onto the fish." |
| `sorrel_trout` | Trout with Sorrel | 2 | `trout` Saute Done crust 0.4 · `sorrel` Raw | S1 B1 | 60 | Sour Trout | "Sorrel's sourness does what lemon would." |
| `roast_pheasant` | Roast Pheasant with Apples | 2 | `pheasant_breast` Roast Done crust 0.8 · `apple` Bake Done | S1 B0.7 | 62 | Dry Pheasant | "Apples share the oven tray with the bird." |
| `pheasant_casserole` | Pheasant Leg Casserole | 2 | `pheasant_leg` Simmer Done tender · `cep` Simmer Done · **any Allium** Simmer Done · **Water** Simmer | S1.2 P0.3 | 70 | Stringy Pheasant Stew | "Ceps give the broth its colour." |
| `pheasant_omelette` | Pheasant Egg & Thyme Omelette | 2 | `pheasant_egg` Saute Done · `thyme` Saute | S0.7 B0.7 | 60 | Rubbery Omelette | "Thyme goes into the eggs, not on top." |
| `cep_tart` | Cep & Onion Tart | 2 | `cep` Bake Done · `onion` Bake Done · **any Grain** Bake Done crust 0.6 · **any Egg** Bake | S1 B1 | 55 | Sunken Mushroom Tart | "Egg binds the filling; the pastry wants colour." |
| `seared_ceps` | Seared Ceps with Wild Garlic | 2 | `cep` Sear Done crust 0.7 · `wild_garlic` Raw | S0.8 B0.8 | 60 | Squeaky Ceps | "The garlic is raw, sliced fine over the hot mushrooms." |
| `venison_sloe` | Venison with Sloe Sauce | 2 | `venison_loin` Sear Medium crust 0.8 · `sloe` Saute Done | S1 B0.5 Su0.3 | 58 | Grey Venison in Sour Sauce | "Sloes are harsh alone - a little sugar tames them." |
| `smoked_venison` | Oak-Smoked Venison Loin | 2 | `venison_loin` Smoke Medium | S1 | 50 | Ashy Venison | "Oak, not apple - venison wants the stronger smoke." |
| `venison_cep_saute` | Venison & Cep Sauté | 2 | `venison_loin` Saute Done · `cep` Saute Done · `onion` Saute Done | S1 P0.4 B0.5 | 60 | Grey Venison Hash | "Slice everything thin so it cooks in the same time." |
| `foresters_pie` | Forester's Venison Pie | 2 | `venison_shank` Simmer Done tender · `cep` Simmer Done · **any Grain** Bake Done crust 0.6 · **Water** Simmer | S1.2 P0.3 | 68 | Chewy Venison Pie | "A long simmer before it ever sees pastry." |
| `fried_perch` | Riverbend Fried Perch | 2 | `river_perch` Fry Done crust 0.7 · **any Grain** Fry | S1 | 60 | Greasy Perch | "Fillet, flour, fry - salt it the moment it's out." |
| `perch_mint` | Perch with Mint Butter | 2 | `river_perch` Saute Done crust 0.4 · `wild_mint` Raw | S0.8 B1 V0.3 | 60 | Minty Mess | "Mint and fish - stranger things have worked." |
| `crayfish_bisque` | Crayfish Bisque | 2 | `crayfish` Simmer Done · `carrot` Simmer Done · **Milk** Simmer | S1 P0.3 | 70 | Pink Dishwater | "Mince the shells' meat fine and let the milk take it in." |
| `crab_cress_salad` | River Crab & Watercress Salad | 2 | `river_crab` Boil Done · `watercress` Raw · **Water** Boil | S1 V0.5 | 25 | Soggy Crab Salad | "Boil the crab, let it cool, then dress it sharp." |
| `trout_chowder` | Riverbend Trout Chowder | 2 | `trout` Simmer Done · `potato` Simmer Done · `onion` Simmer Done · **Milk** Simmer | S1.2 P0.3 | 70 | Fishy Milk Soup | "Potatoes first; the trout only needs a few minutes." |
| `moonlit_trout` | Moonlit Smoked Trout | 3 | `trout` Smoke Done · `moonleaf` Raw | S1 | 40 | Ashy Moonleaf Trout | "Smoked trout, crowned with a raw leaf from the Old Grove." |
| `riverbank_salad` | Riverbank Salad | 2 | `watercress` Raw · `pheasant_egg` Boil Done · **Water** Boil | S0.5 V0.5 O0.5 | 20 | Wilted Cress | "Hard-boil the egg; the cress stays raw and peppery." |
| `honey_lacquered_eel` | Honey-Lacquered Eel | 3 | `lake_eel` Roast Done crust 0.7 · `honey` Bake | S0.6 | 60 | Burnt Sticky Eel | "Gut it first. The honey glaze goes on halfway." |
| `eel_stew` | Black Lake Eel Stew | 3 | `lake_eel` Simmer Done · **any Root** Simmer Done · **Water** Simmer | S1 V0.3 | 70 | Oily Eel Stew | "A dash of vinegar cuts the eel's richness." |
| `wisp_cake` | Wisp-Nectar Cake | 3 | **any Grain** Bake Done crust 0.5 · **any Egg** Bake Done · `wisp_nectar` Bake | B0.6 | 35 | Heavy Glowcake | "Like honey cake, but with something stolen from a wisp." |

### Tier 3: Old Grove (6)

| id | Name | T | Components | Season | °C | Rustic | Clue |
|---|---|---|---|---|---|---|---|
| `truffle_mash` | Truffled Potato Mash | 3 | `potato` Boil Done · `truffle` Raw · **Water** Boil | S1 B1.5 | 65 | Gluey Truffle Mash | "Shave the truffle over the mash at the table." |
| `truffle_pheasant` | Pheasant Breast with Truffle | 3 | `pheasant_breast` Sear Medium crust 0.8 · `truffle` Raw | S1 B0.5 | 60 | Dry Truffled Pheasant | "Game and truffle - the Old Grove on a plate." |
| `wisp_glazed_boar` | Wisp-Glazed Golden Boar Chop | 3 | `boar_chop` Sear Done crust 0.8 · `wisp_nectar` Saute | S1 | 62 | Sticky Boar Chop | "The nectar is the glaze - add it to the pan at the very end." |
| `boar_belly_apple` | Golden Boar Belly with Apple | 3 | `boar_belly` Simmer Done tender · `apple` Simmer Done · **Water** Simmer | S1.2 | 70 | Fatty Boar Soup | "Belly needs hours in the pot; apples cut the fat." |
| `mossback_braise` | Mossback Bear Pot Roast | 3 | `bear_haunch` Simmer Done tender · **any Root** Simmer Done · **any Allium** Simmer Done · **Water** Simmer | S1.2 P0.4 | 72 | Tough Bear Stew | "Bear is the toughest meat in the vale. Give it all day." |
| `mossback_pie` | Mossback Haunch Pie | 3 | `bear_haunch` Simmer Done tender · **any Grain** Bake Done crust 0.6 · **Water** Simmer | S1.2 P0.3 | 68 | Jawbreaker Pie | "Braise first, bake after." |
