# Player tavern: interior design plan

This fills the ground floor of the rebuilt tavern (`TAVERN_DESIGN.md`) with furniture and decor, and gives every existing placeholder (stations, Pass, Ledger, Scrying Table, Menu Board) a real model. The upper floor stays locked and empty.

## 1. Decisions (2026-12-05)

| Topic | Choice |
| --- | --- |
| Scope | Everything: new furniture and decor, plus models for all stations and existing placeables |
| Gameplay | **Looks only.** Customer routing, seats, prompts and upgrades don't change. |
| Feel | **Cozy and busy:** rugs, barrels, shelves of jars, hanging herbs and pots, candles |
| Method | More pieces in the same modular kit: `Tavern.<Piece>` in `Data/Assets`, positions in `Data/TavernLayout`, Blender builders in `assets/blender/tavern/` |

## 2. How it's built

- Decor pieces are ordinary kit entries in `TavernLayout.list` (storey 0), placed by `TavernBuilder.placePiece`. Like the shell, the art never collides; greybox boxes stand in until a piece has art.
- **Front = +Z.** Wall-backed pieces put their back (−Z) on the wall line. For rot, use 90 on the west wall, −90 on the east, 0 on the front, 180 on the back. On the partition, use 180 for the dining side and 0 for the kitchen side.
- `ghost` pieces don't collide (rug, chairs, wall-hung and hanging pieces). Furniture you could bump into keeps a box collider.
- **Dining tables and chairs** come from the seat loop (`tableAt`), because their count follows the seat upgrades. A chair sits on each customer's `Seat` part.
- **Lights:** the three dining-room lamps are now `Chandelier` pieces, and the kitchen lamp is a `Lantern`. Code adds a PointLight to each. `Props.Lamp` and `Props.Table` are retired.

## 3. Layout

```
            back wall z=+36                 [back door x=+33]
 ┌──────────────────────────────────────────────────────────┐
 │ KShelf   Pantry Board Pan Pot Pan2 Oven Fryer Smoker   Sacks│ KITCHEN
 │ WashTub      [PotRack over pans]    KShelf              Barrel│
 │ Herbs              Lantern                    Herbs     Crates│
 ├─door──KShelf───────[======= PASS =======]────KShelf─────────┤ z=12
 │       Dresser                                KegRack     S  │
 │ Tap.                                                     T  │
 │ HEARTH Rug+2 Armchairs    tables + chairs       Planter  A  │
 │ Trophy       Ledger     (3 chandeliers above)  Scrying   I  │ DINING
 │ Planter                                Tap.        Barrels  │
 │      WallShelf          [door]   MenuBoard     WallShelf    │
 └──────────────────────────────────────────────────────────┘ z=−36
```

These stay clear: the customers' aisle (z −31), the gaps beside the table columns, the kitchen doorway (x −39), the Pass, the stair foot and the back-door path (x 30..36).

## 4. Pieces (`Assets.Tavern.*`, see `BLENDER_PRESET_LIST.md` → Tavern interior)

DiningTable, Chair, Rug, Armchair, Dresser, KegRack, BarrelStack, Planter, WallShelf, Trophy, Tapestry, Chandelier, Lantern, KitchenShelf, PotRack, HerbHang, SackPile, Crates, Barrel, WashTub. Each one is under 1.5k tris, and `_Glow` parts become Neon.

The **stations and placeables** already have registry entries: `Stations.*` and `Props.MenuBoard`. `AssetLoader` fits their art into the greybox box, so their models go into `ServerStorage/Art/Stations/<Kind>`. A station's heat plate must be a part named `Glow`.

## 5. Steps (STOP after each)

1. **Greybox (built 2026-12-05, awaiting the Studio check):** the layout entries, the pieces in `TavernBuilder`, the registry entries and the preset list. **Check in Studio:**
   - the room reads well
   - nothing blocks the kitchen door, the Pass, the Ledger, the Scrying Table or the back door
   - customers still walk to their seats
   - the chandeliers light the room
   - nothing pokes through a wall
2. **Blender, furniture and decor (built 2026-12-05):** `assets/blender/tavern/interior.py`, merged into the kit (`build.py -- tavern` exports `assets/out/fbx/tavern/<Piece>.fbx` and their bounds to `TavernArt.json`). Renders: `tavern_furniture.png` (sheet), `tavern_dining.png`, `tavern_kitchen.png`, `tavern_cutaway.png`. **To see them in Studio:** import the 20 new FBX files into `ServerStorage/Art/Tavern` like the shell pieces.
3. **Blender, stations and placeables (built 2026-12-05):** `assets/blender/tavern/stations.py`, authored at their exact greybox box sizes, front on -y. Exported to `assets/out/fbx/Stations/<Name>.fbx` (import into `ServerStorage/Art/Stations`) and `assets/out/fbx/Props/MenuBoard.fbx` (into `ServerStorage/Art/Props`). Each cooking station's heat plate is a `<Name>_Heat` part that `TavernBuilder` renames to `Glow`. Renders: `tavern_stations.png`, `tavern_kitchen.png`.
4. **Export, import into `ServerStorage/Art`, tick the preset list, final Studio test**
