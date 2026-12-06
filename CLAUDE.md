# Hearthbound: rules for Claude

## Blender assets
All game art is made in Blender, not pulled from prebuilt/Toolbox assets.

- For every feature you build, list the Blender presets (models) it needs in `BLENDER_PRESET_LIST.md`, one unchecked `- [ ]` item each, under the matching section, with its registry name from `src/shared/Data/Assets.luau` (e.g. `Stations.Pan`) and a short note on size/special parts.
- Also add the registry entry (id `0`) in `Assets.luau` so the greybox stand-in is used until the model is uploaded.
- When a model is made and its id is filled in `Assets.luau`, tick its box (`- [x]`).
- Mention the new list items in your reply when you finish the feature.

## Cooking
`COOKING.md` is the reference for everything about cooking (ingredients, stations, the heat physics, grading, discovery, serving). Read it before touching cooking, ingredient, dish, station, pantry or tavern-serving code, and update it in the same change. The code wins if they disagree; fix the doc.

## Recipe Book (content spec)
`docs/recipe_book/01`–`08` is the design spec for biomes, ingredients, monsters and dishes. Part 2 holds the rules for dish numbers (flavour, price, hints). Only Thornwood Vale (Parts 1 §3.1 and 3) is built. Marsh, Shore, Frostpeak, Emberdune and the fusion dishes (Parts 4–8) are future plans: don't build them until asked.

## Blender mob modelling rules
You are modelling low-poly game mobs for a Roblox fantasy game. You cannot see the model while scripting, so you MUST verify visually with renders. Never report a mob as done without having looked at its renders.

### Style
- Stylised, chunky low-poly. Flat colours. No realistic fur, scales or anatomy.
- Build from primitives (spheres, ellipsoids, capsules, cones, wedges, cubes) joined into a clear silhouette.
- Use a Mirror modifier and build only half of any symmetric creature.
- Light bevels. Subdivision at most level 1. Use Weighted Normals or edge split for clean shading.
- Every mob needs ONE memorable silhouette hook (e.g. thorn spikes, domed shell, big ears).
- Match the approved hero model (`reference/` folder) in proportions, bevel level, colour saturation and detail density. If no hero model exists yet, build the Meadow Slime first and ask me to approve it.

### Scale and budget
- Units are Roblox studs. A player character is about 5 studs tall. State each mob's size in studs before modelling.
- Triangle budget: 500 to 20,000 per mob, mini boss and world boss (20,000 is also the Roblox per-mesh import limit). Check the current Roblox per-mesh limit and never exceed it.
- 3 to 5 flat materials per mob, using the hex palette I give you. No textures unless I ask.
- Origin at the feet (centre of the base), +Y up, forward axis consistent across all mobs. Apply all transforms (scale, rotation) before export.

### Workflow: always in passes, and stop for approval after pass 2
1. **Silhouette:** one grey material, primitives only. Must read clearly at a glance.
2. **Proportions:** adjust head/body/limb ratios using the numbers in the spec. **Stop and show me the renders before continuing.**
3. **Details:** ears, tail, spikes, eyes, small features.
4. **Colour:** apply the palette.
5. **Export and validate.**

### Visual feedback loop (mandatory every round)
- After every change, render 4 views: front, side, top, 3/4. Use a grey clay material, one sun light, neutral background, same camera setup every time.
- View the PNGs yourself and write a one-line critique (e.g. "legs too thin, head too small, tail unclear").
- Fix the critique, then re-render. Maximum 3 to 5 rounds per pass. If still wrong, stop and tell me what you think is blocking you.
- Do the colour pass last, and also render a coloured 3/4 view.

### Shared toolkit
- Keep reusable helpers in `tools/mobkit.py` (make ellipsoid, make limb, mirror, apply palette, render the 4 angles, validate, export). Test them once, then reuse them for every mob. Do not rewrite them per mob.
- If a helper is missing or buggy, fix it in the toolkit rather than working around it.
- Reuse rigs and base meshes within a family: the 5 slimes share one base (differ in colour and props), the 2 beetles share one base.

### Validation before reporting "done"
Run the validator and report the results:
- Triangle count within budget
- Origin at feet, scale correct in studs, transforms applied
- No loose or duplicate parts, no non-manifold geometry, no inside-out normals
- Objects named per the asset id (e.g. `Monsters.FieldFox`)
- FBX exports and re-imports cleanly

Then give me: the final renders, the tri count, the size in studs, and a short list of anything you were unsure about.

### Spec I will give you per mob
Name and asset id, family, size in studs, part list with approximate dimensions, palette (hex), silhouette hook, triangle budget. If any of these are missing, ask me before modelling. Do not guess the style.

### Rules of conduct
- One mob at a time. Do not batch-model several mobs without approval of the first.
- Don't add detail to hide a bad silhouette. Fix the silhouette.
- If a creature is too organic to do well with primitives (wolf, bear, owl), say so and suggest an alternative (simpler stylisation, or I make the base mesh myself) rather than delivering a poor result.
- Save each round's renders in `renders/<mob>/round_<n>/` so I can compare versions.
