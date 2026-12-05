"""Generates dish entries from the Recipe Book tables (docs/recipe_book/03-08) into
src/shared/Data/Dishes.luau, between the GENERATED markers. Numbers follow Part 2 §2.

Run from the repo root:  python tools/gen_dishes.py docs/recipe_book/03_Thornwood_Vale.md [more parts...]
Re-running replaces the whole generated block, so pass every part you want built.
"""
import math
import re
import sys

ING_PATH = "src/shared/Data/Ingredients.luau"
DISH_PATH = "src/shared/Data/Dishes.luau"
BEGIN = "\t-- ===== BEGIN GENERATED (tools/gen_dishes.py) =====\n"
END = "\t-- ===== END GENERATED =====\n"

FLAVORS = ["salty", "sweet", "sour", "bitter", "umami", "fat", "heat", "aroma"]
PINCH = {  # Ingredients.luau pinchFlavor
    "S": {"salty": 4}, "Su": {"sweet": 4}, "V": {"sour": 4, "aroma": 0.5},
    "P": {"heat": 2.5, "aroma": 1.5}, "O": {"fat": 2.5}, "B": {"fat": 3.5, "sweet": 0.5, "aroma": 1},
}
BROWN = {"Sear": 0.5, "Fry": 0.6, "Roast": 0.5, "Bake": 0.35, "Saute": 0.15, "Smoke": 0.2}
WOODS = {"apple": "apple_wood", "oak": "oak_wood", "ironbark": "ironbark"}
DEFAULT_WOOD = "apple_wood"  # ponytail: Vale only; per-biome default wood when other biomes land
VERB = {"Sear": "seared", "Saute": "sautéed", "Simmer": "simmered", "Boil": "boiled", "Roast": "roasted",
        "Bake": "baked", "Fry": "fried", "Smoke": "smoked", "Raw": "raw"}
PLAIN = {"Root": "a root vegetable", "Allium": "an onion of some kind", "Fungi": "mushrooms", "Grain": "flour",
         "Egg": "an egg", "Herb": "a fresh herb", "Fruit": "some fruit", "Meat": "some meat", "Fish": "a fish",
         "Nut": "nuts", "Shellfish": "shellfish"}
SHORT = {"Grain": "flour", "Egg": "egg", "Root": "roots", "Allium": "onion", "Fungi": "mushrooms"}


def load_ingredients():
    out, order = {}, []
    for line in open(ING_PATH, encoding="utf-8"):
        m = re.search(r'\{ id = "(\w+)", name = "([^"]+)", category = "(\w+)", tier = (\d+), value = ([\d.]+)', line)
        if not m:
            continue
        fl = re.search(r"flavor = \{([^}]*)\}", line).group(1)
        sm = re.search(r"smokeFlavor = \{([^}]*)\}", line)
        parse = lambda t: {k: float(v) for k, v in re.findall(r"(\w+) = ([\d.]+)", t)}
        out[m[1]] = {"id": m[1], "name": m[2], "category": m[3], "tier": int(m[4]), "value": float(m[5]),
                     "flavor": parse(fl), "volatile": "volatile = true" in line, "pinch": "pinchesPerUnit" in line,
                     "smoke": parse(sm.group(1)) if sm else None}
        order.append(m[1])
    return out, order


ING, ORDER = load_ingredients()


def concrete(req):
    """Part 2 §2.1 step 1: the ingredient used to compute a component's flavour."""
    if req.get("ingredient"):
        return ING[req["ingredient"]]
    cat = req["category"]
    if cat == "Grain":
        return ING["flour"]
    if cat == "Liquid":
        return ING["water"]
    if cat == "Dairy":
        return ING["milk"]
    pool = [ING[i] for i in ORDER if ING[i]["category"] == cat and not ING[i]["pinch"]]
    return min(pool, key=lambda d: d["tier"])  # min() keeps list order on ties


