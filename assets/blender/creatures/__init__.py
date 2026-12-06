"""Monster and boss models (Monsters.<Name>, Bosses.<Name> in Data/Assets). Low-poly, palette-coloured, standing on z = 0
and facing +Y (Roblox front). Colours come from each def's greybox colour (Data/Monsters.luau), so a model matches
the stand-in it replaces. Archetypes: slime, quad, biped, flyer, shell, treant, spider, crab, fish, wraith, wisp.
Each is built at natural size and scaled so its height (or length for quads) matches the greybox; AssetLoader fits it
to the greybox box anyway. Rigging/animation is done in Roblox (AnimationController), these are static meshes."""
import math
import os
import random
import re

import palette as P
from geo import Geo, M, box, cyl, tube

TRIS = 3000
SRC = os.path.join(os.path.dirname(__file__), "..", "..", "..", "src", "shared", "Data", "Monsters.luau")


def specs():
    """{AssetName: dict(group, size=(w, h, d), rgb, family, boss)} from the generated + hand-written defs."""
    s = open(SRC, encoding="utf-8").read()
    out = {}
    for blk in re.findall(r"\{\n\t\tid = .*?\n\t\},", s, re.S):
        m = re.search(r'asset = "(\w+)\.(\w+)"', blk)
        if not m:
            continue
        sz = re.search(r"size = Vector3.new\(([^)]*)\)", blk)[1].split(",")
        rgb = tuple(int(x) for x in re.search(r"Color3.fromRGB\(([^)]*)\)", blk)[1].split(","))
        fam = re.search(r'family = "(\w+)"', blk)
        out.setdefault(m[2], dict(group=m[1], size=tuple(float(x) for x in sz), rgb=rgb, family=fam[1] if fam else "Beast",
                                   boss=bool(re.search(r'boss = "(\w+)"', blk)), world='boss = "world"' in blk))
    return out


def shade(rgb, k):
    return tuple(max(0, min(255, int(c * k))) for c in rgb)


def colors(rgb):
    """Registers main / dark / light palette entries for a colour and returns their names."""
    names = []
    for tag, k in (("", 1), ("d", 0.62), ("l", 1.28)):
        r, g, b = shade(rgb, k)
        n = "cr_%d_%d_%d" % (r, g, b)
        if n not in P.RGB:
            P.add_solid(n, (r, g, b))
        names.append(n)
    return names


def scale(g, k):
    g.v = [(x * k, y * k, z * k) for x, y, z in g.v]


def top(g):
    return max(v[2] for v in g.v)


def length(g):
    return max(v[1] for v in g.v) - min(v[1] for v in g.v)


def eyes(g, y, z, dx, r=0.22, color="white", pupil="claw"):
    for s in (-1, 1):
        g.add(cyl(6, r, r, r * 0.6), color, M((s * dx, y, z), (-math.pi / 2, 0, 0)))
        g.add(cyl(6, r * 0.5, r * 0.5, r * 0.7), pupil, M((s * dx, y + r * 0.25, z), (-math.pi / 2, 0, 0)))


def glow_eyes(g, y, z, dx, r=0.2):
    for s in (-1, 1):
        g.add(box(r * 1.6, r * 0.6, r), "glow_fire", M((s * dx - r * 0.8, y, z)))


def limb(g, a, b, r0, r1, color, n=5):
    g.add(tube([a, b], [r0, r1], n), color)


# ----------------------------------------------------------------------------------------------- archetypes

