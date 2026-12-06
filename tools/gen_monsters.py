"""Builds the Vale monster roster from docs/HEARTHBOUND_15_Thornwood_Vale_Master.md.

Writes marked blocks into src/shared/Data/Monsters.luau (defs, trophies, materials), WorldLayout.luau (lairs)
and the zone caps in Zones.luau. Re-run after editing the doc tables or the dicts below:
    python tools/gen_monsters.py
Regular monsters (24) and bosses (21) come from the doc's tables. The 16 Doc 14 monsters are not in the
repo, so they are designed here from the stat curve (hp ~ 11*L+15, atk ~ 1.3*L+4); replace them if Doc 14 turns up.
"""
import re

DOC = "docs/HEARTHBOUND_15_Thornwood_Vale_Master.md"
MON = "src/shared/Data/Monsters.luau"
WL = "src/shared/Data/WorldLayout.luau"
B = "\t-- ===== BEGIN GENERATED (tools/gen_monsters.py) =====\n"
E = "\t-- ===== END GENERATED =====\n"

doc = open(DOC, encoding="utf-8").read()
ING = set(re.findall(r'id = "(\w+)"', open("src/shared/Data/Ingredients.luau", encoding="utf-8").read()))
ZONES = {"Meadow Edge": "MeadowEdge", "Whisperwood": "Whisperwood", "Riverbend": "Riverbend", "Old Grove": "OldGrove"}


def snake(s):
    return re.sub(r"[^a-z0-9]+", "_", s.lower()).strip("_")


def pascal(s):
    return "".join(w.capitalize() for w in re.findall(r"[A-Za-z0-9]+", s))


def num(x):
    x = float(str(x).replace(",", ""))
    return str(int(x)) if x == int(x) else str(round(x, 3))


# ---------------------------------------------------------------- drops
def parse_drops(text):
    out = []
    for part in text.split("·"):
        part = part.strip()
        if not part or part == "none":
            continue
        ids = re.findall(r"`(\w+)`", part)
        ch = re.search(r"(\d+)%", part)
        chance = int(ch.group(1)) / 100 if ch else 1.0
        if "gold" in ids:
            m = re.search(r"(\d+) to (\d+)", part)
            out.append(("Gold", "gold", chance, int(m[1]), int(m[2])))
            continue
        q = re.search(r"\((\d+)(?: to (\d+))?\)", part)
        lo, hi = (int(q[1]), int(q[2] or q[1])) if q else (1, 1)
        for i in ids:
            kind = "Consumable" if i == "recipe_scrap" else "Ingredient" if i in ING else "Material"
            out.append((kind, i, chance, lo, hi))
    return out


def lua_drops(drops):
    return "{ " + ", ".join(
        f'{{ kind = "{k}", id = "{i}", chance = {num(c)}, min = {lo}, max = {hi} }}' for k, i, c, lo, hi in drops) + " }"


# ---------------------------------------------------------------- tables from the doc
def table_rows(header_start):
    rows, on = [], False
    for line in doc.splitlines():
        if line.startswith(header_start):
            on = True
            continue
        if on:
            if not line.startswith("|"):
                if rows:
                    break
                continue
            if set(line) <= set("|- "):
                continue
            rows.append([c.strip() for c in line.strip().strip("|").split("|")])
    return rows


def all_tables(header_start):
    out, cur, hit = [], [], False
    for line in doc.splitlines():
        if line.startswith(header_start):
            hit, cur = True, []
            continue
        if hit:
            if line.startswith("|"):
                if not set(line) <= set("|- "):
                    cur.append([c.strip() for c in line.strip().strip("|").split("|")])
            elif cur:
                out.append(cur)
                hit, cur = False, []
    return out


reg = {}
for t in all_tables("| Monster | Lv | hp |"):
    for r in t:
        reg[r[0]] = r
dropmap = {r[0]: r[1] for t in all_tables("| Monster | Drops |") for r in t}

FAM = {"Goblin": "Humanoid", "Bandit": "Humanoid", "Orc": "Humanoid", "Sporeling": "Plant", "Sapling": "Plant", "Gnarlroot": "Plant",
       "Dusk": "Flyer", "Giant": "Beast", "Razorfin": "Beast", "Dire": "Beast", "Barrow": "Undead", "Hollow": "Undead", "Gravebound": "Undead"}
GREY = {  # family -> (size, colour, shape)
    "Humanoid": ((2.2, 3.6, 2.2), (110, 140, 70), "Block"), "Beast": ((2.8, 3, 5.5), (120, 100, 80), "Block"),
    "Flyer": ((2.6, 2, 2.6), (150, 130, 170), "Ball"), "Shell": ((5, 2.2, 4), (130, 120, 90), "Block"),
    "Slime": ((4, 3, 4), (110, 190, 130), "Ball"), "Undead": ((2.4, 4.2, 2.4), (210, 210, 195), "Block"),
    "Plant": ((3.4, 6.5, 3.4), (70, 105, 55), "Block"),
}
GROUP = {"Rabble": (2, 3), "Warband": (2, 3)}
SPECIFIC_GREY = {"Orc": ((3.2, 5.2, 3.2), (85, 120, 70)), "Bandit": ((2.2, 3.6, 2.2), (140, 100, 70)), "Goblin": ((1.8, 3, 1.8), (110, 150, 70))}


def family_of(name):
    if name == "Giant Spider":
        return "Beast"
    return FAM.get(name.split()[0], "Humanoid")


