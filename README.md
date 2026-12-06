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

Logic tests (no Studio needed): `luau tests/cook.test.luau`, `luau tests/adv.test.luau`, `luau tests/combat.test.luau`, `luau tests/migration.test.luau`

## How to test P1–P3 in Studio

**P1: hub, plots and saving**
1. Press Play. Output shows `[Hearthbound] 7 services started` and no errors.
2. You spawn in the Town Square (fountain). Check the layout: the Waygate arch is north, the Guild Hall and Old Library are east, the Market stalls and Blacksmith are west, and 6 fenced plots are south along the tavern street.
3. Walk to a plot sign and hold **E** on "Claim Tavern". A tavern appears with a kitchen line at the back and the sign shows your name. Claiming a second plot is refused.
4. With API access on, note your gold, buy something, stop, and Play again. The gold and pantry should persist.

**P2: cooking**
5. At the Market (west), use **Shop** to buy Salt, Oil, Butter, Pepper, 1 Whole Rabbit, 2 Potatoes, 1 Carrot and 1 Onion.
6. In your tavern, hold **E** on the Stove Pan. The camera moves over the stove (your avatar hides), an instruction line says what to do, a panel is on the right and the ingredients are in the bottom bar. **X** leaves.
7. Hold **E** on the Cutting Board, click the Whole Rabbit in the bottom bar, then press **Butcher**: 2 loins and 2 legs appear in the bar.
8. At the Stove Pan, press **High** (or drag the dial) and wait for the pan glow to turn bright orange. Then click a Rabbit Loin in the bottom bar: it goes straight into the pan (no oiling). The food darkens, and smoke appears if it burns.
9. Watch the loin's colour bar in the right panel. Click the food (or its row) to lift it out once it reaches Medium. Tap **Salt** or **Butter** in the bar to season, and press **Taste** for feedback.
10. Press **Serve** at the stove to serve everything in it (or lift dishes out and plate them at the Pass). The grade stamp reveals the result with a score breakdown and value.
11. Pot test: at the Cutting Board, dice a potato, carrot and onion with the rhythm minigame (tap CHOP, Space or gamepad A as the ring lands). At the Stock Pot, click each one in the bar (the pot fills with water by itself), tap Salt, press **Medium** (simmer, below 100 °C) and wait until Done, then press **Serve**.
12. Check the faults: a cold or dry pan says "stuck", oil above about 205 °C shows "fat smoking!", and boiling hard instead of simmering gives a rustic result with a hint.

**P3: discovery and journal**
13. A correct dish shows **NEW RECIPE DISCOVERED**. Press **J** to see it in the Journal with best grade, mastery and notes.
14. A near-miss shows a rustic name, a hint, and a "New clue". The Journal lists it as ??? with the clue.
15. At the Old Library (east), use **Browse Books** and read a book (costs gold). A clue is added to the Journal.
16. At the Market's **Sell** tab, sell a dish. Gold goes up.

## How to test Step 0 + P4 in Studio

**Step 0: prep**
1. Press Play. Output shows `[Hearthbound] 10 services started` (11 from P5 on) with no errors. A **Debug** button (or F8) appears in the HUD; it only exists in Studio.
2. If you saved in P1–P3, check your old pantry is still there and selling and taking items works. This confirms the v1 → v2 migration gave every stack an id.
3. In Debug, set Quantity 3 and Quality 5, then tap **Thyme**. The Pantry shows 3 thyme at ★★★★★. Tap **Apple Wood** to get wood.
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
15. **Recall** from the panel (since P5 the Scrying Table opens the Overview Map instead). The pawns walk back to the arch, then a toast reports the items stored and the XP gained. The Pantry now holds the foraged ingredients (thyme, wild garlic, berries, wood) as new stacks, and uneaten rations are back in your dishes.
16. Cook a newly possible dish, for example Herb Potatoes or Garlic Rabbit with the foraged herbs and garlic.
17. Dispatch again and leave the game mid-trip, then rejoin. The toast says the party came back and its bag is in your pantry. (Offline gathering is P8.)
18. While the party is out you can't change its members' equipment or party membership, and a second Dispatch is refused.
19. The Blacksmith (west) prompt says crafting opens in Phase 9.

## How to test Step 0 (pawn networking, Party panel) + P5 in Studio

Output should show `[Hearthbound] 11 services started` (MonsterService is new) with no errors.

