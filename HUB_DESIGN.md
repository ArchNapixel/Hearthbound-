# Emberhollow (hub): art design plan

The hub has been greybox since P1. This plan replaces it with Blender art through the same pipeline as Thornwood Vale (`assets/blender`, see its README). **Gameplay doesn't change:** every anchor, road, plot and building position stays where `WorldLayout.Hub` puts it today.

## 1. Look and feel

**Emberhollow is a vibrant hearth town:** bright, saturated colour everywhere. Cream cobbles, pastel plaster, roofs in terracotta, teal, plum and mustard, striped lawns, and patchwork fields on the hills. It should feel like the cheerful, safe place you return to after the darker, wilder Vale.

- **Motif:** the ember. The fountain is topped by an ember brazier. Banners carry an ember crest, and lanterns and windows glow warm orange.
- **Palette (vibrant, chosen 2026-12-05):**
  - The Vale is muted greens. The hub is saturated: vivid grass, cream/peach/yellow plaster, bright roofs, red and gold awnings, flower boxes.
  - The only cool *glow* is the Waygate's blue portal, so the way out of town stands out (teal roofs are fine).
- **Districts (all already in the layout):**

| District | Where | Character |
| --- | --- | --- |
| Square | centre, 120×120 | Patterned cobbles, Hearth Fountain, town menu board, benches, lamp posts, banners |
| Waygate road | north, z −60 to −258 | Widening stone road lined with lamp posts. Rune arch, viewing terrace behind it. |
| Civic east | Guild Hall, Old Library | Stone and slate, grander. Notice board outside the Guild Hall. |
| Market west | 4 stalls, sell stall, Blacksmith | Busy: crates, barrels, sacks, the farmer's cart, bunting between the stalls. The forge glow and chimney smoke. |
| Tavern street | south, z = 250 | The players' street: 6 fenced lots, lamp posts, planters. |
| Edges | outside the roads | Backdrop houses (not enterable), gardens, orchard trees, then rolling hills hiding the map edge. |

## 2. What stays fixed (gameplay rules for the art)

1. **Anchors** (`workspace.Hub.Anchors`) don't move. Building interiors are reachable through a doorway at least **12 wide × 16 high**, with the counter/anchor spot clear inside.
2. **Walkable ground is flat at y = 0:** roads, the square, plot lots, and building floors (greybox floor top is y = 1).
3. **Plot lots stay empty inside.** The tavern (84×66, set back 6 studs) is built at runtime. Lot edging sits on the 120×120 boundary, open to the street.
4. **The spawn** (0, 1, 24) keeps a clear 12×12 pad.
5. **The Waygate's** inner opening is at least 24 wide × 32 high: the portal plane is code-made and stays. The terrace keeps a clear view of it.
6. **Collision works as in the Vale:** art is not collidable. The greybox stays as invisible collision: ground, building walls, stall tables. This avoids hull collision closing doorways.
7. **Budgets (mobile):**
   - props: 2k triangles
   - landmarks: 5k triangles
   - **buildings: 8k triangles** (new limit: they include an interior)
   - ground tiles: 10k triangles

## 3. Presets

Registry names are under `Assets.Hub.*` (entries with id `0` in `Assets.luau`, added in step 1). All are also listed in `BLENDER_PRESET_LIST.md`.

### Ground (one Model each)

| Name | Size | Notes |
| --- | --- | --- |
| `Hub_Ground` | 640×820, 4×5 tiles `Hub_Tile_<x>_<z>` | Roads, the square's ring pattern and the plot lots are baked in. The ground is grass between them, with worn dirt edges along the roads. |
| `Hub_Border` | ring outside the map | Rolling hills, with rooftops and a windmill silhouette on them. Hides the map edge. |

### Landmarks and buildings (one mesh each, `*_Glow` → Neon)

| Name | Size (studs) | Notes |
| --- | --- | --- |
| `Hub_Fountain` | 28×16×28 | Round stone basin with water and a column topped by an ember brazier (`Hub_Fountain_Glow`). Water surface split out as `Hub_Fountain_Water` (made translucent). |
| `Hub_Waygate` | 36×40×8 | Rune-carved stone arch with glowing runes (`_Glow`, cool blue). Arch only: the portal stays. |
| `Hub_Spectator` | 80×8×30 | Stone viewing terrace: steps at the front, railings, two banner poles. |
| `Hub_GuildHall` | 72×52×60 | Timber-and-stone hall facing west. Crest over the door. Inside: recruit desk at the anchor, a trophy wall, and benches. |
| `Hub_Library` | 58×56×46 | Slate-roofed hall with a round reading tower at one corner. Inside: shelves along the walls and a lectern at the anchor. Warm window glow. |
| `Hub_Blacksmith` | 52×34×46 | Open-fronted forge facing east: big chimney, forge (`_Glow`), anvil at the anchor, quench trough, and tool rack. |
| `Hub_TownBoard` | 16×14×4 | Town menu board: a roofed chalkboard on posts. The board is the largest part, because text is drawn on it. P9 writes signature dishes on it. |
| `Hub_MarketStall_A` / `_B` | 18×12×10 | The same stall with a red or a gold awning, alternating. Produce on the table. |
| `Hub_SellStall` | 12×9×10 | Buyback booth: counter, scale, and coin chest. |
| `Hub_PlotLot` | 120×6×120 | Lot edging for one plot: fence on 3 sides, gate posts with lanterns on the street side, corner posts. Empty inside. Placed 6 times. |
| `Hub_House_A` / `_B` / `_C` | about 30×30×30 | Backdrop houses (narrow 2-storey, cottage, house over a shopfront). Not enterable. They fill the edges of the districts. |