def grey(name, fam, scale=1.0):
    size, col, shape = GREY[fam]
    first = name.split()[0]
    if first in SPECIFIC_GREY and fam == "Humanoid":
        size, col = SPECIFIC_GREY[first]
    s = ", ".join(num(x * scale) for x in size)
    return f'{{ size = Vector3.new({s}), color = Color3.fromRGB({col[0]}, {col[1]}, {col[2]}), shape = "{shape}" }}'


defs = []


def emit(d):
    out = ["\t{\n\t\t" + f'id = "{d["id"]}", name = "{d["name"]}", asset = "{d["asset"]}", level = {d["level"]},']
    out.append(f'\t\thp = {num(d["hp"])}, attack = {num(d["atk"])}, defense = {num(d["def"])}, crit = {num(d["crit"])}, dodge = {num(d["dodge"])}, '
               f'speed = {num(d["speed"])}, aggro = {num(d["aggro"])}, leash = {num(d["leash"])}, interval = {num(d["int"])}, xp = {num(d["xp"])},')
    extra = [f'family = "{d["family"]}"']
    if d.get("traits"):
        extra.append("traits = { " + ", ".join(f'"{t}"' for t in d["traits"]) + " }")
    if d.get("group"):
        extra.append(f'group = {{ {d["group"][0]}, {d["group"][1]} }}')
    for k in ("boss", "lair", "trophy"):
        if d.get(k):
            extra.append(f'{k} = "{d[k]}"')
    if d.get("escort"):
        extra.append("escort = { " + ", ".join(f'"{e}"' for e in d["escort"]) + " }")
    out.append("\t\t" + ", ".join(extra) + ",")
    if d.get("script"):
        out.append("\t\tscript = {\n" + "".join(f"\t\t\t{r},\n" for r in d["script"]) + "\t\t},")
    if d.get("stand"):
        out.append(f'\t\tstand = {d["stand"]},')
    if d.get("skills"):
        out.append("\t\tskills = {\n" + "".join(f"\t\t\tskill{r},\n" for r in d["skills"]) + "\t\t},")  # skill{...}: Monsters.luau's per-literal type check
    if d.get("rewards"):
        out.append("\t\trewards = {\n" + "".join(f"\t\t\t{k} = {lua_drops(v)},\n" for k, v in d["rewards"].items()) + "\t\t},")
    out.append(f'\t\tdrops = {lua_drops(d["drops"])},')
    out.append(f'\t\tgreybox = {d["grey"]},\n\t}},')
    return "\n".join(out) + "\n"


# ---------------------------------------------------------------- regular monsters from the doc (24)
zone_of = {}
cur = None
for line in doc.splitlines():
    m = re.match(r"### 4\.[4-7] New monsters: (.+)", line)
    if m:
        cur = ZONES[m[1].strip()]
    if cur and line.startswith("| ") and not line.startswith("| Monster"):
        c = [x.strip() for x in line.strip().strip("|").split("|")]
        if c[0] in reg and c[0] not in zone_of:
            zone_of[c[0]] = cur
for name, r in reg.items():
    lv, hp, atk, df, crit, dodge, spd, aggro, leash, itv, xp = r[1:12]
    traits = [t.strip() for t in r[12].split(",")]
    fam = family_of(name)
    defs.append(dict(id=snake(name), name=name, asset="Monsters." + pascal(name), level=int(lv), hp=hp, atk=atk, **{"def": df}, crit=crit,
                     dodge=dodge, speed=spd, aggro=aggro, leash=leash, int=itv, xp=xp, family=fam, traits=traits,
                     group=next((GROUP[t] for t in traits if t in GROUP), None), drops=parse_drops(dropmap[name]), grey=grey(name, fam)))

