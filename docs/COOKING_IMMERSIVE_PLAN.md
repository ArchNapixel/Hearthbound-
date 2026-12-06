# Immersive cooking: replace the Kitchen window with hands-on 3D cooking

Written for: you (the developer), to approve. 2026-12-06. **Nothing here is built yet.** Replaces the "Kitchen" window ([KitchenController.luau](../src/client/Controllers/KitchenController.luau), 662 lines) completely. The heat simulation ([Cook.luau](../src/shared/Cooking/Cook.luau)) and its tests stay as they are.

Supersedes for the alpha: the "keep one-click butchering" decision in [HEARTHBOUND_13](HEARTHBOUND_13_Butchering_and_Easier_Cooking.md). You now want a real chopping board, so the hand-butchering part moves into this plan (Phase 4). Steps 3 to 6 of [COOKING_IMPLEMENTATION_PLAN](COOKING_IMPLEMENTATION_PLAN.md) (scoring, seasoning/taste, Journal) are still needed and fit inside the phases below.

---

## 1. What you'll experience

You walk to a stove and hold **E**. The camera glides to a close view over the pan or pot; your character stays put. You see the pan, the food in it, the flame, steam and sizzle. Everything is operated **on the object**:

| You want to | You do |
|---|---|
| Set the heat | Grab the **stove dial** in the world and turn it (drag). Flame and glow follow it. |
| Add food | Pick an ingredient from your **hand** (see §2) and click the pan or pot. It drops in with a sizzle or splash. |
| Add oil, butter, water, milk | Click the oil bottle or butter dish next to the pan; click the **water bucket** or milk jug next to the pot. |
| Season | Pick a **shaker** (salt, pepper, …) and click the pan or pot. One click is one pinch (a puff of grains). |
| Taste | Pick the **spoon**, click the pot or a food item. Free and unlimited. A short line appears ("needs a touch more salt"). |
| Check doneness | Look at the food (colour, browning, bubbles) and hover it: a small doneness bar with six colour zones floats next to it. No numbers. |
| Take food out | Click the food; it goes into your hand (on a spatula). |
| Plate and serve | Carry it to a **plate** on the Pass, drop it on, and ring the **bell**. The grade stamp plays as today. |
| Cut | At the **cutting board**: put an ingredient on it, pick a style (a small knife-style wheel), then a **knife swings on the beat**; you click in rhythm. |
| Butcher | At the **butchering board**: lay the carcass down and do the four stages (skin, clean, loin, legs) with the mouse/touch. |
| Wash, gut, grind | At the **basin** (wash, gut) and the **mortar** (grind): short hold or rhythm actions. |

There is no window, no list, no "Move to Pan" button. The only screen elements are a small **hand indicator** (what you hold), a **hint line** ("Click the pan to add"), and the taste line.

## 2. Design decisions to approve

1. **Hands and holding (recommended):** you hold one thing at a time (an ingredient, a tool or a plated item). A small **strip at the bottom** shows your pantry stacks like a hotbar; click one to take a unit into your hand. This reuses the pantry data and avoids a 3D pantry that has to show 66 ingredients. The shelf crates in the kitchen are the click target to open the strip.
2. **Camera (recommended):** a fixed "focus view" per station (a `CamAnchor` part per station, tweened in 0.4 s), left to leave. Moving between stations is normal walking. Alternative: no focus camera, play in third person near the station. Focus view is far easier to aim in, and works on mobile.
3. **Picking things (recommended):** the client raycasts from the mouse/finger against parts tagged `KitchenItem`, `KitchenTool`, `StationDial` and the vessels. No ClickDetectors, so drags (the dial, the knife) work.
4. **Info without numbers:** hover bar for doneness, vessel heat as flame size/colour, the existing Cold/Warm/Hot words only as a small tooltip on the dial.
5. **Ingredient art:** until Blender models exist, food is generated from simple coloured shapes by category (steak slab, leaf, sphere, fillet) so every ingredient is visible and clickable. Real models replace them one by one via `Assets.luau`.
6. **Butchering (decision):** do HEARTHBOUND_13 §1 in this plan (Phase 4)? **Recommended: yes**, with the four stages and the Butchering skill kept simple (XP and the three early levels only). Byproducts and chefs stay future.
7. **Mobile and gamepad:** touch uses the same raycast; the dial is a drag; gamepad gets a cursor-style reticle. Not blocking the first test but built in from Phase 0 (no mouse-only code).