def slime(rng, c, kind):
    m, d, l = c
    g = Geo()
    g.blob(rng, (0, 0, 1.2), 1.6, m, (1.1, 1.1, 0.85), 2, 0.07)
    g.blob(rng, (0, 0.2, 1.7), 0.9, l, (1.0, 0.9, 0.7), 1, 0.05)  # glossy highlight
    eyes(g, 1.45, 1.5, 0.5, 0.28)
    if kind == "bramble":
        for i in range(8):
            a = i / 8 * math.tau
            g.add(cyl(4, 0.18, 0, 0.9), "bark_dark", M((math.cos(a) * 1.4, math.sin(a) * 1.4, 1.5), (math.sin(a) * 1.2, -math.cos(a) * 1.2, 0)))
        g.blob(rng, (0.6, -0.6, 2.4), 0.3, "apple", sub=1)
    elif kind == "moss":
        g.blob(rng, (-0.4, -0.3, 2.1), 0.8, "moss", (1.2, 1.2, 0.5), 1, 0.2)
    elif kind == "spore":
        g.add(cyl(6, 0.25, 0.2, 0.9), "stem", M((0, -0.2, 2.0)))
        g.blob(rng, (0, -0.2, 3.1), 0.9, "cap_red", (1, 1, 0.55), 1, 0.05)
    elif kind == "king":
        for i in range(5):
            a = (i / 5 - 0.4) * 1.4
            g.add(cyl(4, 0.2, 0, 0.7), "sq_gold", M((math.sin(a) * 1.0, -0.2, 2.5 + math.cos(a) * 0.1)))
        g.add(cyl(8, 0.9, 0.9, 0.3), "sq_gold", M((0, -0.2, 2.2)))
    return g


def quad(rng, c, kind):
    m, d, l = c
    L = {"otter": 1.35, "bear": 1.4, "boar": 1.15, "stag": 1.0}.get(kind, 1.0)
    H = {"otter": 0.6, "bear": 1.5, "stag": 1.5}.get(kind, 1.0)
    leg = 1.5 * H * (0.55 if kind == "otter" else 1)
    g = Geo()
    g.blob(rng, (0, 0, leg + 0.9), 1.0, m, (0.95 * (1.3 if kind == "bear" else 1), 1.8 * L, 0.85 * H), 2, 0.06)
    g.blob(rng, (0, 0.2, leg + 0.45), 0.8, l, (0.8, 1.5 * L, 0.55), 1, 0.04)  # belly
    hy, hz = 1.9 * L, leg + 1.3 * (1.2 if kind == "stag" else 1)
    g.blob(rng, (0, hy, hz), 0.75, m, (1, 1.05, 0.95), 2, 0.05)  # head
    g.add(box(0.55, 0.9, 0.5), l if kind in ("wolf", "fox") else m, M((0, hy + 0.6, hz - 0.45)))  # snout
    g.add(box(0.2, 0.1, 0.18), "claw", M((0, hy + 1.5, hz - 0.35)))  # nose
    for s in (-1, 1):
        ear = (0.28, 0.1, 0.8 if kind == "fox" else 0.55)
        g.add(cyl(4, ear[0], 0, ear[2]), d, M((s * 0.45, hy - 0.2, hz + 0.6), (0, s * 0.2, 0)))
        for fy in (-1.1, 1.1):
            g.add(box(0.45, 0.45, leg), d, M((s * 0.55, fy * L, 0)))
            g.add(box(0.55, 0.65, 0.2), "claw", M((s * 0.55, fy * L + 0.1, 0)))
    eyes(g, hy + 0.55, hz + 0.2, 0.32, 0.14, "white", "claw")
    tail = {"fox": (0.6, 1.9), "otter": (0.35, 1.6)}.get(kind, (0.18, 1.1))
    limb(g, (0, -1.7 * L, leg + 1.0), (0, -1.7 * L - tail[1], leg + 1.2 + (0.3 if kind == "fox" else 0)), tail[0], tail[0] * 0.5, l if kind == "fox" else d)
    if kind == "boar":
        g.blob(rng, (0, 0, leg + 1.75), 0.5, d, (0.5, 1.8, 0.4), 1, 0.2)  # bristle ridge
        for s in (-1, 1):
            g.add(cyl(5, 0.14, 0, 0.8), "bone", M((s * 0.35, hy + 1.1, hz - 0.5), (-0.9, s * 0.3, 0)))
    if kind == "bear":
        g.blob(rng, (0, 0.2, leg + 1.9), 0.9, d, (1, 1, 0.6), 1, 0.15)  # shoulder hump
        g.blob(rng, (0, -0.6, leg + 1.8), 0.6, "moss", (1.4, 1.4, 0.4), 1, 0.2)  # moss on the back
    if kind == "stag":
        for s in (-1, 1):
            limb(g, (s * 0.3, hy - 0.2, hz + 0.6), (s * 0.5, hy - 0.4, hz + 1.5), 0.1, 0.07, "bone")
            for k in range(3):
                limb(g, (s * (0.5 + k * 0.2), hy - 0.4 - k * 0.1, hz + 1.5), (s * (1.1 + k * 0.4), hy - 0.6, hz + 2.1 + k * 0.2), 0.06, 0.03, "bone", 4)
    return g