# ---------------------------------------------------------------- the 16 Doc 14 monsters (designed here)
# (id, name, family, level, hp x, atk x, def, crit, dodge, speed, aggro, leash, interval, traits, drops)
D14 = [
    ("dustwing_moth", "Dustwing Moth", "Flyer", 1, .8, .9, 1, .03, .2, 12, 20, 60, 1.8, ["Dust"], [("Material", "moth_dust", .6, 1, 1)]),
    ("field_fox", "Field Fox", "Beast", 3, 1, 1.1, 2, .08, .12, 16, 28, 90, 1.5, ["Pounce"], [("Material", "fox_pelt", .5, 1, 1)]),
    ("bramble_slime", "Bramble Slime", "Slime", 5, 1.15, .9, 4, .03, .01, 6, 20, 60, 2.2, [], [("Ingredient", "slime_gel", .8, 1, 2), ("Ingredient", "bramble_berry", .4, 1, 2), ("Material", "slime_core", .25, 1, 1)]),
    ("meadow_beetle", "Meadow Beetle", "Shell", 6, 1.2, .9, 9, .02, .02, 6, 18, 60, 2.4, ["Harden"], [("Material", "beetle_shell", .5, 1, 1)]),
    ("moss_slime", "Moss Slime", "Slime", 10, 1.15, .9, 6, .03, .01, 6, 20, 60, 2.2, ["Mend"], [("Ingredient", "slime_gel", .8, 1, 2), ("Material", "moss_clump", .45, 1, 1)]),
    ("barkshell_beetle", "Barkshell Beetle", "Shell", 12, 1.25, .9, 16, .02, .02, 6, 18, 60, 2.4, ["Harden", "Thorns"], [("Material", "bark_plate", .5, 1, 1)]),
    ("thornback_boar", "Thornback Boar", "Beast", 14, 1.3, 1.1, 12, .08, .03, 13, 26, 90, 1.9, ["Charge"], [("Ingredient", "thornback_haunch", .7, 1, 1), ("Material", "boar_tusk", .45, 1, 1)]),
    ("hollow_owl", "Hollow Owl", "Flyer", 16, .9, 1.1, 5, .12, .25, 16, 34, 100, 1.6, ["Ambush"], [("Material", "owl_feather", .5, 1, 1)]),
    ("river_otter", "River Otter", "Beast", 9, .9, 1, 5, .06, .14, 15, 26, 70, 1.5, ["Water Dash"], [("Ingredient", "river_perch", .4, 1, 1), ("Material", "otter_pelt", .5, 1, 1)]),
    ("brook_slime", "Brook Slime", "Slime", 12, 1.15, .9, 5, .03, .01, 6, 20, 60, 2.2, [], [("Ingredient", "slime_gel", .8, 1, 2), ("Material", "slime_core", .25, 1, 1)]),
    ("riverbend_dragonfly", "Riverbend Dragonfly", "Flyer", 13, .85, 1.1, 4, .1, .28, 18, 30, 90, 1.5, ["Sting"], [("Material", "dragonfly_wing", .5, 1, 1)]),
    ("riverbed_terrapin", "Riverbed Terrapin", "Shell", 16, 1.25, .9, 20, .02, 0, 5, 16, 50, 2.5, ["Harden"], [("Ingredient", "terrapin_egg", .5, 1, 2), ("Material", "terrapin_shell", .55, 1, 1)]),
    ("spore_slime", "Spore Slime", "Slime", 22, 1.15, .9, 10, .03, .01, 6, 22, 60, 2.3, ["Spore Cloud"], [("Ingredient", "slime_gel", .8, 1, 2), ("Material", "spore_core", .45, 1, 1), ("Ingredient", "truffle", .08, 1, 1)]),
    ("elder_tortoise", "Elder Tortoise", "Shell", 28, 1.6, .85, 34, .02, 0, 4, 16, 50, 2.8, ["Harden", "Mend"], [("Material", "tortoise_shell", .55, 1, 1), ("Ingredient", "moonleaf", .12, 1, 1)]),
]
for id_, name, fam, lv, hx, ax, df, crit, dodge, spd, aggro, leash, itv, traits, drops in D14:
    defs.append(dict(id=id_, name=name, asset="Monsters." + pascal(name), level=lv, hp=round((11 * lv + 15) * hx), atk=round((1.3 * lv + 4) * ax),
                     **{"def": df}, crit=crit, dodge=dodge, speed=spd, aggro=aggro, leash=leash, int=itv, xp=4 * lv + 2, family=fam,
                     traits=traits, drops=drops + [("Consumable", "recipe_scrap", .1, 1, 1)], grey=grey(name, fam)))

# Summons reuse their parent's model, scaled down.
spider = next(x for x in defs if x["id"] == "giant_spider")
defs.append(dict(spider, id="spiderling", name="Spiderling", hp=round(float(spider["hp"]) * .35), atk=round(float(spider["atk"]) * .35), xp=0,
                 traits=[], group=None, drops=[], grey=grey("Giant Spider", "Beast", .5)))

