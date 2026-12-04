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
| `tree_oak` (any prop) or `Vale_Bridge` (any landmark) | that asset at the origin | its FBX | `asset_<name>.png` | seconds |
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

## Notes for the Roblox side (the ValeBuilder task)

- **Palette texture:** every mesh uses `assets/out/palette.png`. Upload it once and use it as the texture of every MeshPart.
- **Glow parts:** set `*_Glow` MeshParts to `Material = Neon`. They are lanterns, runes, the portal frame, mushroom caps and campfire embers. Lighting itself stays in ZoneLightingController.
- **Tiles, borders and water:** their vertices are in Vale-origin space. In `vale_assets.json`, the `min`/`max` of an object with `"frame": "vale_origin"` gives its bounding box. Place each MeshPart at `origin + (min + max) / 2`.
- **Assets** (`"frame": "asset"`) are modelled standing on their origin. Use `min`/`max` to put the bottom on the JSON `y`, then apply `rotY` (degrees) and `scale`.
- **Nodes:** scatter can't know where gathering nodes spawn, because ValeBuilder picks them with Roblox `Random`. Skip scatter instances within about 8 studs of a spawned node (about 14 for trees) so nodes keep their clearings.
- **Markers:** `marker_butterfly` and `marker_mist` entries in `vale_scatter.json` are anchors for future effects. They have no mesh.
- **Water level:** the visible water surface is at y = −2. The water volumes and the bridge gap in ValeBuilder are unchanged.
