# Thornwood Vale: Blender pipeline

Scripts that build the Vale's visual world in Blender (5.3) from the game's own layout, and export it for Roblox. Gameplay stays in Roblox code (`ValeBuilder`): nodes, water `PathfindingModifier` volumes, sign text, prompts.

```
src/shared/Data/WorldLayout.luau + Zones.luau      the single source of truth
        │  lune run tools/export_layout
        ▼
assets/blender/data/vale_layout.json               the only input Blender reads (commit it)
        │  lib/build.py (headless) or dev/live_reload.py (live view)
        ▼
assets/out/fbx/*.fbx, palette.png, vale_scatter.json, vale_landmarks.json, vale_assets.json, png/   (gitignored)
```

## Layout

| Path | What it does |
| --- | --- |
| `lib/build.py` | Entry point: targets, asset library, exports, JSON |
| `lib/export.py` | Roblox FBX settings. `STUD_SCALE` is the calibration value. Also budget checks and the asset manifest. |
| `lib/palette.py` | The one palette texture. Ground ramps per zone, solid colours, `glow_*` emissive entries. |
| `lib/geo.py` | Low-poly mesh helpers. Each face takes one palette colour; glow faces split into `<name>_Glow`. |
| `lib/layout.py` | Loads the JSON, converts Roblox coordinates to Blender coordinates |
| `lib/render.py` | Preview renders: top-down plus three 3/4 views per zone, and an asset sheet |
| `vale/terrain.py` | Zones, distances and **the** height function. Tiles, banks and scatter all sample it. |
| `vale/ground.py` | 8×8 tiles `Vale_Tile_<x>_<z>` (x from the west, z from the north, as in Roblox) and the border skirt |
| `vale/roads.py` | Wobbly road ribbons, the winding decorative trails, the plazas |
| `vale/river.py`, `vale/lake.py` | Water surfaces. The carving into the ground lives in `terrain.height`. |
| `vale/landmarks.py` | Bridge, dock, arrival arch, arena ring, signpost, and where each goes |
| `vale/scatter.py` | Every prop placement, plus its density and clearance settings |
| `props/*.py` | One prop per file. `build(rng)` returns a `Geo`. Adding a file adds a prop. |
| `dev/live_reload.py` | The live-view add-on |

**Coordinates:** 1 Blender unit = 1 stud. In Blender, X is east, Y is north and Z is up. Blender (x, y, z) maps to Roblox (x, z, −y), shifted by the Vale origin (4000, 0, 0). The FBX importer handles the axes; calibration on 2026-12-05 confirmed a 1-stud cube imports at `STUD_SCALE = 1.0`.

## Headless builds

From the repo root (`blender` = `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"`):

```
blender --background --python assets/blender/lib/build.py -- all
```

| Target | Builds | Exports / writes | Renders | Time |
| --- | --- | --- | --- | --- |
| `vale` | whole map | all FBX + the three JSON files | `vale_top.png` | ~1.5 min |
| `all` | whole map | same as `vale` | `vale_top.png`, every zone, `assets_sheet.png` | ~1.5 min |
| `MeadowEdge` (any zone id) | that zone plus 250 studs around it | nothing | `<zone>_top.png`, `<zone>_view1..3.png` | ~30 s |
| `tree_oak` (any prop), `Vale_Bridge` or `Hub_GuildHall` (any landmark) | that asset at the origin | its FBX | `asset_<name>.png` | seconds |
| `hub` | Emberhollow (see `HUB_DESIGN.md`): ground tiles + hills, buildings, landmarks, lot edging | `Hub_Ground.fbx`, `Hub_Border.fbx`, every hub asset's FBX, `src/server/Data/HubArt.json` | `hub_top.png` (flat colours), `hub_view1..4.png`, `hub_houses.png`, `hub_props.png` | ~10 s |
| `tavern` | the player tavern kit (`tavern/kit.py`, see `TAVERN_DESIGN.md`) assembled from `data/tavern_layout.json` on a plot | `assets/out/fbx/tavern/<piece>.fbx`, one per kit piece | `tavern_front/back/street/cutaway.png`, `tavern_kit.png` | ~10 s |
| `GroundWall` (any tavern kit piece) | that piece at the origin | `fbx/tavern/<piece>.fbx` | `tavern_<piece>.png` | seconds |
| `calibrate` | the 1×1×1 cube and 4×2×1 axis block | `calib_cube.fbx` | none | seconds |

Every `vale`/`all` build **fails** instead of exporting bad data when:
- any tile or border piece has more than 10k triangles;
- any landmark has more than 5k triangles (including its glow part);
- any prop has more than 2k triangles;
- `check_walkable` finds a point in a zone (away from the edge band and the water banks) or on a road whose ground height isn't exactly 0.

## Live view

### Install (once)

