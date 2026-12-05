# Player tavern: structure design plan

The tavern is a single greybox block today (`TavernBuilder`, 84×66×22, with a 60% see-through roof). This plan rebuilds the **building itself** as a half-timbered, two-storey inn, made from a **modular Blender kit**. It goes through the same pipeline as the hub and the Vale (`assets/blender`).

**Out of scope:** placeables. Stations, tables, the ledger, the scrying table and the menu board keep working as they do today; some only move to fit the new rooms. The future build feature will reuse this kit, which is why the shell is made of pieces placed from a layout table.

## 1. Decisions (2026-12-05)

| Topic | Choice |
| --- | --- |
| Style | Half-timbered inn: a stone plinth, cream plaster between dark timber beams, and a jettied upper floor |
| Roof / accent colour | **Teal/blue** (later recolourable per player) |
| Storeys | 2. The ground floor is playable. The upper floor is a real, empty floor, **locked** for now. |
| Roof view | **Solid** roof and ceilings. The ground-floor ceiling is tall (16 studs). Accepted trade-off: Roblox pulls the camera in close indoors. |
| Kitchen | **Separate room** behind a dividing wall, with the Pass as a serving hatch in that wall |
| Extras | Hearth and chimney, a front porch with an awning, a staircase to the locked upper floor, a back door and a yard gate |
| Build method | **Modular kit** on a 6-stud grid, placed from a layout table in code |

## 2. Dimensions and layout

**Footprint: 84 × 72** (14 × 12 grid cells of 6 studs). Floor tiles are 12×12 and fit evenly. The tavern is set back 6 from the plot centre as now (`TavernBuilder.Base`). On the 120 plot this leaves a **30-stud front yard**, an **18-stud back yard** and **18 studs on each side**.

Heights: the ground floor top is at y = 1, the ground storey is 16 tall, the upper storey 16, then the roof (ridge along X, about 35° pitch, rise about 25). The total height is about 58.

Tavern-local frame as today: −Z faces the street, +Z is the back wall.

```
            back wall z=+36          [back door x=+33]
 ┌───────────────────────────────────────────────┐
 │ Pantry Board  Pan Pot Pan2 Oven Fryer Smoker  │  KITCHEN  z 12..36
 │                (stations move to z = 31)       │
 ├──[door]───────[====== PASS hatch ======]───────┤  partition z = 12
 │ H                                         S   │
 │ E   tables (tableAt grid, unchanged)      T   │  DINING   z −36..12
 │ A                                         A   │
 │ R  Ledger                     Scrying     I   │
 │ T                          MenuBoard      R   │
 └──────────────────[ front door 12w ]───────────┘  z = −36
                   [ porch 24×8, awning ]
```

