# Hearthbound

Roblox tavern + adventurer-expedition game. See [ARCHITECTURE.md](ARCHITECTURE.md).

## Setup

```
rokit install      # rojo 7.4.4, wally, luau-lsp, luau
wally install      # ProfileStore -> ServerPackages/
rojo serve         # then Connect in the Rojo Studio plugin
```

Game Settings → Security: enable **Studio Access to API Services** to test real saving
(otherwise ProfileStore falls back to a mock store and nothing persists between sessions).
Game Settings → Places: set **Max Players = 6**.

Logic tests (no Studio needed): `luau tests/cook.test.luau`, `luau tests/adv.test.luau`, `luau tests/migration.test.luau`

## How to test P1–P3 in Studio

**P1: hub, plots and saving**
1. Press Play. Output shows `[Hearthbound] 7 services started` and no errors.
2. You spawn in the Town Square (fountain). Check the layout: the Waygate arch is north, the Guild Hall and Old Library are east, the Market stalls and Blacksmith are west, and 6 fenced plots are south along the tavern street.
3. Walk to a plot sign and hold **E** on "Claim Tavern". A tavern appears with a kitchen line at the back and the sign shows your name. Claiming a second plot is refused.
4. With API access on, note your gold, buy something, stop, and Play again. The gold and pantry should persist.

**P2: cooking**
5. At the Market (west), use **Shop** to buy Salt, Oil, Butter, Pepper, 1 Whole Rabbit, 2 Potatoes, 1 Carrot and 1 Onion.
6. In your tavern, open **Cook** at any station. The Kitchen UI opens.
7. Tap the Whole Rabbit in the Pantry to move it to the Counter, select it, then **Butcher** it into 2 loins and 2 legs.
8. On the Stove Pan, press **Add Oil** and set Heat to about 75%. Wait until the temperature is above 180 °C, then select a loin and press **→ Stove Pan**. The pan glows, the food darkens, and smoke appears if it burns.
9. Watch the core temperature. Move the loin **Back to counter** once its stage reaches Medium (carryover continues). Season it with Salt and Butter, and use **Taste** to get feedback.
10. Take some Meadow Thyme if you have it. Otherwise skip the garnish. Add the loin to the plate, press **Plate It!**, place it in the centre, and **Serve!**. The grade stamp reveals the result with a score breakdown and value.
11. Pot test: **Fill Water**, add Salt to the pot, set Heat to about 50% (simmer, below 100 °C). Dice a potato, carrot and onion with the rhythm minigame (tap CHOP, Space or gamepad A as the ring lands). Move them into the pot and simmer until Done. Then select the pot and choose **Plate everything in it**.
12. Check the faults: a cold or dry pan says "stuck", oil above about 205 °C shows "fat smoking!", and boiling hard instead of simmering gives a rustic result with a hint.

**P3: discovery and journal**
13. A correct dish shows **NEW RECIPE DISCOVERED**. Press **J** to see it in the Journal with best grade, mastery and notes.
14. A near-miss shows a rustic name, a hint, and a "New clue". The Journal lists it as ??? with the clue.
15. At the Old Library (east), use **Browse Books** and read a book (costs gold). A clue is added to the Journal.
16. At the Market's **Sell** tab, sell a dish. Gold goes up.

## How to test Step 0 + P4 in Studio

**Step 0: prep**
1. Press Play. Output shows `[Hearthbound] 10 services started` with no errors. A **Debug** button (or F8) appears in the HUD; it only exists in Studio.
2. If you saved in P1–P3, check your old pantry is still there and selling, taking and storing items works. This confirms the v1 → v2 migration gave every stack an id.
3. In Debug, set Quantity 3, Quality 5, Freshness 40, then tap **Thyme**. The Pantry shows 3 thyme at ★★★★★, about 40% fresh. Tap **Apple Wood** to get wood.
4. **Unlock all stations** rebuilds your tavern with the Oven, Fryer, Smoker and Second Stove. **Reveal journal** fills the Journal, and **Reset journal** empties it. **+5000 gold** works.
5. Cook and serve any dish, then sell it. Nothing should error; the new dish fields `platedAt` and `servedTemp` are stored.