# ---------------------------------------------------------------- bosses
BOSS = {  # table name -> (id, trophy id, lair id)
    "Snaggletooth, Goblin Chief": ("snaggletooth", "snaggletooths_tooth", "goblin_burrow"),
    "Jellyking Plop": ("jellyking_plop", "jelly_crown", "jelly_pond"),
    "Old Red, the Great Fox": ("old_red", "old_reds_brush", "old_reds_den"),
    "Queen Vespa": ("queen_vespa", "queen_vespas_comb", "wasp_hollow"),
    "Ashfang, the Pack Lord": ("ashfang", "ashfangs_hide", "ashfangs_ridge"),
    "Skarg Eyegouger, Goblin Warchief": ("skarg", "warchiefs_banner", "skargs_hollow"),
    "Silkmother Vyra": ("silkmother_vyra", "silken_cocoon", "webbed_glade"),
    "Old Tusk, King of the Thornbacks": ("old_tusk", "old_tusks_tusk", "thornback_wallow"),
    "Redhand Rafe, Bandit Captain": ("redhand_rafe", "rafes_red_glove", "redhand_camp"),
    "Mudclaw, the Crab King": ("mudclaw", "crab_kings_claw", "mudclaw_shallows"),
    "Gar, the Razorfin Tyrant": ("gar", "gars_fin", "gars_pool"),
    "Brakka Skullsplitter, Orc Chieftain": ("brakka", "brakkas_skullsplitter", "orc_palisade"),
    "Sir Aldric, the Hollow Knight": ("sir_aldric", "aldrics_helm", "ruined_chapel"),
    "The Lanternbearer": ("lanternbearer", "everburning_lantern", "lantern_glade"),
    "Grogg, the Moss Troll": ("grogg", "groggs_club", "moss_bridge"),
    "Skarn, the Barrow Warden": ("skarn", "skarns_skull", "barrow_hill"),
    "Mother Briar, the Thorn Queen": ("mother_briar", "mother_briars_bloom", "briar_heart"),
    "Hollowhorn, the Wild Hunt Stag": ("hollowhorn", "hollowhorns_crown", "hollowhorns_moonglade"),
    "Old Snapjaw, the River Titan": ("old_snapjaw", "old_snapjaws_shell", "snapjaws_deep"),
    "Thornfather, the Elder Treant": ("thornfather", "thornfathers_heartwood", "thornfathers_heart"),
    "Gorgrim Ironjaw, the Orc Warlord": ("gorgrim_ironjaw", "gorgrims_iron_jaw", "ironjaw_war_camp"),
}
TROPHY_NAMES = {
    "snaggletooths_tooth": "Snaggletooth's Tooth", "jelly_crown": "Jelly Crown", "old_reds_brush": "Old Red's Brush", "queen_vespas_comb": "Queen Vespa's Comb",
    "ashfangs_hide": "Ashfang's Hide", "warchiefs_banner": "Warchief's Banner", "silken_cocoon": "Silken Cocoon", "old_tusks_tusk": "Old Tusk's Tusk",
    "rafes_red_glove": "Rafe's Red Glove", "crab_kings_claw": "Crab King's Claw", "gars_fin": "Gar's Fin", "brakkas_skullsplitter": "Brakka's Skullsplitter",
    "aldrics_helm": "Aldric's Helm", "everburning_lantern": "Everburning Lantern", "groggs_club": "Grogg's Club", "skarns_skull": "Skarn's Skull",
    "mother_briars_bloom": "Mother Briar's Bloom", "hollowhorns_crown": "Hollowhorn's Crown", "old_snapjaws_shell": "Old Snapjaw's Shell",
    "thornfathers_heartwood": "Thornfather's Heartwood", "gorgrims_iron_jaw": "Gorgrim's Iron Jaw",
}
# Regular-monster skills: Lua table text, vocabulary in src/shared/Data/Monsters.luau (Skill type). Damage = attack x mult.
SKILLS = {
    "goblin_scout": [
        '{ id = "Stab", mult = 1.0, wind = 0.25, rec = 0.45, cd = 0, maxR = 5, arc = 55, reach = 6.5, w = 5 }',
        '{ id = "Slash", mult = 1.3, wind = 0.4, rec = 0.5, cd = 4, maxR = 5, arc = 130, reach = 7, w = 3 }',
        '{ id = "Puncture", mult = 0.9, wind = 0.35, rec = 0.5, cd = 7, maxR = 5, arc = 40, reach = 6.5, fx = { "bleed", 4, 0.3 }, w = 3 }',
        '{ id = "Lunge", kind = "dash", mult = 1.5, wind = 0.5, rec = 0.6, cd = 9, minR = 7, maxR = 15, width = 5, reach = 4, w = 4 }',
        '{ id = "Flurry", mult = 0.5, hits = 3, gap = 0.2, wind = 0.3, rec = 0.5, cd = 10, maxR = 5, arc = 70, reach = 6.5, below = 0.5, w = 4 }',
    ],
    "goblin_scrapper": [
        '{ id = "Bonk", mult = 1.0, wind = 0.35, rec = 0.5, cd = 0, maxR = 5, arc = 70, reach = 6.5, w = 5 }',
        '{ id = "Smash", mult = 1.6, wind = 0.6, rec = 0.7, cd = 7, maxR = 5, arc = 50, reach = 6.5, w = 3 }',
        '{ id = "Sweep", mult = 1.1, wind = 0.45, rec = 0.55, cd = 5, maxR = 5, arc = 150, reach = 7, w = 3 }',
        '{ id = "Pound", mult = 0.9, wind = 0.5, rec = 0.7, cd = 10, maxR = 5, arc = 360, reach = 6.5, below = 0.6, w = 4 }',
    ],
    "goblin_slinger": [
        '{ id = "Shot", kind = "shot", mult = 1.0, wind = 0.4, rec = 0.5, cd = 0, minR = 6, maxR = 26, width = 2.5, reach = 30, w = 5 }',
        '{ id = "TwinShot", kind = "shot", mult = 0.7, hits = 2, gap = 0.35, wind = 0.4, rec = 0.5, cd = 6, minR = 6, maxR = 26, width = 2.5, reach = 30, w = 3 }',
        '{ id = "Lash", mult = 0.8, wind = 0.3, rec = 0.5, cd = 0, maxR = 6, arc = 80, reach = 6.5, w = 4 }',
    ],
    "goblin_sneak": [
        '{ id = "Jab", mult = 0.9, wind = 0.2, rec = 0.35, cd = 0, maxR = 5, arc = 50, reach = 6.2, w = 5 }',
        '{ id = "DoubleSlice", mult = 0.65, hits = 2, gap = 0.2, wind = 0.25, rec = 0.45, cd = 4, maxR = 5, arc = 100, reach = 6.5, w = 4 }',
        '{ id = "Backstab", kind = "dash", mult = 1.6, wind = 0.35, rec = 0.5, cd = 9, minR = 7, maxR = 18, width = 4, reach = 4, fx = { "bleed", 3, 0.25 }, w = 4 }',
    ],
    "goblin_bomber": [
        '{ id = "Lob", kind = "blast", mult = 1.2, wind = 0.7, rec = 0.6, cd = 0, minR = 6, maxR = 22, reach = 5, w = 5 }',
        '{ id = "Barrage", kind = "blast", mult = 0.6, hits = 3, gap = 0.45, wind = 0.7, rec = 0.6, cd = 10, minR = 6, maxR = 22, reach = 4, w = 3 }',
        '{ id = "Whack", mult = 0.8, wind = 0.35, rec = 0.5, cd = 0, maxR = 6, arc = 90, reach = 6.5, w = 4 }',
    ],
    "goblin_shaman": [
        '{ id = "HexBolt", kind = "blast", mult = 1.0, wind = 0.6, rec = 0.5, cd = 0, minR = 6, maxR = 24, reach = 3.5, fx = { "slow", 3 }, w = 5 }',
        '{ id = "CrowStrike", kind = "shot", mult = 0.9, wind = 0.45, rec = 0.5, cd = 5, minR = 6, maxR = 24, width = 3, reach = 28, w = 3 }',
        '{ id = "StaffBash", mult = 0.9, wind = 0.4, rec = 0.5, cd = 0, maxR = 6, arc = 90, reach = 6.5, w = 4 }',
    ],
    "snaggletooth": [
        '{ id = "Chop", mult = 1.0, wind = 0.55, rec = 0.6, cd = 0, maxR = 12, arc = 70, reach = 75, w = 5 }',
        '{ id = "Cleave", mult = 1.1, wind = 0.65, rec = 0.7, cd = 5, maxR = 12, arc = 160, reach = 70, w = 3 }',
        '{ id = "Rush", kind = "dash", mult = 1.4, wind = 0.6, rec = 0.8, cd = 11, minR = 9, maxR = 26, width = 9, reach = 40, w = 4 }',
        '{ id = "Stomp", mult = 1.0, wind = 0.7, rec = 0.8, cd = 14, maxR = 12, arc = 360, reach = 65, below = 0.5, w = 4 }',
    ],
    "skarg": [
        '{ id = "Chop", mult = 1.0, wind = 0.6, rec = 0.6, cd = 0, maxR = 12, arc = 60, reach = 75, w = 5 }',
        '{ id = "CrossCleave", mult = 0.8, hits = 2, gap = 0.35, wind = 0.55, rec = 0.7, cd = 6, maxR = 12, arc = 120, reach = 70, w = 3 }',
        '{ id = "Whirlwind", mult = 0.6, hits = 3, gap = 0.4, wind = 0.5, rec = 0.8, cd = 12, maxR = 12, arc = 360, reach = 70, w = 3 }',
        '{ id = "Charge", kind = "dash", mult = 1.4, wind = 0.6, rec = 0.8, cd = 12, minR = 9, maxR = 26, width = 9, reach = 40, w = 4 }',
    ],
}
STAND = {"goblin_slinger": 20, "goblin_bomber": 16, "goblin_shaman": 18}  # ranged: stop chasing at this distance
# Boss rules: Lua table text. Vocabulary is documented in src/shared/Expedition/Traits.luau.
SCRIPT = {
    "snaggletooth": ['{ t = "hp", at = 0.5, act = "summon", kind = "goblin_scout", n = 2 }'],
    "jellyking_plop": ['{ t = "hp", at = 0.7, act = "summon", kind = "slimelet", n = 2 }', '{ t = "hp", at = 0.4, act = "summon", kind = "slimelet", n = 2 }'],
    "old_red": ['{ t = "start", mult = 1.8 }', '{ t = "hp", at = 0.66, act = "untarget", dur = 3, nextMult = 1.8 }', '{ t = "hp", at = 0.33, act = "untarget", dur = 3, nextMult = 1.8 }'],
    "queen_vespa": ['{ t = "hit", p = 0.35, fx = { "poison", 5 } }', '{ t = "every", s = 20, act = "summon", kind = "giant_wasp", n = 2, cap = 4 }', '{ t = "hp", at = 0.4, act = "enrage", atk = 0, int = 0.75 }'],
    "ashfang": ['{ t = "passive", packBond = 0.1 }', '{ t = "hit", p = 0.3, fx = { "bleed", 4 } }', '{ t = "start", mult = 2 }',
                '{ t = "hp", at = 0.75, act = "summon", kind = "wolf", n = 1 }', '{ t = "hp", at = 0.5, act = "summon", kind = "wolf", n = 1 }', '{ t = "hp", at = 0.25, act = "summon", kind = "wolf", n = 1 }'],
    "skarg": ['{ t = "every", s = 12, act = "buff", who = "goblin_", atk = 0.15, dur = 6, r = 25 }', '{ t = "every", s = 15, act = "bomb", mult = 1.2 }'],
    "silkmother_vyra": ['{ t = "hit", p = 0.35, fx = { "poison", 5 } }', '{ t = "start", fx = { "slow", 6 } }', '{ t = "hp", at = 0.66, act = "summon", kind = "spiderling", n = 3 }', '{ t = "hp", at = 0.33, act = "summon", kind = "spiderling", n = 3 }'],
    "old_tusk": ['{ t = "start", mult = 1.6 }', '{ t = "hp", at = 0.5, act = "strike", mult = 2, fx = { "stagger", 2 } }'],
    "redhand_rafe": ['{ t = "hit", p = 0.25, fx = { "slow", 3 } }', '{ t = "hp", at = 0.5, act = "pulse", dmg = 0, r = 9999, fx = { "slow", 4 } }'],
    "mudclaw": ['{ t = "hp", at = 0.75, act = "harden", def = 0.5, dur = 8 }', '{ t = "hp", at = 0.4, act = "harden", def = 0.5, dur = 8 }', '{ t = "hit", n = 4, mult = 1.5, fx = { "bleed", 4 } }', '{ t = "hp", at = 0.5, act = "summon", kind = "river_crab", n = 2 }'],
    "gar": ['{ t = "start", mult = 1.5 }', '{ t = "hit", p = 0.3, fx = { "bleed", 4 } }', '{ t = "hp", at = 0.5, act = "untarget", dur = 4, nextMult = 1.6 }'],
    "brakka": ['{ t = "passive", warband = 0.05 }', '{ t = "every", s = 12, act = "buff", who = "orc_", atk = 0.15, dur = 6, r = 25 }', '{ t = "hit", n = 3, mult = 1.5 }', '{ t = "hp", at = 0.3, act = "enrage", atk = 0.3, int = 0.8 }'],
    "sir_aldric": ['{ t = "hp", at = 0.6, act = "harden", def = 0.4, dur = 8 }', '{ t = "hit", p = 0.2, fx = { "stagger", 2 } }', '{ t = "death", act = "reassemble", delay = 4, hp = 0.4 }', '{ t = "hp", at = 0.6, act = "summon", kind = "barrow_skeleton", n = 2 }'],
    "lanternbearer": ['{ t = "hit", p = 0.2, fx = { "stagger", 2 } }', '{ t = "every", s = 12, act = "pulse", dmg = 0.6, r = 9999, fx = { "slow", 3 } }', '{ t = "hp", at = 0.5, act = "summon", kind = "grove_wisp", n = 2 }'],
    "grogg": ['{ t = "passive", regen = 0.015, breakDmg = 0.15, breakFor = 6 }', '{ t = "hit", n = 3, mult = 1.5 }', '{ t = "hp", at = 0.3, act = "enrage", atk = 0.3, int = 0.8 }'],
    "skarn": ['{ t = "every", s = 20, act = "summon", kind = "barrow_skeleton", n = 2, cap = 4 }', '{ t = "passive", ward = 0.6, wardKind = "barrow_skeleton", wardMin = 3 }', '{ t = "every", s = 8, act = "pulse", dmg = 0.3, r = 12, fx = { "poison", 4 } }'],
    "mother_briar": ['{ t = "passive", thorns = 0.15, thornsCap = 12 }', '{ t = "every", s = 12, act = "hex", n = 3, fx = { "stagger", 4 } }', '{ t = "every", s = 20, act = "pulse", dmg = 0.8, r = 9999, fx = { "poison", 4 } }',
                     '{ t = "hp", at = 0.66, act = "summon", kind = "bramble_slime", n = 6 }', '{ t = "hp", at = 0.33, act = "summon", kind = "bramble_slime", n = 6 }'],
    "hollowhorn": ['{ t = "hp", at = 0.75, act = "summon", kind = "wolf", n = 3 }', '{ t = "hp", at = 0.5, act = "summon", kind = "wolf", n = 3 }', '{ t = "hp", at = 0.25, act = "summon", kind = "wolf", n = 3 }', '{ t = "hp", at = 0.25, act = "summon", kind = "dire_wolf", n = 1 }',
                   '{ t = "every", s = 15, act = "strike", mult = 2.2, fx = { "stagger", 2 } }', '{ t = "hp", at = 0.5, act = "untarget", dur = 5, heal = 0.05 }'],
    "old_snapjaw": ['{ t = "hp", at = 0.75, act = "harden", def = 1, dur = 5, heal = 0.03 }', '{ t = "hp", at = 0.5, act = "harden", def = 1, dur = 5, heal = 0.03 }', '{ t = "hp", at = 0.25, act = "harden", def = 1, dur = 5, heal = 0.03 }',
                    '{ t = "every", s = 14, act = "pulse", dmg = 0.9, r = 9999, fx = { "stagger", 2 } }', '{ t = "hit", n = 3, mult = 1.5, fx = { "bleed", 4 } }',
                    '{ t = "hp", at = 0.66, act = "summon", kind = "riverbed_terrapin", n = 2 }', '{ t = "hp", at = 0.33, act = "summon", kind = "riverbed_terrapin", n = 2 }'],
    "thornfather": ['{ t = "passive", thorns = 0.1, thornsCap = 15 }', '{ t = "passive", regen = 0.01, needs = "gnarlroot_treant" }', '{ t = "hp", at = 0.8, act = "summon", kind = "gnarlroot_treant", n = 2 }',
                    '{ t = "hp", at = 0.55, act = "summon", kind = "gnarlroot_treant", n = 2 }', '{ t = "hp", at = 0.3, act = "summon", kind = "gnarlroot_treant", n = 2 }',
                    '{ t = "every", s = 7, act = "pulse", dmg = 0.3, r = 14, fx = { "poison", 4 } }', '{ t = "every", s = 18, act = "pulse", dmg = 0, r = 9999, fx = { "slow", 4 } }'],
    "gorgrim_ironjaw": ['{ t = "passive", warband = 0.05 }', '{ t = "every", s = 10, act = "buff", who = "orc_", atk = 0.15, dur = 6, r = 30 }', '{ t = "hit", n = 3, mult = 1.5 }',
                        '{ t = "hp", at = 0.7, act = "summon", kind = "orc_brute", n = 4 }', '{ t = "hp", at = 0.4, act = "summon", kind = "orc_brute", n = 4 }', '{ t = "hp", at = 0.3, act = "enrage", atk = 0.3, int = 0.8 }'],
}
ESCORT = {"snaggletooth": ["goblin_scout"] * 2, "skarg": ["goblin_slinger"] * 2 + ["goblin_shaman"], "redhand_rafe": ["bandit_thug"] * 2 + ["bandit_poacher"],
          "brakka": ["orc_grunt"] * 2 + ["orc_warcaller"], "gorgrim_ironjaw": ["orc_grunt", "orc_raider", "orc_berserker", "orc_warcaller", "orc_brute"]}