- **Partition** at z = 12. The Pass (30 wide) sits *in* the wall as a hatch counter: you plate on the kitchen side, and the same Pass prompt serves orders. The kitchen doorway (6 wide) is at the west end, x ≈ −36.
- **Stations:** `Stations.luau` slot z goes 22 → 31 (against the new back wall). Pantry and Cutting Board move with them.
- **Hearth:** on the west wall, centred at z ≈ −12, 14 wide. The chimney rises through the roof.
- **Stairs:** a straight run along the east wall, x 36..42, from z −12 up to the upper floor at z 12 (on the 12-stud floor grid; the slab opening is x 30..42). A rope and a "Closed for renovation" sign at the bottom, plus an invisible blocker.
- **Moved placeables:** the Scrying Table goes from (32, −12), which is on the stairs, to (26, −24). The Menu Board goes to (13, −34), facing into the room (2.5 studs clear of the customers' aisle at z −31). The Ledger stays.
- **Back door:** a 6-wide door in the kitchen's back wall at x ≈ 33, out to the back yard.
- **Yard gate:** a low fence with a gate on the east side yard, closing the back yard off from the front. It is part of the plot (`PlotService`), not the building. The west side yard gets a plain fence on the same line (plot z 18) so the back yard is closed on both sides.
- **Upper floor:** a floor slab with an opening over the stairs, empty inside. Its windows get warm glow panels so the exterior looks lived-in.

Customer routing (`TavernService`) doesn't change: customers come in through the front door, walk to a seat and never enter the kitchen. `FRONT` comes from `TavernBuilder.SIZE`, so it follows the new depth.

## 3. The kit (`Assets.Tavern.*`, one mesh each, `*_Glow` → Neon)

Wall pieces are 6 wide (door pieces 12), 1.5 thick, 16 tall. Each piece is centred on its grid edge, with its outward face on −Z.

| Name | Size | Notes |
| --- | --- | --- |
| `Tavern.GroundWall` | 6×16×1.5 | Stone plinth (about 3 high), plaster with timber framing above |
| `Tavern.GroundWindow` | 6×16×1.5 | Same, with a mullioned window (`_Glow` panes) and a flower box |
| `Tavern.GroundDoor` | 12×16×1.5 | Front entrance: an arched timber frame and an open doorway, 12 wide × 13 high |
| `Tavern.BackDoor` | 6×16×1.5 | Plank door, a closed visual. The doorway stays walkable (about 4×9). |
| `Tavern.UpperWall` | 6×16×1.5 | Jettied: overhangs 1 stud. Dense half-timber (cross braces). |
| `Tavern.UpperWindow` | 6×16×1.5 | A window with shutters and a lit pane (`_Glow`) |
| `Tavern.Corner` | 2×32×2 | Full-height corner post, timber over a stone base |
| `Tavern.InnerWall` | 6×16×1 | Plaster on both sides, a timber base rail |
| `Tavern.InnerDoorway` | 6×16×1 | Open doorway, 5×10 |
| `Tavern.Hatch` | 6×16×1 | Wall with a hatch opening at counter height (4 to 10). Placed 6 in a row behind the Pass (x −18..18: the grid can't centre 5). |
| `Tavern.FloorPlank` | 12×1×12 | Ground floor, warm planks |
| `Tavern.FloorUpper` | 12×1×12 | Upper floor slab, with a beam underside (it is the ground floor's ceiling) |
| `Tavern.RoofSlope` | 12×~2×~44 | One 12-wide strip of teal slate from eave to ridge. Placed 7 per side. |
| `Tavern.RoofGable` | 72×25×1.5 | Gable end triangle, half-timbered. One per side. |
| `Tavern.RoofRidge` | 12×2×3 | Ridge cap |
| `Tavern.Dormer` | 8×8×8 | Front roof dormer with a lit window. 2 on the street side. |
| `Tavern.Hearth` | 14×16×5 | Stone fireplace, mantel, fire (`_Glow`) |
| `Tavern.Chimney` | 6×~40×6 | Stone stack from the hearth through the roof. Code adds smoke. |
| `Tavern.Stairs` | 6×16×24 | Straight timber stair with a rail |
| `Tavern.StairRope` | 6×4×1 | Rope barrier on two posts, plus a small sign |
| `Tavern.Porch` | 24×14×8 | Timber posts, a teal awning, a hanging sign bracket (the sign text stays code-made), a lantern (`_Glow`) |
| `Tavern.YardGate` | 18×4×1 | Low fence with a gate. Goes in `PlotService`. |

Budgets (mobile): wall, floor and roof pieces < 500 tris; hearth, porch, stairs and chimney < 2k. A full tavern has about 170 pieces, all repeats of the same few meshes.

`Props.TavernShell` is retired (superseded by this kit).

## 4. Code shape

- **`src/shared/Data/TavernLayout.luau`:** the default layout as a list `{ piece, x, z, rot, storey }`, plus stair, hearth and porch entries. This is the only place positions live. The build feature will later edit a per-player copy of this list.
- **`TavernBuilder.build`:** loops the list and places each piece with `AssetLoader`, using a greybox box as a stand-in when the id is `0`. As in the hub and the Vale, the **art isn't collidable**: every piece gets an invisible box collider (wall, wall minus opening, slab).
- Lighting: interior lamps stay as code PointLights, and the hearth gets a flickering orange light. Window `_Glow` parts are lit at night.

## 5. Steps (STOP after each for a Studio or render check)

1. **Greybox (built 2026-12-05, awaiting Studio check):** `TavernLayout.luau`, the new `TavernBuilder` (modular greybox), registry entries (id `0`), preset list items, moved station slots and placeables, the yard gate in `PlotService`. **Check in Studio:** the walk-through, the kitchen door, the Pass prompt through the hatch, the camera under the 16-stud ceiling, customer routing, the stair blocker.
2. **Blender kit, shell (built 2026-12-05: `assets/blender/tavern/kit.py`, target `tavern`):** `assets/blender/tavern/`: ground, upper, inner and corner pieces, floors, roof pieces, an asset-sheet render and a render of a full assembled tavern.
3. **Blender kit, features (built 2026-12-05, together with step 4):** hearth, chimney, stairs, rope, porch, dormer, yard gate. Renders.
4. **Export and hookup (code done 2026-12-05: art placed unscaled from `Data/TavernArt.json`; awaiting your import and the final Studio test):** FBX export, import into `ServerStorage/Art/Tavern`, fill the ids, tick the preset list. **Final Studio test.**

## 6. Open questions

- The ceiling stays solid as chosen. If the close-in camera indoors feels bad in the step 1 test, the fallback is to fade the upper floor and roof on the client while inside. That's a small change and the kit doesn't change.
