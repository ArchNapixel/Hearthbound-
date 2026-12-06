# Mob modelling plan (Thornwood Vale)

Source: `docs/HEARTHBOUND_15_Thornwood_Vale_Master.md` §4–6 and `src/shared/Data/Monsters.luau`.
Rules: `CLAUDE.md` → "Blender mob modelling rules" (passes, 4-view renders, approval after pass 2, validator).

**Scope:** 44 monsters + 16 mini bosses + 5 world bosses = **65 models**. `Spiderling` and `Slimelet` reuse `Monsters.GiantSpider` / `Monsters.Slime`, so they need no model of their own.
**Not in scope:** hunt animals (§2.1) and ambient wildlife (§2.3). They can reuse the quadruped and bird bases later.

**Order:** easy, primitive-friendly shapes come first so the style gets locked in. Organic beasts come last. Each phase builds **one base** first and gets it approved. The other members are variants of that base (props, colour, proportions), per the "reuse within a family" rule.

The old procedural `assets/blender/creatures/` models stay as the fallback until each mob's new model replaces it.

---

## Phase 0: Toolkit + hero (Meadow Slime)

- `tools/mobkit.py`: ellipsoid, limb/capsule, cone, wedge, half-mirror, finish (bevel + weighted normals), apply palette, render the 4 views (+ coloured 3/4), validate, export FBX + re-import. Test it once on a dummy shape.
- **Meadow Slime** (`Monsters.Slime`, ~4×3×4 studs): all 5 passes, stopping after pass 2 for approval. The approved slime goes into `reference/` and becomes the style bar for everything after it.
- Import it into Studio once to check the scale, the front axis and the shading under Roblox lighting.

## Phase 1: Slimes (one base): 5 models

| Model | Asset | Hook |
|---|---|---|
| Bramble Slime | Monsters.BrambleSlime | thorn spikes + berry |
| Moss Slime | Monsters.MossSlime | moss cap |
| Brook Slime | Monsters.BrookSlime | translucent-look water swirl / pebble core |
| Spore Slime | Monsters.SporeSlime | mushroom caps on top |
| Jellyking Plop (mini boss) | Bosses.JellykingPlop | scaled slime + crown |

## Phase 2: Shells (3 bases: beetle, crab, turtle): 7 models

| Base | Models |
|---|---|
| Beetle | Meadow Beetle, Barkshell Beetle |
| Crab | River Crab, **Mudclaw** (mini boss) |
| Turtle | Riverbed Terrapin, Elder Tortoise, **Old Snapjaw** (world boss) |

## Phase 3: Flyers and spirits (3 bases: insect, bat, floating spirit): 8 models

| Base | Models |
|---|---|
| Insect (body + wings) | Dustwing Moth, Giant Wasp, Riverbend Dragonfly, **Queen Vespa** |
| Bat | Dusk Bat |
| Spirit (no legs, floats) | Grove Wisp, Hollow Wraith, **The Lanternbearer** |

## Phase 4: Spiders and fish (2 bases): 4 models

| Base | Models |
|---|---|
| Spider | Giant Spider (+ Spiderling reuse), **Silkmother Vyra** |
| Fish | Razorfin Pike, **Gar** |

## Phase 5: Plants (2 bases: mushroom, treant): 5 models

| Base | Models |
|---|---|
| Mushroom | Sporeling |
| Treant | Sapling Treant, Gnarlroot Treant, **Thornfather** (world), **Mother Briar** (world) |

## Phase 6: Humanoids (one biped base, 3 body types): 24 models

The biggest phase. One biped base with three proportion presets: **goblin** (small, big head), **human**, **orc/troll** (bulky). The undead use the human preset.

| Group | Models |
|---|---|
| Goblins | Scout, Scrapper, Slinger, Sneak, Bomber, Shaman, **Snaggletooth**, **Skarg** |
| Bandits | Cutpurse, Poacher, Thug, **Redhand Rafe** |
| Orcs | Grunt, Raider, Berserker, Warcaller, Brute, **Brakka**, **Gorgrim Ironjaw** (world) |
| Undead | Barrow Skeleton, Gravebound Knight, **Sir Aldric**, **Skarn** |
| Troll | **Grogg** |