**Step 0**
1. Dispatch a party and walk into the Vale. Pawns move smoothly (no 4 Hz stutter) and turn to face where they walk. In the Explorer, `Workspace.Vale` has no `Party_…` folder any more: the pawns live in your local `Workspace.FieldClient`. A second test client (Test → Clients and Servers, 2 players) sees the same pawns.
2. With the party out, open the Party panel (P) and scroll the detail view down. The needs bars and XP bar update every second **without** the panel flickering or the scroll jumping. Clicking another adventurer, spending a stat point or equipping gear still rebuilds it.
3. Assets: with every id at 0 everything looks as before. Optional: put any owned model id in `Assets.Props.Pawn` or `Assets.Monsters.Slime` and the field uses it.

**P5: Overview Map**
4. Press **M** (or the Map HUD button). The map shows the Vale: tinted zones with names, roads, the river and bridge (east), the lake and arena (north), and the gold Arch (south). Unexplored areas are dark.
5. Dispatch to Meadow Edge, then open the map. Your adventurers are coloured dots with their initial and an HP bar, moving live. The fog clears around them as they explore, and gathering spots appear as coloured dots once scouted. Leave and rejoin: the explored area is remembered.
6. In your tavern, the **Scrying Table** prompt now says **Overview Map** and opens the same map.
7. Tap open ground in Meadow Edge: a white waypoint appears and the party walks there, then gathers near it. Tap Whisperwood: they walk there and the header switches zone. Tap Old Grove or the river: refused with a toast.
8. Tap a scouted gathering dot: the nearest free adventurer goes to that spot (log: "heads to the marked spot").
9. Focus buttons change what they gather; Stance buttons highlight the current stance.
10. The right panel shows each adventurer's state and HP, the bag with ★ quality per item, weight against capacity, materials, and the log.

**P5: monsters and combat**
11. In Meadow Edge, slimes spawn near the party (at most 4) and nothing spawns near the arch. Within an adventurer's Perception, red monster dots appear on the map. Walk away from the party in the Vale and its slimes still follow the pawns; with no party near, monsters vanish after ~15 s.
12. Debug (F8) → **Spawn Grey Wolf** near your Defensive party. When it attacks, the adventurers fight back: red flashes and damage numbers on hits ("miss" for dodges, yellow "12!" for crits). Killing it logs the drops: wolf pelt/fang appear under Materials.
13. Switch to **Aggressive**: adventurers walk up to monsters they see and attack first. Switch to **Evasive**: when hit, they run instead of fighting. A Coward adventurer never starts a fight and flees early.
14. Debug **Damage party 30** a few times: the HP bars drop; at 0 an adventurer lies down ("Downed (30s)" on the map). A standing ally walks over and revives them after 5 s (log: "revived"); damaging the reviver during those 5 s logs "revive was interrupted" and restarts it. If nobody revives within 30 s they are knocked out: they disappear from the field and the toast says they're injured.
15. Damage until everyone is down: "Your party was wiped out!" Everyone is injured, ~70% of the bag reaches the pantry, and a brown **Lost Pack** stands where they fell (map shows it if a party can see it). Dispatch again within 5 minutes and walk near it: an adventurer loots it.
16. Party panel: the injured adventurer shows a red "injured" badge and an **Injured** section with a countdown. Dispatching with them in the party is refused. Benching them makes the countdown drop to 2/3. Cook a soup or stew (e.g. Hearty Root Stew) and feed it from the Injured section: the time shrinks (more for better grades). Debug **Injure party 2 min / Heal injuries** helps here.
17. Riverbend: river crabs spawn (high defence). Killing one can drop River Crab into the bag, so **Crab Cakes** can now be cooked (Fryer: Debug → Unlock all stations).
18. Recipe scraps sometimes drop ("found a recipe scrap"); read them in the Journal.
19. **Retreat**: everyone stops fighting and walks toward the arch, then goes back to gathering. **Recall**: they walk to the arch and can still be attacked on the way.
20. **Return Scroll**: buy one at the Guild Quartermaster (80g) or Debug **+1 Return Scroll**; the map button shows the count. Using it ends the trip instantly and deposits everything, even mid-fight.
21. Combat-log rule: let a monster hit your party, then within 30 s stop the play session's client (or leave). On a 2-player test the other player still sees your pawns for 30 s; then they vanish. Rejoin: your pantry has the loot (deposited after the 30 s). Leaving with no recent combat deposits immediately, as before.

## How to test the Step 0 fixes + P6 in Studio