ZCOL = {"MeadowEdge": (200, 90, 60), "Whisperwood": (120, 60, 140), "Riverbend": (60, 100, 160), "OldGrove": (150, 40, 60)}
WORLD_ZONE = {"mother_briar": "MeadowEdge", "hollowhorn": "Whisperwood", "old_snapjaw": "Riverbend", "thornfather": "OldGrove", "gorgrim_ironjaw": "OldGrove"}

bosses = []
for world, hdr in ((False, "| # | Boss | Zone | Lv |"), (True, "| # | World boss | Zone | Lv |")):
    for r in table_rows(hdr):
        name = r[1].replace("*", "").strip()
        bid, trophy, lair = BOSS[name]
        zone = WORLD_ZONE.get(bid) or ZONES[r[2]]
        lv, hp, atk, df, crit, dodge, spd, aggro = r[3:11]
        leash, itv, xp = (99999, r[11], r[12]) if world else (r[11], r[12], r[13])
        wide, tall = (24, 45) if world else (12, 28)  # 5x-10x a ~5 stud player
        bosses.append(dict(id=bid, name=name, asset="Bosses." + pascal(bid), level=int(lv), hp=hp, atk=atk, **{"def": df}, crit=crit, dodge=dodge,
                           speed=spd, aggro=aggro, leash=leash, int=itv, xp=xp, family="Boss", boss="world" if world else "mini", lair=lair, trophy=trophy,
                           escort=ESCORT.get(bid), script=SCRIPT[bid], drops=[], zone=zone,
                           grey=f'{{ size = Vector3.new({wide}, {tall}, {wide}), color = Color3.fromRGB({ZCOL[zone][0]}, {ZCOL[zone][1]}, {ZCOL[zone][2]}), shape = "Block" }}'))