Variants differ mostly in props (weapons, hoods, armour, bombs, staffs), so the shared base pays off most here.

## Phase 7: Beasts (organic, hardest): 11 models

| Base | Models |
|---|---|
| Canine quadruped | Field Fox, Grey Wolf, Dire Wolf, **Old Red**, **Ashfang** |
| Heavy quadruped | Thornback Boar, Mossback Bear, **Old Tusk** |
| Others | River Otter, Hollow Owl, **Hollowhorn** (stag, world) |

⚠ Per the rules, wolf, bear and owl (and fox, otter and stag) are too organic for primitives. Pick one before this phase: (a) a toy-like stylisation (blocky body, wedge snout, cone ears), or (b) you supply the base meshes and I do variants and colour.

---

## Per-mob loop (every model)

1. Draft the spec (name/id, family, studs, parts, palette hex, hook, tri budget). **You confirm it.**
2. Pass 1 silhouette → pass 2 proportions → **stop for approval** → pass 3 details → pass 4 colour → rig (armature + weights) → pass 5 export + validate.
3. Renders go in `renders/<mob>/round_<n>/`. The FBX goes in `assets/out/fbx/Monsters|Bosses/<Name>.fbx`.
4. Tick `BLENDER_PRESET_LIST.md` once the id is in `Assets.luau`.

## Decisions (2026-12-06)

1. **Palette:** taken from the reference image you'll provide (`reference/`). Until it arrives, everything stays in grey, passes 1–3.
2. **Animation:** one skinned mesh per mob, with an armature rigged in Blender and exported in the FBX. Rigging is step 5 of the per-mob loop, after colour; the validator checks the weights.
3. **Triangle budget:** regular mobs 500–15,000, mini bosses up to 15,000, world bosses up to 20,000 (the Roblox per-mesh cap).
4. **Front axis:** Blender **−Y** = model front (Blender's own front view). Studio's importer maps it to Roblox −Z (LookVector), which is how FieldController turns monsters. Colour travels as an embedded palette texture: plain material colours import as grey.

## Reference images and palettes (sampled by eye from your images)

Save the images as `reference/slime.png` and `reference/jellyking.png`.

| Model | Look | Palette |
|---|---|---|
| Meadow Slime | smooth, glossy half-dome; two tall black oval eyes; no mouth | body `#2EA84A`, eyes `#0A0A0A` (glossy) |
| Jellyking Plop | faceted low-poly teal slime; clawed arms, drips, puddle base; toothy open mouth; glowing eyes; orange crystal crown and shoulder, purple crystals, dark vines | body `#3FAF8F`, shade `#2C8A6E`, crystal `#E07A3A`, crystal 2 `#A070D0`, vine `#4B3A5E`, teeth `#DCCBA4`, eyes glow `#F5EC7A` |

The two styles differ: the slime is smooth and glossy, while the boss is faceted and flat-shaded. Each follows its own image.

## Slime animation (decided 2026-12-06)
- Rig: Root, Body, Top, Eyes (blink), Mouth. Roblox `Bone.Transform` has no scale, so every motion is bone translation (squash = Top/Body sink, blink = eyes sink into the body).
- Mix: Idle (breathing + blink) and Hop (while walking) are procedural in `src/shared/SlimeAnimator.luau`. Attack, Hurt and Death are authored in `tools/mobs/slime.py` (`CLIPS`) and exported to `src/shared/Data/SlimeAnims.json` (Roblox model axes). No Animation assets or ids to upload.
- Hooks in `FieldController`: a pawn hit makes slimes within 9 studs play Attack, a hit on a slime plays Hurt, a slime leaving the snapshot plays Death (held 1.2 s).
- Meadow, Moss, Brook, Spore and Bramble share the v2 body, 5-bone rig and clips (Brook and Bramble have no mouth: a prop sits there). Jellyking Plop keeps its own Root/Body/Head rig and has no animations yet (SlimeAnimator needs a Top bone, so it skips him).