def biped(rng, c, kind):
    m, d, l = c
    big = kind in ("orc", "brute")
    cloth = {"goblin": "leaf_dark", "bandit": "cloth", "orc": "bark_dark", "shaman": "field_lavender", "bomber": "metal"}.get(kind, "cloth")
    s = 1.25 if big else 1.0
    g = Geo()
    for sx in (-1, 1):
        g.add(box(0.7 * s, 0.7 * s, 1.5), d, M((sx * 0.5 * s, 0, 0)))
        g.add(box(0.8 * s, 1.0 * s, 0.25), "bark_dark", M((sx * 0.5 * s, 0.1, 0)))
    g.add(box(1.8 * s, 1.1 * s, 1.9 * s), cloth, M((0, 0, 1.5)))
    g.add(box(1.9 * s, 0.4, 0.4), "plank_dark", M((0, 0, 1.6)))  # belt
    hz = 3.4 * s + (0 if big else 0.1)
    hr = 0.9 if kind in ("goblin", "bomber", "shaman") else 0.75 * s
    g.blob(rng, (0, 0.1, hz), hr, m, (1, 0.95, 0.95), 2, 0.05)
    eyes(g, 0.1 + hr * 0.85, hz + 0.1, hr * 0.4, 0.17)
    g.add(box(0.25, 0.25, 0.3), d, M((0, 0.1 + hr * 0.95, hz - 0.2)))
    for sx in (-1, 1):
        arm = 1.15 * s
        limb(g, (sx * 1.05 * s, 0, 3.0 * s), (sx * 1.35 * s, 0.5, 1.7 * s), 0.3 * s, 0.25 * s, m)
        g.blob(rng, (sx * 1.35 * s, 0.55, 1.6 * s), 0.3 * s, m, sub=1)
    if kind in ("goblin", "shaman", "bomber"):
        for sx in (-1, 1):
            g.add(cyl(4, 0.3, 0, 1.3), m, M((sx * 0.8, 0.1, hz + 0.1), (0, sx * 1.35, 0)))  # long pointy ears
    if kind in ("orc", "brute"):
        for sx in (-1, 1):
            g.add(cyl(5, 0.14, 0, 0.55), "bone", M((sx * 0.4, hr + 0.15, hz - 0.35), (-0.5, 0, 0)))  # tusks
            g.blob(rng, (sx * 1.2 * s, 0, 3.1 * s), 0.55 * s, "metal", (1, 1, 0.7), 1, 0.1)  # pauldrons
    if kind == "bandit":
        g.add(cyl(8, 0.95, 0.95, 0.15), "cloth", M((0, 0.1, hz + 0.45)))  # hat brim
        g.add(cyl(8, 0.65, 0.5, 0.6), "cloth", M((0, 0.1, hz + 0.55)))
        g.add(box(0.7, 0.1, 0.5), "stone_dark", M((0, 0.55, hz - 0.65)))  # scarf over the face
    if kind == "shaman":
        limb(g, (1.5, 0.6, 0), (1.5, 0.6, 4.5), 0.12, 0.1, "plank_dark")
        g.blob(rng, (1.5, 0.6, 4.8), 0.35, "glow_rune", sub=1)
    elif kind == "bomber":
        g.blob(rng, (1.45, 0.8, 1.9), 0.5, "ash", sub=1)
        g.add(cyl(4, 0.06, 0.06, 0.3), "glow_fire", M((1.45, 0.8, 2.35)))
    else:  # weapon in the right hand
        limb(g, (1.4, 0.6, 1.1), (1.4, 0.8, 3.0), 0.1, 0.08, "plank_dark")
        g.add(box(0.12, 0.5, 0.9) if kind != "orc" else box(0.5, 0.5, 0.9), "metal", M((1.4, 0.8, 3.0)))
    return g


def knight(rng, c, kind):  # undead armour
    m, d, l = c
    g = biped(rng, ("metal", "stone_dark", "stone"), "orc")
    g.blob(rng, (0, 0.1, 4.3), 0.95, "metal", (1, 1, 1.15), 1, 0.04)  # helm over the skull
    g.add(box(0.7, 0.1, 0.2), "glow_rune", M((-0.35, 1.0, 4.1)))
    return g