1. In Blender, go to **Edit → Preferences → Add-ons**, click the **⌄** arrow at the top right, choose **Install from Disk…** and pick `assets\blender\dev\live_reload.py`.
2. Tick **Hearthbound Live View**. Expand it and set **Repo folder** to the repo root, e.g. `C:\Users\<you>\Desktop\github\Hearthbound-\`.
3. In the 3D view, press **N** and open the **Hearthbound** tab.
4. **Optional:**
   - **Clip End:** the map is 2400 studs across, so set **View → Clip End** to 5000 (sidebar → View tab).
   - **Palette colours:** set Viewport Shading → **Color: Texture**, or use Material Preview.

### Use

- **Target:** `vale`, a zone, a prop or a landmark. Use zones while iterating: a zone rebuilds in about 10 s, the whole Vale in about 45 s, and Blender is busy while it builds.
- **Watch:** while on, it checks `assets/blender/**/*.py` and `data/vale_layout.json` every second. On a change it reloads the pipeline modules, empties the **Generated** collection and rebuilds. Nothing outside **Generated** is touched.
- **Rebuild:** rebuilds immediately.
- **Errors:** the last lines show in the panel, and the full traceback goes to the console (**Window → Toggle System Console**). Blender keeps running, and the next good build clears the error.

After you update the add-on file itself, install it again (step 1), or restart Blender if you installed it as a link.

## After a layout change

1. Edit `WorldLayout.luau` / `Zones.luau` as usual. Roblox picks the change up through Rojo.
2. `lune run tools/export_layout`. This rewrites `vale_layout.json`, and the live view rebuilds by itself.
3. `blender --background --python assets/blender/lib/build.py -- all`, then check `assets/out/png/`.
4. Re-import the changed FBX files in Studio. Tiles always change together, and only the props you edited need re-uploading. Then update the ids in `src/shared/Data/Assets.luau` (`Vale.*`) and tick the matching boxes in `BLENDER_PRESET_LIST.md`.

## Settings you can tune

- `vale/scatter.py`:
  - **`TREE_MULT`** (4): multiplies the `trees` counts in Data/Zones. Lower it if phones struggle.
  - **`DENSITY`** (1.0): scales the undergrowth.
  - **`UNDERGROWTH`**, **`ZONE_TREES`**, **`POIS`**: what grows where.
- `vale/terrain.py`:
  - **`WATER_Y`** (−2): the water surface. It is low so the bridge's arch shows; the deck stays flat at 0.25.
  - **`EDGE_BAND`** (25): the strip inside the map edge that rises to meet the valley walls.
  - **`BLEND`** (50): zone transition width.
- `lib/palette.py`: every colour, including the zone ground ramps. Keep glow entries named `glow_*`.

## In the game (ValeBuilder)

`build.py -- vale|all` also writes **`src/server/Data/ValeArt.json`**. Rojo turns it into a ModuleScript holding each asset's bounding box, the landmark placements and the scatter placements; commit it. ValeBuilder places everything from it through AssetLoader. Each piece switches from greybox to art on its own, as soon as its id in `Assets.Vale` is non-zero.

| Registry name | Replaces | Notes |
| --- | --- | --- |
| `Vale.Vale_Tiles`, `Vale.Vale_Border`, `Vale.Vale_Water` | greybox zone tints, roads, river, lake, arena floor | One Model per FBX file. Water is faded to 25 % transparency. The flat greybox ground stays as an invisible collision floor at y = 0, so tiles don't collide. |
| `Vale.Vale_Bridge`, `Vale.Vale_ArrivalArch`, `Vale.Vale_Arena` | greybox bridge, gate pillars, the 12 standing stones | The portal plane, return anchor and water volumes stay as they are. |
| `Vale.Vale_Dock` | the Dock node visual | Turned to face the river; the whole dock fades while the node regrows. |
| `Vale.Vale_Signpost` | `Props.Sign` in the Vale | Text is drawn on the board, the largest part. |
| `Vale.<prop>` | greybox decorative trees (once any scatter art is loaded) | Scatter isn't collidable or queryable. Instances within 8 studs of a gathering node are skipped (14 for trees). |

**Parts named `*_Glow`** are set to Neon. **`marker_*` entries** become Attachments under `Vale.VfxMarkers` (`butterfly`, `mist`) for future effects. Node positions don't depend on whether the art is loaded.

### Quick way: no upload

Import the FBX files with **Import 3D**, then move the imported Models into a folder **`ServerStorage/Art/Vale`**. Each Model's name must be its file name: `Vale_Tiles`, `tree_oak` and so on. Save the place. AssetLoader treats `Art/Vale/tree_oak` as `Vale.tree_oak`. Rojo never touches ServerStorage, and the ids can stay 0.

### Upload (for publishing, or sharing across places)

1. In Studio, use **Import 3D** on `assets/out/fbx/<name>.fbx` with the default settings. The palette texture is embedded in every file.
2. Right-click the imported Model, choose **Save to Roblox**, then copy its asset id.
3. Put the id in `src/shared/Data/Assets.luau` under `Vale.<name>` and tick the box in `BLENDER_PRESET_LIST.md`.
4. Play. AssetLoader preloads the art, and anything that fails to load stays greybox with a warning.

## Emberhollow in the game (HubBuilder)

`build.py -- hub` writes **`src/server/Data/HubArt.json`** (same format as ValeArt, origin 0, plus `colliders`) and an FBX for every hub asset. HubBuilder still builds the full greybox. For each piece whose art is loaded it hides that greybox piece, which stays as invisible collision, and places the art (never collidable). Anchors, doorways and prompts don't change. Design and rules are in `HUB_DESIGN.md`.

### Quick way: no upload

Import with **Import 3D** and move the Models into **`ServerStorage/Art/Hub`**, each named after its file:

- ground: `Hub_Ground`, `Hub_Border`
- buildings and landmarks: `Hub_GuildHall`, `Hub_Library`, `Hub_Blacksmith`, `Hub_Fountain`, `Hub_Waygate`, `Hub_Spectator`, `Hub_TownBoard`, `Hub_MarketStall_A`, `Hub_MarketStall_B`, `Hub_SellStall`, `Hub_PlotLot`
- houses: `Hub_House_A`, `Hub_House_B`, `Hub_House_C`
- props: `lamp_post`, `bench`, `barrel`, `crate_stack`, `sack_pile`, `produce_cart`, `planter`, `well`, `notice_board`, `banner_pole`, `bunting`, `woodpile`, `hedge`, `fence_wood`

The hub also uses these Vale models from **`ServerStorage/Art/Vale`**: `tree_oak`, `tree_apple`, `tree_pine`, `bush_round`, `bush_flower`, `flower_patch`, `grass_clump`, `rock_small`, `stump`, `hay_bale` and `Vale_Signpost` (the hub's signs).

| Piece | When its art loads |
| --- | --- |
| `Hub_Ground` | The greybox ground, square and roads turn invisible but stay the collision floor. Tiles get solid colours, as in the Vale. |
| Buildings | The greybox walls and counter turn invisible but stay solid. The art's walls sit exactly on them. |
| `Hub_TownBoard` | "Emberhollow Menu" is drawn on the chalkboard (the largest part). The `MenuBoard` anchor doesn't move. |
| `Hub_Library`, `Hub_Spectator` | They add invisible collision for the tower and a ramp over the terrace steps (`colliders` in HubArt). |
| Any scatter asset | The greybox decorative trees are dropped and the scatter is placed. `marker_smoke` and `marker_embers` become Attachments under `Hub.VfxMarkers`. |

## Player tavern in the game (TavernBuilder)

`build.py -- tavern` writes one FBX per kit piece to `assets/out/fbx/tavern/` and **`src/server/Data/TavernArt.json`** (each piece's box; commit it). Design: `TAVERN_DESIGN.md`. Positions come from `src/shared/Data/TavernLayout.luau`: after changing it, run `lune run tools/export_layout` and rebuild.

### Quick way: no upload

Import every file in `assets/out/fbx/tavern/` with **Import 3D**, and move the Models into **`ServerStorage/Art/Tavern`**, each named after its file (`GroundWall`, `RoofSlope`, `Hearth`, `YardGate` and so on). Save the place.

| When a piece's art loads | |
| --- | --- |
| Kit pieces | Placed at authored size on their layout anchor (not fitted to the greybox). The greybox boxes turn invisible and stay as the collision; the art never collides. `*_Glow` parts become Neon. |
| `YardGate` | Placed by PlotService (fitted to its 18 x 4 x 1 box). |
| Code-made, always | Hearth light and chimney smoke, the "Closed for renovation" sign, the stair blocker, the owner's sign, lamps. |

If a piece shows up turned half a turn or offset, the import turn is the suspect: check `ArtPlacer.IMPORT_TURN` (shared with the Vale and hub).

## Monsters and bosses (`creatures/`)

`blender --background --python assets/blender/lib/build.py -- creatures` writes `assets/out/fbx/Monsters/<Name>.fbx` and `Bosses/<Name>.fbx` for every def in `Data/Monsters.luau` (plus the sheet `creatures_sheet.png`); `-- <Name>` builds one (render `creature_<Name>.png`). Models are static, face +Y, stand on z = 0, and take their colour from the def's greybox colour. Add a new monster by adding its asset name and archetype to the `A` table in `creatures/__init__.py`.

Import with **Import 3D** and move the Models into **`ServerStorage/Art/Monsters`** and **`ServerStorage/Art/Bosses`**, named after the file (`Art/Monsters/Wolf` = `Monsters.Wolf`). No upload or id needed. Rigging and animation are still to do in Studio.
