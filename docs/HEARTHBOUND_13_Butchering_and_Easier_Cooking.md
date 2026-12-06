# Hearthbound 13: Butchering, Byproducts and Easier Cooking

**Status (2026-12-06):** the user's directions below are decided. Every number and detail is **PROPOSED** unless it is marked decided.

**Decided directions:**
1. The **player butchers the animal by hand**, and earns a new **Butchering skill** doing it.
2. Loin and leg stay the focus. Other parts of the animal (skin, head, brain, intestine, heart and so on) are **future** uses, not built now.
3. The cook step (step 2.5 of Hearthbound 12) and seasoning (step 2.6) should be **a little easier, but not easy**.
4. **Chefs (future):** the one who butchers and cooks in general will later be **chefs**, NPCs for the kitchen. They are **not planned yet**. Adventurers do not butcher. For now the player does all of it.

This doc replaces Hearthbound 12 sections 2.3 (butchering part), 2.5 and 2.6 where they differ.

**Alpha scope (decided 2026-12-06):** for alpha, **keep the current one-click butchering** (section 1 and 2 are post-alpha). The easier-cooking and easier-seasoning changes (sections 3 and 4) are the ones to take into account. See section 8 for the comparison with the game as built.

---

## 1. Butchering by hand

### 1.1 The idea

Today butchering is one click that turns a carcass into cuts. Now it is a short, hands-on station task. The player's skill decides how clean the cuts are.

- **Where:** a butchering board in the kitchen.
- **Input:** the same language as the cutting minigame (timed taps and tracing a guide line), so it feels familiar.
- **Length:** rabbit about 15 seconds, deer about 30, golden boar about 45 (placeholder).
- **Same four stages for every animal**, so players learn it once.

### 1.2 The four stages (rabbit)

| Stage | What the player does | If done badly ("ragged") |
|---|---|---|
| 1. **Skin** | Drag along the guide to pull the pelt off | Torn pelt (matters later, for leather) |
| 2. **Clean** | Hold steady to remove the innards without puncturing | **Taint:** all cuts lose 1 star |
| 3. **Loin** | Trace along the spine to lift the loin strips | The loins lose 1 star |
| 4. **Legs** | Tap the hip joints in rhythm to free the legs | The legs lose 1 star |

- Each stage is scored **Clean**, **OK** or **Ragged**. Clean and OK keep the carcass's stars; Ragged takes one star off what it touches (never below 1).
- Cuts still inherit the carcass's quality otherwise (as today).
- **Yield stays as designed: 2 loin and 2 leg** from a rabbit. Cheapness is handled by the byproducts below, not by changing these counts.

### 1.3 The Butchering skill (placeholder numbers)

- **XP** per animal: bigger animal, more XP. Clean stages give full XP, ragged stages give half.
- **Level effects:**