assert len(bosses) == 21, len(bosses)
def find(short):
    short = short.replace("*", "").strip()
    return next(b for b in bosses if b["name"].split(",")[0] == short or b["name"].startswith(short))
for r in table_rows("| # | Boss | Guaranteed | Chance | Trophy |"):
    b = find(r[1])
    scraps = 1 if b["id"] in ("snaggletooth", "jellyking_plop", "old_red") else 2
    b["drops"] = parse_drops(r[2]) + parse_drops(r[3]) + [("Consumable", "recipe_scrap", 1.0, scraps, scraps)]
for r in table_rows("| # | Boss | Participation"):
    b = find(r[1])
    top = [("Ingredient" if m[1] in ING else "Material", m[1], 1.0, int(m[2]), int(m[2])) for m in (re.search(r"`(\w+)` \+(\d+)", p) for p in r[4].split("·")) if m]
    b["rewards"] = {"participation": parse_drops(r[2]), "contributor": parse_drops(r[3]), "top3": top}
defs += bosses
for d in defs:
    if d["id"] in SKILLS:
        d["skills"] = SKILLS[d["id"]]
    if d["id"] in STAND:
        d["stand"] = STAND[d["id"]]

# ---------------------------------------------------------------- materials (display names)
used = {"slime_core", "wolf_pelt", "wolf_fang", "wasp_stinger", "crab_shell", "wisp_dust", "bear_pelt"}
for d in defs:
    for k, i, *_ in d["drops"] + [x for v in d.get("rewards", {}).values() for x in v]:
        if k == "Material":
            used.add(i)