**P4: guild and party**
6. Walk to the Guild Hall (east) and use **Recruit Board**. You see 4 candidates with rarity, class, stats, traits, fee and wage, plus a "New recruits in mm:ss" timer. Use Debug **Re-roll recruits** to see another set.
7. Hire 2 or more. Each one joins your party (up to 4) and arrives wearing their class kit. Rejoining within the same 20 minutes shows the same board, with hired candidates marked "Hired".
8. Press **P** (or the Party HUD button) to open the Party panel. Check:
   - the roster list;
   - the detail view: XP bar, stats, derived stats, gathering skills, needs, traits;
   - **Benched / In party** toggles membership, and a 5th member is refused.
9. Use Debug **+5000 adventurer XP**. Adventurers level up and show "★ level-up". Spend stat points with **+**, then choose a perk from the 3 options (offered at levels 5, 10, ...).
10. At the Guild's **Quartermaster** tab, buy a Copper Ring, then equip it to Accessory 1 or 2 from the gear bag. **Unequip** returns it to the bag. Moving gear from one adventurer to another works.

**P4: Thornwood Vale and expeditions**
11. At the Waygate (north), use **Enter Thornwood Vale** (F). You arrive at the south arrival arch. Check:
    - zones with tinted ground: Meadow (south), Whisperwood (west), Riverbend (east, with the river and a bridge), Old Grove (north, with the lake and the stone circle);
    - signposts;
    - the lighting and fog change as you walk between zones.
    Use **Return to Emberhollow** at the arch to go back.
12. Cook a dish or two first (rations). At the Waygate use **Expedition**: pick Meadow Edge, focus Forage, toggle a ration, then **Dispatch!**. Old Grove is greyed out ("opens in P9").
13. Enter the Vale and watch the pawns (coloured blocks with name and state labels):
    - they walk to the zone, then Seek → ToNode → Gather;
    - a gathered bush fades and regrows after about 75 s;
    - in Riverbend they cross the river on the bridge, not through the water.
    The HUD line under your gold shows the party status.
14. Reopen the Expedition panel to see live members (state, stamina, hunger, morale, the "fed" buff after eating), carried items with stars, weight against capacity, and the log.
15. **Recall** from the panel, or from your tavern's **Scrying Table** ("Recall Party"). The pawns walk back to the arch, then a toast reports the items stored and the XP gained. The Pantry now holds the foraged ingredients (thyme, wild garlic, berries, wood) as new stacks, and uneaten rations are back in your dishes.
16. Cook a newly possible dish, for example Herb Potatoes or Garlic Rabbit with the foraged herbs and garlic.
17. Dispatch again and leave the game mid-trip, then rejoin. The toast says the party came back and its bag is in your pantry. (Offline gathering is P8.)
18. While the party is out you can't change its members' equipment or party membership, and a second Dispatch is refused.
19. The Blacksmith (west) prompt says crafting opens in Phase 9.

## Adding art

All art ids live in `src/shared/Data/Assets.luau`; every id is 0 by default, which means greybox.

1. Upload a model (or a mesh) owned by you or your group.
2. Put its id in the matching entry, for example `Props.Fountain = 1234567890` or `Stations.Pan = { id = 123, kind = "Mesh", texture = 456 }`. Food goes in `FoodOverrides`, for example `rabbit_loin = { Whole = 123 }`.
3. Play. Output prints `[AssetLoader] n/n assets ready`, and the art replaces the greybox, scaled to the same footprint. A failed id prints a warning and keeps the greybox.

Station art can include a part named `Glow` to use as the heat plate. Food art browns by tint, so textured food needs a SurfaceAppearance.