| Level | Effect |
|---|---|
| 1 | Can butcher small game (rabbit) |
| 3 | The guide windows are 20% wider |
| 5 | Recommended for medium game (deer): below it the windows are narrower, never locked out |
| 8 | **Quick Butcher:** one tap, standard result (every cut keeps the carcass's stars), half XP. For when you just want speed. |
| 10 | Pelt comes off at full quality (for future leather) |
| 15 | Recommended for large game (golden boar) |
| 20+ | Future: processing offal, sinew and bones |

- Butchering is a **player** skill. Adventurers do not butcher (decided 2026-12-06). In the future, chefs take over this work (see section 6).

---

## 2. Byproducts (future, not built now)

A whole animal is more than loin and leg. These are **planned**; only the data slot is reserved now (a `byproducts` list on each carcass), so nothing needs reworking later.

| Part (rabbit) | Planned use |
|---|---|
| **Pelt (skin)** | Leather for armour making. Can be collected now as a crafting material, like the existing wolf pelt |
| Head | Cooking (stock) or trophies |
| Brain | Tanning the pelt (traditional) or a rare ingredient |
| Heart, liver, kidneys | Offal dishes (rich, high umami; likes of noble and critic customers) |
| Intestine | Sausage casings, cord |
| Bones | Stock and tools |
| Fat | Tallow (cooking fat, candles) |
| Feet | Charms |

Other animals follow the same idea: deer (hide, antlers, sinew, bones), golden boar (hide, tusks), fish (bones, roe).

**Display:** in the butchering station, unused byproducts show as locked slots ("Pelt: kept for armour making") so players can see the future value.

---

## 3. Easier cooking (step 2.5), but not easy

**Principle:** keep the decisions, remove the bookkeeping.

**Kept (still the skill):** which station and method (a Simmer is not a Boil), how small to cut, what goes in first, when to pull it off the heat, how dark to sear, when to add herbs.

**Removed or softened:**

1. **No separate "tender" check.** Tender is folded into the doneness bar. A tough cut (rabbit leg) reaches the **Done** stage only after a long time in moist heat. In dry heat it stalls at Medium. The player just watches one bar per ingredient. Hint 1 for stews ("legs need a long, gentle simmer") still teaches the rule.
   - For Claude Code: for tough cuts (toughness over 0.4), the stage is the lower of the temperature stage and the tenderness stage. The matcher's `tender` factor and the tough-cut texture penalty are no longer needed.
2. **One clear doneness bar** per ingredient (Raw, Rare, Medium, Done, Overcooked, Burnt) with colour zones, plus sound and visual cues (sizzle, steam, bubbling). No raw numbers (degrees, thermal dose) are shown to the player.
3. **A little more forgiveness in scoring** (tuning, to be tested): one stage off scores 0.65 instead of 0.55; two stages off 0.25 instead of 0.2.

**Not changed:** protein doneness windows stay narrow (the skill), burning still happens, and the sear and crust choices still matter.

---

## 4. Easier seasoning (step 2.6), but not easy

1. **One tap is one pinch.** No counting or measuring.
2. **A free, unlimited taste spoon.** Tasting costs nothing and is instant.
3. **Clearer taste feedback:** it names the biggest gap, its direction and its strength ("needs a touch more salt", "far too salty"). Only the two worst gaps are shown.
4. **Slightly more forgiving flavour scoring** (tuning, to be tested): the "Balanced" threshold moves from 0.8 to 1.0, and the flavour penalty is softened by about 15%.
5. **The Journal remembers the best seasoning** of a discovered dish ("last good batch: 4 salt, 1 pepper"). A new dish is still a puzzle; a repeat cook is quick. This also fits batch cooking and fast play.
6. **One timing rule stays:** aromatics (herbs, vinegar) lose aroma with heat, so they go in last.

**Why it is still not easy:** the player must still know what the dish wants (hints, tasting), the right seasoning for each dish is different, and over-seasoning still costs points.

---

## 5. What changes in Hearthbound 12

| Hearthbound 12 | Change |
|---|---|
| 2.3 Prep, Butcher | Becomes the four-stage hand butchering (section 1). The loin and leg counts are unchanged. |
| 2.5 Cook, "tender meter" | Removed; folded into the doneness bar (section 3). |
| 2.5 Cook, numbers | Not shown to the player. |
| 2.6 Season and taste | Section 4. |
| Worked example, "Butcher" row | The player does the four stages; skill sets how clean the cuts are. |
| Worked example, "rushed leg" row | The leg simply stays at Medium until it is soft enough; no separate tender message. |

---

## 6. Chefs (future, not planned)

**Decided (2026-12-06):** butchering and general cooking will later be done by **chefs**, NPCs who work only in the kitchen. They are **not planned yet**: no hiring, skills, wages or limits are designed. Until they exist, the player butchers and cooks everything.

Why it matters now (low cost, no extra work today):

- Keep the butchering and cooking steps **data-driven** (stages, cuts, methods and results come from tables), so an NPC could later run the same steps and get a result from their skill instead of a minigame.
- Do not build adventurer butchering or cooking. Adventurers gather and fight; chefs are a separate NPC role.
- Quick Butcher (level 8) and the Journal's remembered seasoning already give the player a fast path; chefs would be the hands-off path on top of them.

Everything about chefs goes into Hearthbound 11 (E7) until the user wants to design them.

---

## 7. Open questions

See Hearthbound 11, section F, for the list with suggested defaults. Adventurer butchering (F4) is decided: player only, chefs later.

---

## 8. Comparison with the game as built (2026-12-06)

Source: `COOKING.md` and `src/shared/Cooking/Cook.luau`. Alpha decision: **keep today's butchering**; apply the cooking and seasoning changes.

| Topic | Game today | This doc | Alpha plan |
|---|---|---|---|
| Butchering | `KitchenButcher`: one click, carcass becomes its `butcherInto` cuts, cuts inherit quality | Four-stage hand minigame, Butchering skill, ragged stages cost a star | **Keep one click.** Post-alpha. |
| Butchering skill and XP | None | Levels 1 to 20+, Quick Butcher at 8 | Post-alpha |
| Byproducts | None (`butcherInto` only) | `byproducts` list on carcasses, locked slots in UI | Post-alpha. Optional: add an empty `byproducts` field now so data needs no rework. |
| Chefs | Mastery 50 "hired cook" tracked, does nothing | NPC chefs, not planned | Nothing; keep steps data-driven |
| Tender | Separate `tender` per component. Tough cuts (toughness > 0.4) need long moist heat. Matcher checks `tender < 0.8` (Cook.luau ~601) and texture (weight 0.10) includes tender | Fold into doneness: stage = lower of temperature stage and tenderness stage for toughness > 0.4. Drop matcher `tender` factor and texture penalty | **Do.** Changes `Cook` stage logic, `evaluate`, matcher, and `tests/cook.test.luau`. |
| Doneness bar | Six stages exist (Raw to Burnt). Numbers (temps, dose) are in code; check what the client shows | One bar per ingredient with colour zones and sizzle, steam and bubble cues; no raw numbers | **Do** (client: `KitchenController`). Audit that no degrees or dose reach the UI. |
| Stage scoring | `({1, 0.55, 0.2})` for 0, 1, 2 stages off (Cook.luau 548) | 1, 0.65, 0.25 | **Do**, one-line change. Playtest. |
| Season action | `KitchenSeason(target, id)`: one pinch per call | One tap is one pinch | Already matches |
| Taste | `KitchenTaste`: returns text plus doneness remarks. Not stated as free; check pinch or cost | Free, unlimited, instant spoon | Verify it costs nothing; make it so if not |
| Taste text | `tasteText`: top gap, plus a second gap if weight ≥ 1.2. Strength bands at 2.2. Phrases from `PHRASES` | Names gap, direction, strength; two worst gaps shown | Mostly there. Show second gap at a lower threshold or always when ≥ "Balanced" limit; check `PHRASES` wording ("a touch more", "far too"). |
| Balanced threshold | 0.8 (Cook.luau 469) | 1.0 | **Do**, one-line change |
| Flavour penalty | RMS similarity, weight 0.30 | Soften about 15% | **Do** in flavour similarity; tune with tests |
| Journal best seasoning | Journal has clues, mastery; no remembered recipe | Remember best seasoning per discovered dish | **Do**, new profile field, so needs a schema migration (currently v4) |
| Aromatics last | Volatile aroma fades with heat (`keep`) | Same rule | Already matches |
| Burning, sear, narrow protein windows | As described | Unchanged | Unchanged |

### Alpha to-do from this doc (cooking only)
- [ ] Fold tender into the doneness stage (toughness > 0.4); remove matcher `tender` factor and texture tender penalty; update `tests/cook.test.luau`.
- [ ] Doneness bar UI with colour zones and cues; no raw numbers shown.
- [ ] Stage scoring 1 / 0.65 / 0.25.
- [ ] Taste spoon free and unlimited; taste text shows the two worst gaps with strength.
- [ ] "Balanced" threshold 0.8 to 1.0; flavour penalty about 15% softer.
- [ ] Journal remembers the best seasoning per discovered dish (schema v5).
- [ ] Update `COOKING.md` (sections 3, 5, 6) in the same change, per project rules.

### Not for alpha
Hand butchering, Butchering skill, byproducts, Quick Butcher, chefs.