NAMES = {"bear_pelt": "Mossback Pelt"}

# ---------------------------------------------------------------- caps / weights (doc 4.8)
caps = {}
for line in doc.splitlines():
    m = re.match(r"\| (Meadow Edge|Whisperwood|Riverbend|Old Grove) \| (\d+) \| (.+) \|$", line)
    if m:
        kinds = []
        for part in m[3].split(" · "):
            nm, w = re.match(r"(.+) (\d+)$", part.strip()).groups()
            kinds += [{"meadow_slime": "slime", "grey_wolf": "wolf"}.get(snake(nm), snake(nm))] * int(w)
        caps[ZONES[m[1]]] = (int(m[2]), kinds)
assert len(caps) == 4
# Testing: every goblin roams the Meadow Edge (the doc puts the others in Whisperwood); drop this to follow the doc again
caps["MeadowEdge"][1].extend(f"goblin_{g}" for g in ("scrapper", "slinger", "sneak", "bomber", "shaman"))
caps["MeadowEdge"] = (14, caps["MeadowEdge"][1])  # x3 in MonsterService = 42 roaming at once, in groups
ids = {d["id"] for d in defs} | {"slime", "wolf", "giant_wasp", "river_crab", "grove_wisp", "mossback_bear", "slimelet"}
for z, (_, kinds) in caps.items():
    for k in kinds:
        assert k in ids, (z, k)