def parse_comp(text):
    t = text.strip()
    m = re.match(r"`(\w+)`\s*(.*)", t)
    if m:
        req, rest = {"ingredient": m[1]}, m[2]
    else:
        m = re.match(r"\*\*(any (\w+)|Water|Milk)\*\*\s*(.*)", t)
        assert m, f"bad component: {t}"
        req = {"category": m[2] if m[2] else ("Liquid" if m[1] == "Water" else "Dairy")}
        rest = m[3]
    words = rest.split()
    req["method"] = words.pop(0)
    while words:
        w = words.pop(0)
        if w in ("Rare", "Medium", "Done"):
            req["doneness"] = w
        elif w == "crust":
            req["crust"] = float(words.pop(0))
        elif w == "tender":
            req["tender"] = True
        elif w == "opt":
            req["optional"] = True
        else:
            raise ValueError(f"unknown token {w!r} in {t}")
    return req


def parse_season(text):
    out = {}
    for k, n in re.findall(r"(Su|S|P|B|O|V)([\d.]+)", text):
        out[k] = float(n)
    return out


def is_liquid(req):
    return req.get("category") in ("Liquid", "Dairy")


def comp_flavor(req, clue):
    d = concrete(req)
    f = {k: d["flavor"].get(k, 0) * 0.925 for k in FLAVORS}
    if d["volatile"] and req["method"] != "Raw":
        f["aroma"] *= 0.5
    b = req.get("crust", BROWN.get(req["method"], 0))
    f["umami"] += 3 * b
    f["sweet"] += b
    f["aroma"] += 1.5 * b
    if req["method"] == "Smoke":
        hits = [(clue.lower().find(k), w) for k, w in WOODS.items() if k in clue.lower()]
        wood = min(hits)[1] if hits else DEFAULT_WOOD
        for k, x in ING[wood]["smoke"].items():
            f[k] += 2 * x
    return f


def dish_flavor(comps, season, clue):
    flavors, weights = [], []
    potted = [comp_flavor(r, clue) for r in comps if not is_liquid(r) and r["method"] in ("Simmer", "Boil")]
    for r in comps:
        if is_liquid(r):
            liq = concrete(r)["flavor"]
            avg = {k: sum(p[k] for p in potted) / len(potted) if potted else 0 for k in FLAVORS}
            flavors.append({k: 0.5 * avg[k] + liq.get(k, 0) for k in FLAVORS})
            weights.append(1)
        else:
            flavors.append(comp_flavor(r, clue))
            weights.append(0.5 if concrete(r)["category"] == "Herb" else 1)
    mix = {k: sum(fl[k] * w for fl, w in zip(flavors, weights)) / sum(weights) for k in FLAVORS}
    for p, n in season.items():
        for k, x in PINCH[p].items():
            mix[k] += x * n * 0.9
    out = {}
    for k in FLAVORS:
        v = math.floor(min(10, max(0, mix[k])) * 2 + 0.5) / 2
        if v >= 0.5:
            out[k] = v
    return out


def base_price(comps, tier):
    core = [r for r in comps if not r.get("optional") and not is_liquid(r)]
    v = sum(concrete(r)["value"] for r in core)
    x = (8 + 2.4 * v + 3 * len(core)) * (1 + 0.12 * (tier - 1))
    return int(2 * math.floor(x / 2 + 0.5))


def label(req, short=False):
    if req.get("ingredient"):
        return ING[req["ingredient"]]["name"].lower()
    return (SHORT if short else PLAIN).get(req["category"], req["category"].lower())


def join(names):
    return names[0] if len(names) == 1 else ", ".join(names[:-1]) + " and " + names[-1]


def hint1(comps):
    groups = {}
    for r in comps:
        if not r.get("optional") and not is_liquid(r):
            groups.setdefault(r["method"], []).append(label(r))
    text = "; ".join(f"{join(n)} {VERB[m]}" for m, n in groups.items())
    liq = next((r for r in comps if is_liquid(r)), None)
    if liq:
        text += ", in " + ("water" if liq["category"] == "Liquid" else "milk")
    return text[0].upper() + text[1:] + "."