Output should show `[Hearthbound] 12 services started` (TavernService is new) with no errors. Claim a plot first. Debug (F8) has a P6 row: **Skip to opening**, **End day (back to prep)**, **Spawn <archetype>** (including the Food Critic) and a reputation box with **Set reputation**.

**Step 0 fixes**
1. Return Scroll: right after a fight the map button refuses ("wait Ns"). Outside combat it shows "Reading... 3s"; a hit on the party during those 3 s cancels it and keeps the scroll. Otherwise the trip ends when the channel completes.
2. Near the river (Riverbend), when a pawn chases or flees from a monster across it, or walks over to revive someone on the other bank, it goes via the bridge, never through water. Near the lake those moves follow the shore.

**P6: the day and the menu**
3. The HUD shows a day line next to the gold panel: `Day 1 · Prep · opens in 3:59`, counting down smoothly.
4. Cook and plate at least one dish so the Journal has it. At the **Menu Board** (just inside the door, text facing the room) press **Set Menu**. Every discovered dish is listed with its fair value and stock. **Add** puts it on the menu (on-menu rows move to the top); a 7th is refused with a toast. −5/−1/+1/+5 change the price; going above fair shows "above fair", and above 1.3× shows "overpriced". The board's text updates with the menu and prices.
5. Debug **Skip to opening**: the toast says the doors are open; the HUD switches to `Open · closes in 7:59`. Reopen the Menu Board: the prices and toggles are locked, with a red notice. With an empty menu the toast warns that no customers will come.

**P6: customers and the Pass**
6. Within ~40 s (or Debug **Spawn Farmer**) a customer walks in at the door, along the front aisle, up the gap beside their table and into their chair facing the table. They never walk through tables or chairs, and their feet are on the ground outside and on the floor inside. Their name and a dark speech bubble float above them, readable through the walls; a long line wraps instead of shrinking the name.
7. Seated, they order: the bubble shows the dish, and the ticket over the Pass lists it with a countdown. Press **F** at the Pass (**Serve Orders**): each order card shows a patience bar, and below it the matching dishes from your stock with a live temperature that drops while you watch (green near the dish's ideal, red when cold).
8. Serve a dish: the customer reacts (bubble + toast with gold, tip, reputation and temperature), eats for 15 s and walks back out the way they came. The card disappears without the panel flickering or scrolling; new orders appear as they come in.
9. Serve a cold dish (plated a few minutes earlier) or one priced well above fair: the reaction is "cold" / "pricey" and reputation drops. Let a customer wait past their patience: "gave up waiting" and a reputation loss.
10. Some customers make a **special request** in vague words ("something rich from the river"): the toast mentions a new Journal clue, and the Pass card lets you serve any dish. A dish with the same strongest flavor and category fulfils it ("Request fulfilled!").
11. Debug **Set reputation** 150, then **Spawn Food Critic**: the toast announces them, and serving gives a ★ verdict with a large reputation swing.

**P6: closing and the Ledger**
12. Debug **End day (back to prep)**: waiting customers say "Closing time already?" and leave (no reputation loss); the toast summarises the day (served, sales, tips, wages, reputation). The HUD reads `Day 2 · Prep`.
13. At the **Ledger** press **Open Ledger**: reputation and tier with the distance to the next one; today's and last day's books (sales, tips, wages, net); upgrades with gold/reputation gates ("Needs N rep" when locked); and the tier list with what each tier unlocks (the current one marked ▶).
14. Buy **Extra Tables** (needs 30 reputation, 300g): the tavern rebuilds with 4 tables; new customers use the new seats and still walk around the tables. Buy **Brick Oven**: it appears in the kitchen.
15. Leave and rejoin: the day number and the time left in the phase resume where they were; the menu, prices, upgrades and last day's books are kept.

## Adding art

All art ids live in `src/shared/Data/Assets.luau`; every id is 0 by default, which means greybox.

1. Upload a model (or a mesh) owned by you or your group.
2. Put its id in the matching entry, for example `Props.Fountain = 1234567890` or `Stations.Pan = { id = 123, kind = "Mesh", texture = 456 }`. Food goes in `FoodOverrides`, for example `rabbit_loin = { Whole = 123 }`.
3. Play. Output prints `[AssetLoader] n/n assets ready`, and the art replaces the greybox, scaled to the same footprint. A failed id prints a warning and keeps the greybox.

Station art can include a part named `Glow` to use as the heat plate. Food art browns by tint, so textured food needs a SurfaceAppearance.
