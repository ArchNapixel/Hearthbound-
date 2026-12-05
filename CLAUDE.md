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