def hint2(comps):
    core = [r for r in comps if not is_liquid(r)]
    for r in core:
        if r.get("tender"):
            return f"The {label(r, True)} is tough - it needs a long, gentle cook in liquid."
    for r in core:
        if r.get("doneness") == "Rare":
            return f"Keep the {label(r, True)} rare."
        if r.get("doneness") == "Medium":
            cat = concrete(r)["category"]
            if cat == "Egg":
                return "While the yolk still trembles."
            if cat in ("Fish", "Shellfish"):
                return "Barely opaque."
            return f"Take the {label(r, True)} off while the middle is still pink."
    for r in core:
        if r.get("crust", 0) >= 0.8:
            return f"Give the {label(r, True)} a deep, dark crust."
    if any(r["method"] == "Smoke" for r in core):
        return "Low heat and patience - smoke is slow."
    for r in core:
        if r["method"] == "Raw":
            return f"The {label(r, True)} never touches the heat."
    return "Cooked through, but not a moment longer."


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def num(x):
    return str(int(x)) if x == int(x) else str(x)


def lua_req(r):
    parts = [f'ingredient = "{r["ingredient"]}"' if r.get("ingredient") else f'category = "{r["category"]}"',
             f'method = "{r["method"]}"']
    if r.get("doneness"):
        parts.append(f'doneness = "{r["doneness"]}"')
    if "crust" in r:
        parts.append(f"crust = {num(r['crust'])}")
    if r.get("tender"):
        parts.append("tender = true")
    if r.get("optional"):
        parts.append("optional = true")
    return "{ " + ", ".join(parts) + " }"


def rows(path):
    for line in open(path, encoding="utf-8"):
        if not line.startswith("| `"):
            continue
        cols = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cols) == 9:  # fusion tables carry a Biomes column
            del cols[3]
        yield cols


def build(paths):
    out, seen = [], set()
    for path in paths:
        out.append(f"\t-- {path.split('/')[-1]}\n")
        for did, name, tier, comps_t, season_t, temp, rustic, clue in rows(path):
            did, tier, clue = did.strip("`"), int(tier), clue.strip('"')
            assert did not in seen, did
            seen.add(did)
            comps = [parse_comp(c) for c in comps_t.split("·")]
            fl = dish_flavor(comps, parse_season(season_t), clue)
            flavor = ", ".join(f"{k} = {num(v)}" for k, v in fl.items())
            hints = ", ".join(lua_str(h) for h in (hint1(comps), hint2(comps), clue))
            out.append("\t{\n")
            out.append(f"\t\tid = \"{did}\", name = {lua_str(name)}, tier = {tier}, rusticName = {lua_str(rustic)},\n")
            if any(is_liquid(r) for r in comps):
                out.append("\t\trestorative = true,\n")
            out.append("\t\tcomponents = {\n" + "".join(f"\t\t\t{lua_req(r)},\n" for r in comps) + "\t\t},\n")
            out.append(f"\t\tflavor = {{ {flavor} }}, serveTemp = {int(temp)}, basePrice = {base_price(comps, tier)},\n")
            out.append(f"\t\thints = {{ {hints} }},\n\t}},\n")
    return "".join(out), len(seen)


if __name__ == "__main__":
    block, n = build(sys.argv[1:])
    s = open(DISH_PATH, encoding="utf-8").read()
    if BEGIN in s:
        a, b = s.index(BEGIN), s.index(END) + len(END)
        s = s[:a] + BEGIN + block + END + s[b:]
    else:
        anchor = "}\n\nlocal byId"
        s = s.replace(anchor, BEGIN + block + END + anchor, 1)
    open(DISH_PATH, "w", encoding="utf-8", newline="").write(s)
    print(f"wrote {n} dishes")