The **hub's signs** reuse `Vale.Vale_Signpost`, so there's no new preset for them.

### Hub props (one prop per file in `assets/blender/props/`, < 2k tris)

| Name | Size | Notes |
| --- | --- | --- |
| `lamp_post` | 2×12×2 | Iron post with a lantern (`_Glow`). Along every road, about every 40 studs. |
| `bench` | 7×3×3 | Wooden bench. Square and terrace. |
| `barrel` | 3×4×3 | |
| `crate_stack` | 5×5×4 | Two or three crates. |
| `sack_pile` | 4×2×4 | Grain sacks. Market. |
| `produce_cart` | 10×6×5 | The farmer's cart, loaded with veg. By the market stalls. |
| `planter` | 6×2×2 | Flower box. Tavern street and square. |
| `well` | 7×9×7 | Roofed well. Market edge. |
| `notice_board` | 8×8×2 | Pinned notices. Outside the Guild Hall. |
| `banner_pole` | 3×16×1 | Ember-crest banner. Square corners, terrace. |
| `bunting` | 20×2×1 | A string of flags, hung between stalls and over the tavern street. |
| `woodpile` | 6×3×3 | Blacksmith and house sides. |
| `hedge` | 8×3×2 | Gardens at the edges. |
| `fence_wood` | 8×3×1 | Intact fence (`fence_ruin` is the Vale's broken one). Gardens. |

**Vale props reused in the hub** (no new upload):
- trees: `tree_oak`, `tree_apple`, `tree_pine` (only on the edges)
- plants: `bush_round`, `bush_flower`, `flower_patch`, `grass_clump`
- rocks and wood: `rock_small`, `rock_large`, `stump`
- farm: `hay_bale`

**VFX markers** (Attachments, as in the Vale; effects added later):
- `marker_smoke`: chimneys and the forge
- `marker_embers`: the fountain brazier

**Retired once `Hub.*` art loads:**
- `Props.Fountain`, `Props.Waygate`, `Props.SpectatorPlatform`
- `Props.GuildHall`, `Props.Library`, `Props.Blacksmith`
- `Props.MarketStall`, `Props.SellStall`
- `Props.Counter` in the hub only: the counters are baked into each building. Taverns don't use it.
- `Nature.Tree` in the hub only.

These registry entries can be deleted after the hookup.

**Out of scope:** `Props.TavernShell` and the tavern interior are plot/tavern art. They get their own plan.

## 4. Pipeline

The hub mirrors the Vale and shares `lib/` (geo, palette, export, render) and `props/`.

```
WorldLayout.Hub ─ lune run tools/export_layout ─► assets/blender/data/hub_layout.json
assets/blender/hub/{build_hub,ground,roads,buildings,landmarks,scatter}.py
build.py -- hub      ─► assets/out/fbx/Hub_*.fbx + hub props, src/server/Data/HubArt.json, png previews
HubBuilder           ─► reads HubArt.json, places art via AssetLoader, keeps greybox as invisible collision
```

- **Coordinates:** hub origin (0, 0, 0), so there is no offset, unlike the Vale's +4000.
- **Palette additions in `lib/palette.py`** (done in step 2):
  - ramps `hubgrass`, `lawn`, `cobble`, `path`
  - `grout`, `sq_terracotta`, `sq_gold`, `sq_cream`, `plaster`, `plaster_peach`, `plaster_yellow`, `timber`
  - roofs `roof_tile`, `roof_teal`, `roof_plum`, `roof_mustard`, `roof_slate`
  - `awning_red`, `awning_gold`, `banner`, `flower_blue`, `flower_orange`, `field_*` (hill patchwork)
  - glow entries: `glow_window`, `glow_forge`
- **`check_walkable` for the hub:** checks the roads, square, plot lots and spawn pad. It fails the build if the ground there isn't at y = 0.
- **The art bounding box comes from `HubArt.json`**, as in the Vale. So a model taller than its greybox (for example the sell stall at 12×9×10, against a greybox of 10×4×10) isn't squashed.

## 5. Build steps

As for the Vale, stop after each **STOP** step so you can check the result in Blender or Studio.

1. **Layout export:** add the `Assets.Hub` registry entries (id `0`). `export_layout` also writes `hub_layout.json`, and the `hub` build target exists. **STOP:** confirm that the top-down render matches the greybox.
2. **Ground, roads, border:** cobble patterns, the square ring, plot lot ground, and hills. **STOP**.
3. **Buildings and landmarks:** Guild Hall, Library, Blacksmith, Fountain, Waygate, Terrace, TownBoard, stalls, PlotLot. Each one gets an asset render. **STOP**.
4. **Hub props and backdrop houses:** 14 props and 3 houses, plus a contact sheet.
5. **Scatter:**
   - lamp posts along the roads
   - market clutter
   - gardens and trees on the edges
   - the 8-stud clearance rules: none on the paths, doorways, plot interiors or spawn
   - this step writes `HubArt.json`
6. **HubBuilder hookup:**
   - HubBuilder reads `HubArt.json`
   - the greybox turns invisible while staying collidable
   - anchors are unchanged
   - add `ServerStorage.Art/Hub` quick import
   - README section
   - **STOP:** Studio test, including that every prompt can still be reached

### Step 3 notes (as built, for step 6)

- **Models:** `assets/blender/hub/landmarks.py`. Each model's front faces local −Y, and `placements()` turns it to its layout facing.
- **Building walls** sit exactly on the greybox walls (2 thick, on the footprint edge), so the invisible greybox collision matches what players see. Doorways are 12 × 16, floors top out at 1, and the desk, lectern and anvil stand where the greybox counter was.
- **The Blacksmith** isn't fully open-fronted, because the greybox front wall stays as collision. Instead it has two big forge windows beside the door and a teal lean-to canopy.
- **The Library tower** (back-north corner, 76 tall) pokes partly outside the greybox walls. Step 6 should add an invisible collision cylinder for it.
- **The terrace front steps** are outside the greybox box (top at 6). Step 6 should add invisible collision steps or a ramp.
- **The town board** is four meshes: `Hub_TownBoard` (the board, largest by volume, so the menu text lands on it), `Hub_TownBoard_Roof`, `Hub_TownBoard_PostL` and `Hub_TownBoard_PostR`.
- **The fountain's water** is its own mesh, `Hub_Fountain_Water`.

### Step 4 notes (as built)

- **The 14 hub props** are in `assets/blender/props/`, one file each, like the Vale props. The 3 backdrop houses are in `hub/landmarks.py`.
- **The houses** are solid, with closed doors and no interior:
  - A: a peach half-timbered townhouse with a teal roof, 16×18
  - B: a cream cottage with golden thatch, 24×16
  - C: a yellow house over a shop with a striped awning and a balcony, 22×16
- **Bunting:** its origin is at ground level and the string's ends sit at +2, so the scatter (step 5) must set the height it hangs at.
- **Previews:** the `hub` build also renders `hub_houses.png` and `hub_props.png`.

### Step 5 notes (as built)

- **Code:** `assets/blender/hub/scatter.py` places about 810 pieces.
  - **Set dressing, placed by hand:**
    - the square: benches with planters, corner lamp posts, and ember banners flanking each way in
    - the market: clutter behind the stalls, bunting between the stalls, the farmer's cart, and the well
    - the buildings: a notice board and bench at the Guild Hall, planters and a bench at the Library, woodpiles and barrels at the Blacksmith
    - the tavern street: bunting strung across it between facing lot gate pillars
    - lamp posts along every road
  - **Then, under the clearance rules:** 22 backdrop houses facing their nearest road, each with a garden; 130 trees (apple-orchard rows in the south, oaks, and pines on the rim); flowers, bushes and grass.
- **Knobs** in `hub/scatter.py`: `TREES` (130) and `UNDERGROWTH` (1.0). Lower them if phones struggle.
- **VFX markers:** `marker_smoke` on every chimney (the Blacksmith and the houses), and `marker_embers` on the forge and the fountain brazier.
- **Output:** `build.py -- hub` writes `src/server/Data/HubArt.json` in the same format as `ValeArt.json` (origin 0, Roblox world studs, degrees), plus an FBX for every asset in `assets/out/fbx/`. The Vale export shares the same code (`art_json`, `export_lib`), and `ValeArt.json` came out byte-identical.

## 6. Defaults taken (say if you want them different)

- **No town wall:** the hills and backdrop houses close off the edges. An open north road reads better as the way out to the Waygate than a gate in a wall.
- **The Library gets a corner tower**, so it reads from the square as the "old" building.
- **Two awning variants** instead of a tint script, so no code is needed.
- **Later phases** can add hub pieces when they're built, not now. Examples: a P7 bounty board beside the notice board, or P10 cosmetics.


# Part 2: the bustling town (redesign, 2026-12-06)

**Why:** the hub's districts sit in a mostly empty 640×820 meadow (22 backdrop houses). The goal is a jam-packed adventurers' town: street after street of tightly built houses and shops, with life in every lane.

**Fixed, as in Part 1:** anchors, the real roads, the 6 plot lots, the spawn pad, the doorways and the three enterable buildings don't move. The vibrant palette stays. Ground stays flat at y = 0 everywhere walkable.

## What changes

1. **Lanes (art-only streets).** `LANES` in `hub/terrain.py`: 8 flat cobble streets (14 wide) forming blocks round the square, the Waygate road and the market/civic side, plus an outer ring west, east and south of the tavern street. They join `H.roads`, so ground, lamps, clearance and `check_walkable` handle them.
2. **Block fill instead of scattered houses.** Houses stand in continuous rows on both sides of every lane (about 18 studs apart, 2 deep, front doors on the lane, party walls touching), about 150 buildings instead of 22. The three enterable buildings and the market keep their spots.
3. **A house kit, not three houses.** About 16 modelled variants (narrow townhouses of 2 to 3 storeys, jettied tenement, cottage, shop-house with awning, bakery, inn with a hanging sign, apothecary, tailor, stables, warehouse with a hoist, long hall) in 4 wall colours and 4 roofs each, plus chimneys, window boxes, shutters and door steps built in. Budget: 2.5k triangles each, instanced, so the hub stays phone-friendly.
4. **Landmarks for skyline and wayfinding:** clock tower, chapel with spire, windmill on the hill, watchtower, a second fountain or well-square in the south.
5. **Street life props (about 14 new):** laundry lines between houses, hanging shop signs, hand carts, stacked crates and barrels at shop fronts, rain barrels, dovecote, drying racks, window flower boxes, signposts, street bunting over lanes, hay wagon, ladders, cat on a wall.
6. **Collision:** backdrop houses become solid. `HubArt.json` `colliders` gets an invisible box per house, so players can't walk through walls (today art never collides).
7. **Knobs:** `HOUSE_DENSITY` and `TREES` in `hub/scatter.py` for phones.

## Steps (a STOP after each, as in Part 1)

1. **Lanes + block plan.** Lanes in the ground; top-down render with block footprints. *Lanes done 2026-12-06.* *Willow done 2026-12-06: `hub/willow.py` builds `Hub_Willow` (hollow trunk, 4 doorways, respawn room, roots) and `Hub_Willow_Crown` (canopy + fronds); `WorldLayout.Hub.willow` is the centre, `spawn` is inside it at (0,1,0), the fountain moved south to (0,0,490). Collision is the greybox pillars (4 cylinders), kept invisible when the art loads.* **STOP**
2. **House kit.** 16 variants and a contact sheet. *Done 2026-12-06: `hub/houses.py` (generic builder + 13 specs D to P, registered as `Hub_House_D`..`P`; A, B, C stay in landmarks.py). Colours are one scheme per variant (palette meshes can't be recoloured in Roblox). Back walls have no windows (party walls).* **STOP**
3. **Skyline landmarks.** Clock tower, chapel, windmill, watchtower. *Done 2026-12-06: `hub/skyline.py`, registered as `Hub_ClockTower`, `Hub_Chapel`, `Hub_Windmill`, `Hub_Watchtower` (1.1k to 1.9k tris each). Not placed yet: positions are chosen in step 5 with the block fill.* **STOP**
4. **Street props.** The ~14 new props and a contact sheet. *Done 2026-12-06: 14 files in `props/` (laundry_line, hand_cart, rain_barrel, dovecote, drying_rack, hay_wagon, ladder_wall, low_wall_cat, water_trough, hitching_post, street_brazier, chicken_coop, shop_signpost, town_flagpole), registered under Assets.Hub.*
5. **Block fill scatter.** Rows, party walls, lane dressing, clearances, `colliders`; writes `HubArt.json`. *Done 2026-12-06: `hub/town.py` (rows of houses along every road at 4 studs setback, skyline landmarks searched near target spots, stoop/back-yard dressing, laundry lines across lanes, flagpoles on the square, fountain plaza). 274 houses (`HOUSE_DENSITY` knob), one invisible box collider each plus the landmarks; the old 22-house scatter is gone.*
6. **HubBuilder hookup + Studio test.** Quick-import list, collider placement, doorways and prompts still reachable. **STOP**
7. **Optional later:** ambient townsfolk walking the lanes (not started: needs NPC models). Chimney smoke and forge/brazier embers *done 2026-12-06*: `ArtPlacer.marker` adds a ParticleEmitter to each `marker_smoke` / `marker_embers` attachment (every 3rd house has smoke). Windows are `_Glow` Neon, so they already shine at night.