# ---------------------------------------------------------------- write Monsters.luau
body = "".join(emit(d) for d in defs)
body += ('\t{\n\t\tid = "slimelet", name = "Slimelet", asset = "Monsters.Slime", level = 2, hp = 22, attack = 4, defense = 1, crit = 0.02, dodge = 0.02, speed = 7, aggro = 22, leash = 70, interval = 2.2, xp = 0,\n'
         '\t\tfamily = "Slime", drops = {}, greybox = { size = Vector3.new(2, 1.6, 2), color = Color3.fromRGB(120, 210, 110), shape = "Ball" },\n\t},\n')
trophies = "local trophies: { [string]: string } = {\n" + "".join(f'\t{k} = "{v}",\n' for k, v in TROPHY_NAMES.items()) + "}\n"
matlines = "".join(f'\t{i} = "{NAMES.get(i, " ".join(w.capitalize() for w in i.split("_")))}",\n' for i in sorted(used))
s = open(MON, encoding="utf-8").read()
blk = B + body + E
if B in s:
    a, b = s.index(B), s.index(E) + len(E)
    s = s[:a] + blk + s[b:]
else:
    anchor = "}\n\n-- Display names for crafting materials"
    assert anchor in s
    s = s.replace(anchor, blk + anchor, 1)
ms = s.index("local materials: { [string]: string } = {")
me = s.index("\n}\n", ms)
s = s[:ms] + "local materials: { [string]: string } = {\n" + matlines.rstrip("\n") + s[me:]
if "local trophies" in s:
    ts = s.index("local trophies")
    te = s.index("\n}\n", ts) + 3
    s = s[:ts] + trophies + s[te:]
else:
    s = s.replace("local byId: { [string]: Def } = {}", trophies + "\nlocal byId: { [string]: Def } = {}", 1)
s = s.replace("return { list = list, byId = byId, materials = materials }", "return { list = list, byId = byId, materials = materials, trophies = trophies }")
open(MON, "w", encoding="utf-8", newline="").write(s)

# ---------------------------------------------------------------- lairs
LAIRS = [  # id, name, zone, x, z (relative to the Vale origin)
    ("goblin_burrow", "Goblin Burrow", "MeadowEdge", -450, 720), ("jelly_pond", "Jelly Pond", "MeadowEdge", 400, 560),
    ("old_reds_den", "Old Red's Den", "MeadowEdge", -300, 420), ("briar_heart", "The Briar Heart", "MeadowEdge", 330, 780),
    ("wasp_hollow", "Wasp Hollow", "Whisperwood", -250, -150), ("ashfangs_ridge", "Ashfang's Ridge", "Whisperwood", -800, 150),
    ("skargs_hollow", "Skarg's Hollow", "Whisperwood", -650, -200), ("webbed_glade", "The Webbed Glade", "Whisperwood", -300, 190),
    ("thornback_wallow", "The Thornback Wallow", "Whisperwood", -850, -130), ("hollowhorns_moonglade", "Hollowhorn's Moonglade", "Whisperwood", -560, -250),
    ("redhand_camp", "Redhand Camp", "Riverbend", 800, -150), ("mudclaw_shallows", "Mudclaw Shallows", "Riverbend", 610, -40),
    ("gars_pool", "Gar's Pool", "Riverbend", 580, -250), ("snapjaws_deep", "Snapjaw's Deep", "Riverbend", 620, 200),
    ("orc_palisade", "The Orc Palisade", "OldGrove", -600, -600), ("ruined_chapel", "The Ruined Chapel", "OldGrove", -300, -480),
    ("lantern_glade", "Lantern Glade", "OldGrove", 250, -520), ("moss_bridge", "Moss Bridge", "OldGrove", 650, -480),
    ("barrow_hill", "Barrow Hill", "OldGrove", -800, -850), ("thornfathers_heart", "Thornfather's Heart", "OldGrove", -250, -750),
    ("ironjaw_war_camp", "The Ironjaw War Camp", "OldGrove", 700, -880),
]
boss_of_lair = {b["lair"]: b for b in bosses}
lines = "".join(f'\t\t{{ id = "{i}", name = "{n}", zone = "{z}", pos = VALE + Vector3.new({x}, 0, {zz}), boss = "{boss_of_lair[i]["id"]}", world = {str(boss_of_lair[i]["boss"] == "world").lower()} }},\n'
                for i, n, z, x, zz in LAIRS)
w = open(WL, encoding="utf-8").read()
blk = B + "\tlairs = {\n" + lines + "\t},\n" + E
if B in w:
    a, b = w.index(B), w.index(E) + len(E)
    w = w[:a] + blk + w[b:]
else:
    anchor = "\tlake = { center"
    assert anchor in w
    w = w.replace(anchor, blk + anchor, 1)
open(WL, "w", encoding="utf-8", newline="").write(w)

# ---------------------------------------------------------------- zone caps and weights
z = open("src/shared/Data/Zones.luau", encoding="utf-8").read()
for zid, (cap, kinds) in caps.items():
    pat = re.compile(r'(id = "%s".*?monsters = \{ cap = )\d+(, kinds = \{)[^}]*(\} \})' % zid, re.S)
    assert pat.search(z), zid
    z = pat.sub(lambda m: m[1] + str(cap) + m[2] + " " + ", ".join(f'"{k}"' for k in kinds) + " " + m[3], z, count=1)
open("src/shared/Data/Zones.luau", "w", encoding="utf-8", newline="").write(z)
print(len(defs), "defs;", len(used), "materials;", len(LAIRS), "lairs")