def skeleton(rng, c, kind):
    g = Geo()
    for sx in (-1, 1):
        limb(g, (sx * 0.4, 0, 0), (sx * 0.4, 0, 1.6), 0.15, 0.12, "bone")
        limb(g, (sx * 1.0, 0, 3.0), (sx * 1.3, 0.4, 1.7), 0.12, 0.1, "bone")
        g.add(box(0.3, 0.3, 0.3), "claw", M((sx * 1.3, 0.4, 1.5)))
    g.add(box(0.5, 0.4, 1.9), "bone", M((0, 0, 1.6)))
    for z in (2.0, 2.5, 3.0):
        g.add(box(1.5, 0.5, 0.15), "bone", M((0, 0, z)))
    g.blob(random.Random(1), (0, 0.1, 3.9), 0.7, "bone", (1, 1, 1.1), 1, 0.04)
    glow_eyes(g, 0.65, 4.0, 0.25, 0.14)
    limb(g, (1.3, 0.5, 1.2), (1.3, 0.7, 3.2), 0.08, 0.06, "metal")
    g.add(box(0.12, 0.5, 0.8), "metal", M((1.3, 0.7, 3.2)))
    return g


def wraith(rng, c, kind):
    m, d, l = c
    g = Geo()
    g.add(cyl(8, 1.5, 0.3, 3.4), "stone_grove_dark", M((0, 0, 0.8)))
    g.add(cyl(8, 0.4, 0.2, 0.5), "stone_grove_dark", M((0, 0, 0.5)))  # tatters hang loose
    g.blob(rng, (0, 0, 4.4), 0.8, "stone_grove_dark", (1, 1, 1.1), 1, 0.05)
    glow_eyes(g, 0.65, 4.4, 0.3, 0.16)
    for sx in (-1, 1):
        limb(g, (sx * 0.7, 0, 3.4), (sx * 1.5, 0.9, 2.6), 0.22, 0.1, "stone_grove_dark")
    if kind == "lantern":
        limb(g, (1.5, 0.9, 2.6), (1.5, 1.0, 3.8), 0.07, 0.07, "metal")
        g.blob(rng, (1.5, 1.0, 2.2), 0.55, "glow_lantern", sub=1)
    return g


def flyer(rng, c, kind):
    m, d, l = c
    g = Geo()
    wing = {"bat": d, "moth": l, "owl": d, "dragonfly": "glow_portal", "wasp": "stem"}.get(kind, l)
    body = (0.7, 1.5, 0.7) if kind != "owl" else (0.9, 0.9, 1.3)
    g.blob(rng, (0, 0, 1.6), 1.0, m, body, 2, 0.05)
    g.blob(rng, (0, body[1] * 0.9 + 0.2, 1.8), 0.5, m, sub=1)
    eyes(g, body[1] * 0.9 + 0.55, 1.95, 0.22, 0.12)
    span = {"moth": 1.9, "dragonfly": 1.7, "bat": 2.4}.get(kind, 1.4)
    for s in (-1, 1):
        g.add(([(0, 0, 0), (s * span, -0.6, 0.5), (s * span * 0.9, 0.9, 0.2), (0, 0.6, 0)], [(0, 1, 2, 3), (3, 2, 1, 0)]), wing, M((0, 0, 1.9)))
    if kind == "wasp":
        g.blob(rng, (0, -1.5, 1.5), 0.8, "honey", (0.8, 1.2, 0.8), 1, 0.03)
        g.add(cyl(4, 0.1, 0, 0.8), "claw", M((0, -2.6, 1.5), (math.pi / 2, 0, 0)))
        for z in (-1.1, -1.7):
            g.add(cyl(8, 0.62, 0.62, 0.15), "claw", M((0, z - 0.1, 1.5), (math.pi / 2, 0, 0)))
    if kind == "dragonfly":
        limb(g, (0, -0.8, 1.6), (0, -3.2, 1.7), 0.14, 0.06, m)
    if kind == "bat":
        for s in (-1, 1):
            g.add(cyl(4, 0.2, 0, 0.5), d, M((s * 0.3, 1.3, 2.2)))
    if kind == "owl":
        for s in (-1, 1):
            g.add(cyl(4, 0.2, 0, 0.5), d, M((s * 0.35, 0.1, 2.9)))
        g.add(cyl(4, 0.14, 0, 0.35), "honey", M((0, 0.95, 2.0), (-math.pi / 2, 0, 0)))
    for s in (-1, 1):
        g.add(box(0.12, 0.12, 0.5), "claw", M((s * 0.25, 0.1, 0.9)))
    return g