## 3. Architecture

**Server (`KitchenService`) keeps the simulation and the rules.** It stays the only authority. What changes is how the client talks to it.

- Keep these remotes as they are: `KitchenKnob`, `KitchenFat`, `KitchenFill`, `KitchenWood`, `KitchenSeason`, `KitchenTaste`, `KitchenCutStart/Tap`, `KitchenPlate`, `KitchenDiscard`, `KitchenWash`, `KitchenGut`, `KitchenGrind`, `KitchenMove`, `KitchenTake`. Each one is simply called by a world action instead of a button.
- Replace `KitchenButcher` (one click) with a staged session like cutting: `KitchenButcherStart(compId)` → stage events → `KitchenButcherInput(stage, data)` → result applies the star penalties.
- `KitchenOpen` becomes `KitchenFocus(stationId)` (server checks the player is in their plot and near the station).
- **Food in the world is server-spawned** (the server already puts food models on each station's `Glow`, `updateVisuals`). Extend this: counter items sit on a **prep counter** at `CounterSlot` parts; each model gets attributes `CompId` so the client can raycast to it. Models show browning/stage by colour on the server, so every player sees the same pan.
- The 4 Hz `KitchenState` snapshot stays; the client uses it for the hover bar and the hand/tray, not for a window.

**Client (new, replaces `KitchenController`):**
- `KitchenCamera` – focus on/off, anchor per station, tween.
- `KitchenInput` – raycast and drag helper (mouse, touch, gamepad).
- `KitchenHands` – what you hold, the bottom strip, the hint line, drop/put-back rules.
- Station controllers (small): `PanPotStation` (dial, fat, liquid, seasoning, taste, take out), `BoardStation` (cut), `ButcherStation`, `PrepStations` (basin, mortar), `PassStation` (plate, bell).
- `FoodCues` – hover doneness bar, sizzle/steam/bubble audio and particle strength from heat, burn smoke.
- The old window kit (`Make.list` cards etc.) is deleted from the kitchen path.

**Tavern build (`TavernBuilder` / Blender):** each cooking station needs named child parts the code can find: `Glow` (exists), `Dial`, `CamAnchor`, `FoodSlot1..N`, and next to it the props (oil bottle, butter dish, water bucket, shakers, spoon). For greybox these are generated by code from the existing station boxes, so the game is playable before art arrives.

## 4. Phases

Each phase ends with a Studio test you confirm before the next starts.

### Phase 0: Foundation (small)
- Kitchen focus camera, `KitchenInput` raycast/drag, `KitchenHands` hand indicator and hint line, `KitchenFocus` remote.
- Greybox generator: `Dial`, `CamAnchor`, `FoodSlot`s, prop parts on Pan1/Pot1 and the prep counter.
- Server: counter and station food parts get `CompId` attributes.
- **Test:** E at the stove focuses the camera; ESC leaves; clicking a part prints its tag.

### Phase 1: Stove cooking (the heart; first playable)
- Dial drag → `KitchenKnob`; flame/glow follow.
- Pantry strip → take to hand → click pan/pot → `KitchenTake` + `KitchenMove`. Oil bottle, butter dish, water bucket, milk jug (`KitchenFat`, `KitchenFill`). Wood for the smoker later.
- Take out with the spatula, discard bin, shakers, spoon (taste line, free; plan step 4 lands here).
- Hover doneness bar (reuses `pos`, `stage`, `tough` already sent).
- Sizzle/steam/bubble cues (placeholder free audio ids; A4 later).
- **Test:** cook a seared rabbit loin and a root stew with no window at all.

### Phase 2: Prep and plating
- Prep counter slots, basin (wash, gut), mortar (grind), cutting board (style wheel + knife swing on the beat, still `Cook.CUT_RHYTHM`).
- Plate on the Pass: drop items/vessels onto plates (max 6 entries, 8 parts as today), ring the bell → `KitchenPlate` → grade reveal as today.
- **Test:** a full loop: market → pantry → prep → cook → plate → serve → Journal entry.

### Phase 3: The other stations
- Pan 2 (same as Pan), Oven (door, tray), Fryer (basket), Smoker (wood, door). Each is a small variation on the Phase 1 pieces.
- **Test:** each station cooks one dish (this also closes the 2.2 "upgrade stations" row).

### Phase 4: Butchering board
- New `KitchenButcher*` staged session on the butchering board: skin (drag a guide), clean (hold steady), loin (trace the spine), legs (rhythm taps). Clean / OK / Ragged per stage, star penalties as in HEARTHBOUND_13 §1.2, yield stays 2 loin + 2 leg.
- Butchering skill XP and levels 1 to 3 (levels 5 and above and Quick Butcher later). Needs a new profile field, so a **save-data migration (v5)** with a test in `tests/migration.test.luau`.
- Pure scoring lives in `Cook.luau`-style pure code (a new `Butcher.luau`) with a Luau test, as cutting does.
- **Test:** butcher a rabbit; bad cuts lose a star; cuts appear on the counter.

### Phase 5: Polish and removal
- Delete the old Kitchen window code and the now-unused remotes (`KitchenOpen`, `KitchenState` consumers).
- Mobile/gamepad pass, audio hook-up, tutorial hints (A3).
- Update `COOKING.md` (interaction section, remotes table), `README.md` kitchen checklist, `ALPHA.md`, `BLENDER_PRESET_LIST.md`.

Rough size: Phases 0 and 1 are the biggest risk and value; if they feel right, 2 to 5 are mostly repetition. I'd do 0 to 1 first and have you play before committing to the rest.

## 5. Blender presets this adds (per CLAUDE.md, registry id `0` + greybox until made)

Stations (new parts and props): `Stations.StoveDial`, `Props.OilBottle`, `Props.ButterDish`, `Props.WaterBucket`, `Props.MilkJug`, `Props.Spatula`, `Props.TasteSpoon`, `Props.Ladle`, `Props.SaltShaker`, `Props.PepperShaker` (and further shakers by seasoning), `Props.PlateRound`, `Props.ServiceBell`, `Stations.ButcherBoard`, `Props.Knife`, `Props.Cleaver`, `Stations.Basin`, `Stations.Mortar`, `Props.DiscardBin`, `Props.PantryCrate`.
Food: generic category models first (`Food.Slab`, `Food.Leaf`, `Food.Root`, `Food.Fillet`, `Food.Egg`, `Food.Carcass`), then per-ingredient models over time (66 ingredients; not alpha-blocking).

## 6. Risks

- **Scope.** This is a rewrite of the kitchen front end. Mitigation: the phases above, first playable after Phase 1.
- **Precision and mobile.** Small clickable food in a pan. Mitigation: focus camera, generous hit boxes, hover/tap highlight.
- **No numbers vs. feedback.** The hover bar and cues must be enough to cook well; test early (Phase 1).
- **Server load.** One model per food item per plot replicated to everyone, 4 Hz colour updates. Mitigation: update colour only when the stage changes; cap items per station (already 3 to 6).
- **Tests.** The Luau CLI can't test camera/raycast code. Pure parts (butcher scoring, hand rules, drop validation) go into `shared` with tests; the rest is the Studio checklist per phase.

## Progress and changes after your first playtest (2026-12-07)
Phases 0 and 1 are built, and you played the stove flow and liked the simpler version. Where the build differs from sections 1 and 2 above (those describe the first design):
- **No holding.** The "hand", taste spoon and plate tools are gone. Clicking an ingredient in the bottom bar puts it straight into the stove you're at. Heat is Off/Low/Medium/High buttons (the 3D dial still works). A one-line instruction says what to do next, and a right panel shows each item with its doneness bar, plus Taste, Serve and Leave.
- **Camera is first-person** (eye height in front of the station, avatar hidden), not the high overhead view.
- **No chores.** No oiling (pan starts greased), pot and fryer fill themselves on the first item, wash and gut are automatic.
- **Cooking runs 3x faster** (`Config.CookSpeed`); cutting minigame is slower and more forgiving.
- **Prompts:** every kitchen prompt (stove, Pantry, Cutting Board, Pass) now focuses its own station with its own panel: stove cooking, prep (butcher/cut/grind buttons), plating. The prep and plating panels are still buttons; the 3D boards are phases 2 and 4.
- Not changed: server simulation, tests, remotes.

## 7. What I need from you to start
1. Approve or change the 7 decisions in §2 (especially 1 hands strip, 2 focus camera, 6 butchering now).
2. OK to start with Phase 0 + 1 and stop for your playtest.
