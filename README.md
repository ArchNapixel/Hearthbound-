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

Cooking math tests (no Studio needed): `luau tests/cook.test.luau`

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