def shell(rng, c, kind):
    m, d, l = c
    big = kind in ("tortoise", "snapjaw", "terrapin")
    g = Geo()
    g.blob(rng, (0, 0, 1.0), 2.0, d, (1.0, 1.1, 0.7 if big else 0.55), 2, 0.05)
    for i in range(6):
        a = i / 6 * math.tau
        g.blob(rng, (math.cos(a) * 1.0, math.sin(a) * 1.1, 1.4 if big else 1.1), 0.7, m, (1, 1, 0.5), 1, 0.08)
    g.blob(rng, (0, 0, 1.8 if big else 1.3), 0.8, m, (1, 1, 0.5), 1, 0.08)
    g.blob(rng, (0, 2.1, 1.0), 0.7, l, (0.9, 1.2, 0.8), 1, 0.05)
    eyes(g, 2.6, 1.2, 0.3, 0.13)
    for sx in (-1, 1):
        for fy in (-1.1, 1.1):
            g.add(box(0.7, 0.8, 0.7), l, M((sx * 1.5, fy, 0)))
    if kind == "beetle":
        g.add(cyl(5, 0.25, 0, 1.2), "claw", M((0, 2.3, 1.3), (-0.9, 0, 0)))
    if kind == "snapjaw":
        for sx in (-1, 1):
            g.add(box(0.2, 0.2, 0.3), "bone", M((sx * 0.35, 3.0, 0.6)))
    return g


def treant(rng, c, kind):
    m, d, l = c
    g = Geo()
    g.add(cyl(7, 1.1, 0.8, 4.2), "bark", M((0, 0, 1.0)))
    for i in range(5):
        a = i / 5 * math.tau
        limb(g, (math.cos(a) * 0.5, math.sin(a) * 0.5, 1.4), (math.cos(a) * 1.6, math.sin(a) * 1.6, 0.0), 0.35, 0.15, "bark_dark", 4)
    for s in (-1, 1):
        limb(g, (s * 0.8, 0.1, 4.0), (s * 1.9, 0.6, 2.4), 0.3, 0.2, "bark")
        limb(g, (s * 1.9, 0.6, 2.4), (s * 2.2, 1.0, 1.1), 0.2, 0.15, "bark_dark")
    for k in range(4):
        a = k * 1.7
        g.blob(rng, (math.cos(a) * 0.9, math.sin(a) * 0.9, 5.3 + k * 0.1), 1.1, m, (1, 1, 0.8), 1, 0.15)
    g.blob(rng, (0, 0, 6.2), 1.1, l, (1, 1, 0.7), 1, 0.15)
    glow_eyes(g, 1.0, 3.9, 0.45, 0.17)
    g.add(box(0.7, 0.2, 0.15), "bark_ancient", M((-0.35, 1.0, 3.4)))
    if kind == "gnarl":
        for i in range(6):
            a = i / 6 * math.tau
            g.add(cyl(4, 0.15, 0, 0.9), "bark_dark", M((math.cos(a) * 0.95, math.sin(a) * 0.95, 2.2 + (i % 2)), (math.sin(a) * 1.3, -math.cos(a) * 1.3, 0)))
    return g


def sporeling(rng, c, kind):
    m, d, l = c
    g = Geo()
    g.add(cyl(7, 0.8, 0.65, 3.2), "stem", M((0, 0, 0.6)))
    for s in (-1, 1):
        g.add(box(0.6, 0.7, 0.7), "stem", M((s * 0.5, 0, 0)))
        limb(g, (s * 0.7, 0, 2.6), (s * 1.3, 0.4, 1.7), 0.2, 0.16, "stem")
    g.blob(rng, (0, 0, 4.0), 1.7, "cap_red", (1, 1, 0.65), 2, 0.05)
    for a, r in ((0.5, 1.1), (2.4, 1.2), (4.1, 1.0), (5.3, 0.6)):
        g.blob(rng, (math.cos(a) * r, math.sin(a) * r, 4.6), 0.25, "flower_white", sub=1)
    eyes(g, 0.72, 2.6, 0.28, 0.15)
    return g


def spider(rng, c, kind):
    m, d, l = c
    g = Geo()
    g.blob(rng, (0, -0.9, 1.5), 1.2, d, (0.9, 1.3, 0.85), 2, 0.05)
    g.blob(rng, (0, 0.8, 1.45), 0.7, m, (0.9, 1, 0.8), 1, 0.05)
    for s in (-1, 1):
        for k in range(4):
            y = 0.9 - k * 0.55
            limb(g, (s * 0.5, y, 1.5), (s * 1.8, y + 0.3, 2.2), 0.1, 0.08, d, 4)
            limb(g, (s * 1.8, y + 0.3, 2.2), (s * 2.7, y + 0.6 - k * 0.1, 0.0), 0.08, 0.04, "claw", 4)
        g.blob(rng, (s * 0.3, 1.45, 1.7), 0.17, "glow_fire", sub=1)
        g.blob(rng, (s * 0.12, 1.55, 1.55), 0.12, "glow_fire", sub=1)
    return g


def crab(rng, c, kind):
    m, d, l = c
    g = Geo()
    g.blob(rng, (0, 0, 1.0), 1.7, m, (1.3, 0.9, 0.5), 2, 0.05)
    eyes(g, 1.2, 1.7, 0.45, 0.14)
    for s in (-1, 1):
        limb(g, (s * 1.5, 0.7, 1.0), (s * 2.1, 1.7, 1.2), 0.25, 0.2, d)
        g.blob(rng, (s * 2.2, 2.0, 1.2), 0.65, m, (1, 1.2, 0.7), 1, 0.05)
        g.add(cyl(4, 0.35, 0, 0.8), "claw", M((s * 2.2, 2.7, 1.2), (-math.pi / 2, 0, 0)))
        for k in range(3):
            limb(g, (s * 1.7, -0.4 - k * 0.45, 0.9), (s * 2.9, -0.8 - k * 0.45, 0.0), 0.12, 0.07, d, 4)
    return g


def fish(rng, c, kind):
    m, d, l = c
    g = Geo()
    g.blob(rng, (0, 0, 2.0), 1.0, m, (0.55, 2.4, 0.8), 2, 0.03)
    g.blob(rng, (0, 0, 1.7), 0.8, l, (0.45, 2.2, 0.5), 1, 0.03)
    g.add(([(0, 0, 0), (0, -1.6, 1.3), (0, -1.6, -1.3)], [(0, 1, 2), (2, 1, 0)]), d, M((0, -2.2, 2.0)))  # tail fin
    g.add(([(0, 0, 0), (0, -1.3, 1.1), (0, 1.0, 0.1)], [(0, 1, 2), (2, 1, 0)]), d, M((0, 0, 2.7)))  # dorsal fin
    eyes(g, 1.9, 2.3, 0.4, 0.2)
    g.add(box(0.5, 0.6, 0.12), "bone", M((0, 2.15, 1.75)))  # teeth
    for s in (-1, 1):
        g.add(([(0, 0, 0), (s * 1.0, -0.7, -0.5), (0, -0.9, 0)], [(0, 1, 2), (2, 1, 0)]), d, M((s * 0.5, 0.4, 1.6)))
    for s in (-1, 1):
        g.add(box(0.35, 0.35, 1.2), d, M((s * 0.5, 0, 0.1)))  # legs: the pike hunts on land
    return g


def wisp(rng, c, kind):
    g = Geo()
    g.blob(rng, (0, 0, 1.5), 0.9, "glow_portal", sub=2, lump=0.04)
    g.blob(rng, (0, 0, 1.5), 1.2, "glow_rune", (1, 1, 1), 1, 0.2)
    eyes(g, 0.85, 1.6, 0.28, 0.1, "white", "ancient_dark")
    return g


# archetype table: asset -> (fn, kind, target) where target is "h:<height>" or "l:<length>" (None = greybox height)
A = {
    "Slime": (slime, ""), "BrambleSlime": (slime, "bramble"), "MossSlime": (slime, "moss"), "BrookSlime": (slime, ""), "SporeSlime": (slime, "spore"),
    "Wolf": (quad, "wolf"), "DireWolf": (quad, "wolf"), "FieldFox": (quad, "fox"), "ThornbackBoar": (quad, "boar"), "RiverOtter": (quad, "otter"),
    "MossbackBear": (quad, "bear"), "GiantWasp": (flyer, "wasp"), "DuskBat": (flyer, "bat"), "DustwingMoth": (flyer, "moth"), "HollowOwl": (flyer, "owl"),
    "RiverbendDragonfly": (flyer, "dragonfly"), "RiverCrab": (crab, ""), "GroveWisp": (wisp, ""), "GiantSpider": (spider, ""),
    "GoblinScout": (biped, "goblin"), "GoblinScrapper": (biped, "goblin"), "GoblinSlinger": (biped, "goblin"), "GoblinSneak": (biped, "goblin"),
    "GoblinBomber": (biped, "bomber"), "GoblinShaman": (biped, "shaman"), "BanditCutpurse": (biped, "bandit"), "BanditPoacher": (biped, "bandit"),
    "BanditThug": (biped, "bandit"), "OrcGrunt": (biped, "orc"), "OrcRaider": (biped, "orc"), "OrcBerserker": (biped, "orc"), "OrcWarcaller": (biped, "orc"),
    "OrcBrute": (biped, "brute"), "Sporeling": (sporeling, ""), "SaplingTreant": (treant, ""), "GnarlrootTreant": (treant, "gnarl"),
    "BarrowSkeleton": (skeleton, ""), "HollowWraith": (wraith, ""), "GraveboundKnight": (knight, ""), "RazorfinPike": (fish, ""),
    "MeadowBeetle": (shell, "beetle"), "BarkshellBeetle": (shell, "beetle"), "RiverbedTerrapin": (shell, "terrapin"), "ElderTortoise": (shell, "tortoise"),
    # bosses
    "Snaggletooth": (biped, "goblin"), "JellykingPlop": (slime, "king"), "OldRed": (quad, "fox"), "QueenVespa": (flyer, "wasp"), "Ashfang": (quad, "wolf"),
    "Skarg": (biped, "goblin"), "SilkmotherVyra": (spider, ""), "OldTusk": (quad, "boar"), "RedhandRafe": (biped, "bandit"), "Mudclaw": (crab, ""),
    "Gar": (fish, ""), "Brakka": (biped, "orc"), "SirAldric": (knight, ""), "Lanternbearer": (wraith, "lantern"), "Grogg": (biped, "brute"),
    "Skarn": (biped, "orc"), "MotherBriar": (treant, ""), "Hollowhorn": (quad, "stag"), "OldSnapjaw": (shell, "snapjaw"), "Thornfather": (treant, "gnarl"),
    "GorgrimIronjaw": (biped, "brute"),
}


def make(name, spec):
    fn, kind = A[name]
    rng = random.Random(name)
    g = fn(rng, tuple(colors(spec["rgb"])), kind)
    w, h, d = spec["size"]
    if fn is quad or fn is fish or fn is spider or fn is shell or fn is crab:  # long creatures: match the footprint length
        scale(g, (d * (1.4 if spec["boss"] and not spec["world"] else 1.0) * (1.5 if spec["world"] else 1.0) if spec["boss"] else d) / max(length(g), 1))
    else:
        scale(g, h / max(top(g), 1))
    if spec["boss"] and fn is not wisp:  # a crown of embers marks every boss
        t = top(g)
        g.add(cyl(6, t * 0.05, 0, t * 0.1), "glow_fire", M((0, 0, t + t * 0.02)))
    return g


def build_all():
    out = {}
    for name, spec in specs().items():
        if name not in A:
            raise KeyError("creatures.A has no archetype for " + name)
        out[name] = (lambda n=name, s=spec: [(n, make(n, s))], TRIS)
    return out


SPECS = specs()
for _s in SPECS.values():
    colors(_s["rgb"])  # palette must hold every colour before the palette image is first written
BUILDERS = build_all()


def folder(name):
    return SPECS[name]["group"]
