"""Tavern interior furniture and decor (INTERIOR_DESIGN.md). Same frame as kit.py: the piece's anchor,
z up from the floor, the room/front is +y (Roblox local +Z), Blender +x is Roblox local -x.
Wall-backed pieces have their back at y 0.75 (the wall's inner face). Ceiling at z 15."""
import math

from geo import Geo, M, box, cyl, prism, tube
from hub.landmarks import ccw, lantern

TRIS = 1500
CEIL = 15
UPX = (-math.pi / 2, 0, 0)  # turns a cyl's axis from +z to +y (lying, facing the room)
UPY = (0, math.pi / 2, 0)  # turns a cyl's axis from +z to +x (lying sideways)


def _barrel(g, m, r=1.5, h=4):
    g.add(cyl(8, r * 0.87, r, h / 2), "plank", m)
    g.add(cyl(8, r, r * 0.87, h / 2), "plank", m @ M((0, 0, h / 2)))
    for z in (h * 0.12, h * 0.8):
        g.add(cyl(8, r * 0.95, r * 0.95, h * 0.06), "metal", m @ M((0, 0, z)))
    g.add(cyl(8, r * 0.82, r * 0.82, 0.05), "plank_dark", m @ M((0, 0, h)))


def _chain(g, x, y, z0):
    g.add(box(0.15, 0.15, CEIL - z0), "metal", M((x, y, z0)))


def _shelf(g, w, y0, zs, depth=1.5):
    """Wall shelf boards at heights zs, with brackets, back on the wall at y0."""
    for z in zs:
        g.add(box(w, depth, 0.25), "plank", M((0, y0 + depth / 2, z)))
        for s in (-1, 1):
            g.add(box(0.3, depth - 0.3, 0.9), "timber_dark", M((s * (w / 2 - 0.5), y0 + depth / 2 - 0.15, z - 0.9)))


def _bottle(g, rng, x, y, z):
    c = rng.choice(["leaf_dark", "apple", "flower_blue", "honey"])
    g.add(cyl(6, 0.28, 0.25, 0.8), c, M((x, y, z)))
    g.add(cyl(6, 0.1, 0.1, 0.45), c, M((x, y, z + 0.8)))


def _jar(g, rng, x, y, z):
    g.add(cyl(6, 0.42, 0.38, 0.8), rng.choice(["sq_cream", "honey", "sq_terracotta", "stone_light"]), M((x, y, z)))
    g.add(cyl(6, 0.3, 0.3, 0.15), "plank_dark", M((x, y, z + 0.8)))


def _mug(g, x, y, z, c="plank_dark"):
    g.add(cyl(6, 0.3, 0.3, 0.6), c, M((x, y, z)))
    g.add(box(0.12, 0.15, 0.35), c, M((x + 0.38, y, z + 0.12)))


# --- dining room -----------------------------------------------------------------------------------

def dining_table(rng):
    """6 x 3 x 6 plank table with a lit candle, two mugs and a plate."""
    g = Geo()
    for k in range(4):
        g.add(box(6, 1.48, 0.4), "plank" if k % 2 else "wood_light", M((0, -2.25 + k * 1.5, 2.6)))
    for x in (-2.5, 2.5):
        for y in (-2.5, 2.5):
            g.add(box(0.5, 0.5, 2.6), "plank_dark", M((x, y, 0)))
    for y in (-2.5, 2.5):
        g.add(box(5, 0.3, 0.5), "plank_dark", M((0, y, 2.1)))
    g.add(cyl(8, 0.45, 0.45, 0.1), "metal", M((0, 0, 3)))  # candle dish
    g.add(cyl(6, 0.18, 0.18, 0.7), "flower_white", M((0, 0, 3.1)))
    g.add(box(0.2, 0.2, 0.35), "glow_lantern", M((0, 0, 3.8)))
    _mug(g, 1.6, 1.2, 3)
    _mug(g, -1.5, -1.4, 3, "metal")
    g.add(cyl(8, 0.75, 0.6, 0.12), "white", M((-1.3, 1.3, 3)))
    return g


def chair(rng):
    """3 x 5 x 3 chair facing its table (+y), backrest on -y."""
    g = Geo()
    g.add(box(3, 3, 0.35), "plank", M((0, 0, 1.6)))
    for x in (-1.2, 1.2):
        g.add(box(0.35, 0.35, 1.6), "plank_dark", M((x, 1.2, 0)))
        g.add(box(0.4, 0.4, 5), "plank_dark", M((x, -1.25, 0)))  # back legs run up into the back posts
    for z in (2.8, 4.2):
        g.add(box(2.4, 0.25, 0.5), "plank", M((0, -1.25, z)))
    return g


def rug(rng):
    """8 x 10 woven rug: red field, gold border, cream diamond, fringed ends."""
    g = Geo()
    g.add(box(8, 10, 0.08), "banner")
    g.add(box(7, 9, 0.1), "sq_gold")
    g.add(box(6.4, 8.4, 0.12), "awning_red")
    g.add(box(2.4, 2.4, 0.14), "sq_cream", M((0, 0, 0), (0, 0, math.pi / 4)))
    g.add(box(1.2, 1.2, 0.16), "roof_teal", M((0, 0, 0), (0, 0, math.pi / 4)))
    for y in (-2.8, 2.8):
        g.add(box(1, 1, 0.14), "sq_cream", M((0, y, 0), (0, 0, math.pi / 4)))
    for s in (-1, 1):
        for k in range(7):
            g.add(box(0.3, 0.6, 0.05), "cloth", M((-3 + k, s * 5.2, 0)))
    return g


def armchair(rng):
    """4 x 5 x 4 padded wing armchair, back on -y."""
    g = Geo()
    for x in (-1.6, 1.6):
        for y in (-1.6, 1.6):
            g.add(cyl(4, 0.2, 0.15, 0.6), "timber_dark", M((x, y, 0)))
    g.add(box(4, 4, 1), "timber", M((0, 0, 0.6)))
    g.add(box(3, 3, 0.6), "banner", M((0, 0.3, 1.6)))  # cushion
    g.add(box(4, 0.9, 4.2), "banner", M((0, -1.55, 0.8)))  # back
    g.add(box(4.2, 1, 0.3), "timber", M((0, -1.55, 5)))
    for s in (-1, 1):
        g.add(box(0.7, 3.1, 1.6), "banner", M((s * 1.65, 0.45, 1.6)))  # arms
        g.add(box(0.8, 3.2, 0.25), "timber", M((s * 1.65, 0.45, 3.2)))
        g.add(box(0.5, 1.2, 2.4), "banner", M((s * 1.75, -1, 2.6)))  # wings
    return g


def dresser(rng):
    """10 x 9 x 3 Welsh dresser against the wall: cupboard below, plate rack above, jugs on the top."""
    g = Geo()
    y0 = 0.75
    g.add(box(10, 3, 4), "plank_dark", M((0, y0 + 1.5, 0)))
    g.add(box(10.4, 3.3, 0.3), "plank", M((0, y0 + 1.6, 4)))
    for x in (-3.3, 0, 3.3):
        g.add(box(3, 0.15, 3), "plank", M((x, y0 + 3.05, 0.5)))
        g.add(box(0.3, 0.2, 0.3), "sq_gold", M((x + 1, y0 + 3.15, 2)))
    g.add(box(10, 0.3, 4.6), "plank_dark", M((0, y0 + 0.15, 4.3)))  # rack back
    for s in (-1, 1):
        g.add(box(0.4, 1.4, 4.6), "plank", M((s * 4.8, y0 + 0.7, 4.3)))
    for z in (5.9, 7.5):
        g.add(box(9.2, 1.4, 0.25), "plank", M((0, y0 + 0.7, z)))
        g.add(box(9.2, 0.15, 0.4), "plank_dark", M((0, y0 + 1.3, z + 0.25)))  # plate rail
    g.add(box(10.8, 1.8, 0.6), "timber_dark", M((0, y0 + 0.8, 8.9)))  # crown
    for z in (4.3, 5.9, 7.5):  # plates standing on edge (the top row stands on the counter)
        for k in range(5):
            c = "flower_blue" if (k + int(z)) % 2 else "white"
            g.add(cyl(8, 0.6, 0.6, 0.12), c, M((-3.6 + k * 1.8, y0 + 0.8, z + 0.65), (math.pi / 2 - 0.25, 0, 0)))
    for x, c in ((-4, "sq_cream"), (4.2, "sq_terracotta")):  # jugs on the counter ends
        g.add(cyl(6, 0.45, 0.35, 1.1), c, M((x, y0 + 2.2, 4.3)))
    return g


def keg_rack(rng):
    """10 x 7 x 4 cradle with three kegs on their sides, taps facing the room."""
    g = Geo()
    y0, d = 0.75, 4
    for y in (y0 + 0.6, y0 + d - 0.6):
        g.add(box(10, 0.6, 0.7), "timber_dark", M((0, y, 0)))
        for x in (-2.4, 2.4):
            for s in (-1, 1):
                g.add(box(0.5, 0.6, 1.2), "timber_dark", M((x + s * 1.3, y, 0.4), (0, s * 0.5, 0)))
    for x, z, r in ((-2.4, 1.9, 1.5), (2.4, 1.9, 1.5), (0, 4.4, 1.3)):
        m = M((x, y0 + 0.2, z), UPX)
        g.add(cyl(8, r, r, d - 0.4), "plank", m)
        for t in (0.4, d - 1):
            g.add(cyl(8, r + 0.06, r + 0.06, 0.25), "metal", m @ M((0, 0, t)))
        g.add(cyl(8, r * 0.85, r * 0.85, 0.05), "plank_dark", m @ M((0, 0, d - 0.4)))
        g.add(box(0.25, 0.7, 0.25), "sq_gold", M((x, y0 + d - 0.2, z - r * 0.55)))  # tap
    g.add(box(3, 0.2, 1.4), "sign_board", M((0, y0 + 0.3, 5.8)))  # chalk price board behind the top keg
    return g


def barrel_stack(rng):
    """8 x 6 x 6: three upright barrels and one lying across the back pair."""
    g = Geo()
    for x, y in ((-2.4, -1.3), (2.4, -1.3), (0, 1.4)):
        _barrel(g, M((x, y, 0)))
    m = M((-1.8, -1.3, 5), UPY)
    g.add(cyl(8, 1.0, 1.0, 3.6), "plank_dark", m)
    for t in (0.5, 2.9):
        g.add(cyl(8, 1.05, 1.05, 0.2), "metal", m @ M((0, 0, t)))
    return g


def planter(rng):
    """3 x 5 x 3 terracotta pot with a leafy bush and a few flowers."""
    g = Geo()
    g.add(cyl(8, 1.0, 1.4, 1.6), "sq_terracotta")
    g.add(cyl(8, 1.5, 1.5, 0.3), "sq_terracotta", M((0, 0, 1.5)))
    for (x, y, z), r in (((0, 0, 2.8), 1.3), ((-0.6, 0.4, 3.8), 0.95), ((0.6, -0.3, 4.1), 0.85), ((0, 0.2, 4.6), 0.6)):
        g.blob(rng, (x, y, z), r, rng.choice(["leaf", "leaf_dark", "leaf_bright"]), sub=1, lump=0.2)
    for k in range(4):
        a = k * 1.7
        g.blob(rng, (math.cos(a) * 1.1, math.sin(a) * 1.1, 3.3 + k * 0.3), 0.25, "flower_pink", sub=1)
    return g


def wall_shelf(rng):
    """6 x 3 x 1.5 two-board wall shelf of bottles and mugs, 7..10 above the floor."""
    g = Geo()
    _shelf(g, 6, 0.75, (7.2, 8.8))
    for k in range(4):
        _bottle(g, rng, -2.2 + k * 1.1, 1.5, 7.45)
    for k in range(3):
        _mug(g, -1.6 + k * 1.4, 1.5, 9.05, rng.choice(["plank_dark", "metal", "sq_cream"]))
    return g


def trophy(rng):
    """Antlers on a shield board, hung on the hearth's chimney breast above the mantel."""
    g = Geo()
    y = 5.75
    g.add(prism(ccw([(-1.6, 13.6), (-1.6, 11.2), (0, 10.2), (1.6, 11.2), (1.6, 13.6)]), y, y + 0.4), "plank_dark")
    g.add(prism(ccw([(-1.3, 13.3), (-1.3, 11.3), (0, 10.5), (1.3, 11.3), (1.3, 13.3)]), y + 0.3, y + 0.5), "sq_gold")
    g.blob(rng, (0, y + 1, 12), 0.7, "bone", (0.8, 1.2, 1), sub=1)
    for s in (-1, 1):
        pts = [(s * 0.5, y + 1, 12.4), (s * 1.4, y + 1.1, 13.0), (s * 2.3, y + 1.0, 13.4), (s * 2.9, y + 0.9, 13.9)]
        g.add(_tube(pts, 0.18), "bone")
        g.add(_tube([(s * 1.4, y + 1.1, 13.0), (s * 1.3, y + 1.3, 13.9)], 0.12), "bone")
        g.add(_tube([(s * 2.3, y + 1.0, 13.4), (s * 2.1, y + 1.2, 14.0)], 0.12), "bone")
    return g


def _tube(pts, r):
    return tube(pts, [r] * len(pts), n=4)


def tapestry(rng):
    """5 x 8 teal banner on an iron rod, pointed hem, gold trim and a gold tankard."""
    g = Geo()
    y0 = 0.75
    g.add(box(5.8, 0.3, 0.3), "metal", M((0, y0 + 0.25, 11.8)))
    g.add(prism(ccw([(-2.5, 11.8), (-2.5, 5.2), (0, 4.0), (2.5, 5.2), (2.5, 11.8)]), y0 + 0.05, y0 + 0.2), "roof_teal")
    for s in (-1, 1):
        g.add(box(0.3, 0.1, 6.4), "sq_gold", M((s * 2.1, y0 + 0.25, 5.3)))
    g.add(box(1.6, 0.1, 2), "sq_gold", M((0, y0 + 0.25, 7.6)))  # tankard
    g.add(box(0.5, 0.1, 1.2), "sq_gold", M((1.05, y0 + 0.25, 8)))
    g.add(box(1.8, 0.12, 0.5), "sq_cream", M((0, y0 + 0.27, 9.6)))  # foam
    return g


def chandelier(rng):
    """Iron wheel chandelier with six candles, on a chain to the ceiling (z 10..15)."""
    g = Geo()
    z, r, n = 11, 2.2, 8
    for k in range(n):
        a0, a1 = k / n * math.tau, (k + 1) / n * math.tau
        x0, y0, x1, y1 = r * math.cos(a0), r * math.sin(a0), r * math.cos(a1), r * math.sin(a1)
        L = math.hypot(x1 - x0, y1 - y0)
        g.add(box(L + 0.1, 0.3, 0.3), "metal", M(((x0 + x1) / 2, (y0 + y1) / 2, z), (0, 0, math.atan2(y1 - y0, x1 - x0))))
    for a in (0, math.pi / 2):
        g.add(box(2 * r, 0.2, 0.2), "metal", M((0, 0, z + 0.05), (0, 0, a)))
    for k in range(6):
        a = k / 6 * math.tau
        x, y = r * math.cos(a), r * math.sin(a)
        g.add(cyl(6, 0.17, 0.17, 0.7), "flower_white", M((x, y, z + 0.3)))
        g.add(box(0.2, 0.2, 0.35), "glow_lantern", M((x, y, z + 1.0)))
    for a in (0, math.tau / 3, 2 * math.tau / 3):  # chains from the wheel up to the hook
        g.add(_tube([(r * math.cos(a), r * math.sin(a), z + 0.2), (0, 0, z + 2.3)], 0.08), "metal")
    _chain(g, 0, 0, z + 2.3)
    g.add(cyl(6, 0.35, 0.35, 0.2), "metal", M((0, 0, z + 2.2)))
    return g


def lantern_hang(rng):
    """Hanging iron kitchen lantern (z 12..15)."""
    g = Geo()
    lantern(g, 0, 0, 12.2, 1.4)
    _chain(g, 0, 0, 13.7)
    return g


def kitchen_shelf(rng):
    """8 x 3 x 1.5 two-board shelf of jars, crocks and spice pots, 8..11 above the floor."""
    g = Geo()
    _shelf(g, 8, 0.75, (8.2, 9.8))
    for k in range(6):
        _jar(g, rng, -3 + k * 1.2, 1.5, 8.45)
    for k in range(5):
        if k == 2:
            g.add(cyl(6, 0.55, 0.45, 0.9), "sq_terracotta", M((-2.4 + k * 1.2, 1.5, 10.05)))
        else:
            _bottle(g, rng, -2.4 + k * 1.2, 1.5, 10.05)
    return g


def pot_rack(rng):
    """10 x 3 x 3 iron bar of copper pots and pans hanging over the stoves (z 11..15)."""
    g = Geo()
    g.add(box(10, 0.4, 0.4), "metal", M((0, 0, 13.6)))
    for x in (-4.5, 4.5):
        _chain(g, x, 0, 14)
    for k, x in enumerate((-3.6, -1.8, 0, 1.8, 3.6)):
        g.add(box(0.1, 0.1, 0.7), "metal", M((x, 0, 13)))
        if k % 2 == 0:  # pot with a lid knob
            g.add(cyl(8, 0.75, 0.85, 1.1), "sq_terracotta", M((x, 0, 11.8)))
            g.add(box(1.9, 0.2, 0.2), "sq_terracotta", M((x, 0, 12.75)))
        else:  # pan hung by its handle, face to the room
            g.add(cyl(8, 0.85, 0.85, 0.2), "sq_terracotta", M((x, 0, 11.9), UPX))
            g.add(box(0.25, 0.2, 1.2), "metal", M((x, 0, 12.6)))
    return g


def herb_hang(rng):
    """Bundles of drying herbs and a garlic string hanging from a short beam (z 12..15)."""
    g = Geo()
    g.add(box(3, 0.8, 0.5), "timber_dark", M((0, 0, 14.5)))
    for k, x in enumerate((-1.1, -0.2, 0.7)):
        c = rng.choice(["leaf_dark", "moss", "fern", "flower_orange"])
        g.add(box(0.1, 0.1, 0.5), "rope", M((x, 0, 14)))
        g.add(cyl(5, 0.05, 0.42, 1.5), c, M((x, 0, 12.5)))
    for k in range(4):
        g.blob(rng, (1.25, 0, 13.9 - k * 0.45), 0.25, "stem", sub=1)
    g.add(box(0.08, 0.08, 1.9), "rope", M((1.25, 0, 12.6)))
    return g


# --- kitchen stores --------------------------------------------------------------------------------

def sack_pile(rng):
    """4 x 3 x 5 flour and grain sacks, tied tops (long along y)."""
    g = Geo()
    for x, y, z, r in ((-1, -1.3, 0.85, 1.0), (1, -1.2, 0.85, 1.0), (-0.9, 1.2, 0.85, 1.0), (1, 1.3, 0.8, 0.95), (0, 0, 2.1, 0.9)):
        g.blob(rng, (x, y, z), r, rng.choice(["cloth", "hay", "sq_cream"]), (1, 1, 0.85), sub=1, lump=0.12)
        g.add(cyl(5, 0.3, 0.2, 0.5), "rope", M((x, y, z + r * 0.72)))
    return g


def _crate(g, rng, x, y, z, s):
    g.add(box(s, s, s * 0.85), rng.choice(["plank", "wood_light"]), M((x, y, z)))
    for cx in (-1, 1):
        for cy in (-1, 1):
            g.add(box(0.3, 0.3, s * 0.85), "plank_dark", M((x + cx * (s / 2 - 0.1), y + cy * (s / 2 - 0.1), z)))
    g.add(box(s + 0.1, s + 0.1, 0.3), "plank_dark", M((x, y, z + s * 0.4)))


def crates(rng):
    """6 x 5 x 5 stacked produce crates, vegetables showing on top."""
    g = Geo()
    _crate(g, rng, -1.5, -0.9, 0, 2.8)
    _crate(g, rng, 1.5, 0.6, 0, 2.8)
    _crate(g, rng, -0.8, 0.3, 2.4, 2.4)
    for k in range(5):  # produce on the top crate and the open right crate
        g.blob(rng, (-1.5 + (k % 3) * 0.7, -0.2 + (k // 3) * 0.8, 4.5), 0.4, rng.choice(["apple", "leaf_bright", "flower_orange"]), sub=1)
    for k in range(4):
        g.blob(rng, (0.9 + (k % 2) * 1.1, 0.1 + (k // 2) * 1.1, 2.55), 0.45, rng.choice(["apple", "field_yellow", "leaf_bright"]), sub=1)
    return g


def barrel(rng):
    """3 x 4 x 3 lidded barrel."""
    g = Geo()
    _barrel(g, M())
    g.add(cyl(8, 1.35, 1.35, 0.2), "plank", M((0, 0, 4)))
    g.add(box(1.4, 0.25, 0.25), "plank_dark", M((0, 0, 4.2)))
    return g


def wash_tub(rng):
    """4 x 4 x 4 wash tub on a stand with a washboard; a bucket underneath."""
    g = Geo()
    y0, c = 0.75, 2.75
    for x in (-1.4, 1.4):
        for y in (c - 1.4, c + 1.4):
            g.add(box(0.4, 0.4, 2), "timber_dark", M((x, y, 0)))
    g.add(box(3.4, 3.4, 0.3), "plank_dark", M((0, c, 1.7)))
    g.add(cyl(8, 1.6, 1.9, 1.6), "plank", M((0, c, 2)))
    g.add(cyl(8, 1.75, 1.75, 0.05), "river_water", M((0, c, 3.3)))
    for z in (2.3, 3.3):
        g.add(cyl(8, 1.8 + (z - 2) * 0.18, 1.8 + (z - 2) * 0.18, 0.15), "metal", M((0, c, z)))
    g.add(box(1.2, 0.15, 2), "wood_light", M((0.6, y0 + 0.4, 2.6), (0.25, 0, 0)))  # washboard against the wall
    g.add(cyl(6, 0.5, 0.6, 0.9), "plank_dark", M((0.4, c + 0.3, 0)))  # bucket
    return g


BUILDERS = {
    "DiningTable": (dining_table, TRIS),
    "Chair": (chair, TRIS),
    "Rug": (rug, TRIS),
    "Armchair": (armchair, TRIS),
    "Dresser": (dresser, TRIS),
    "KegRack": (keg_rack, TRIS),
    "BarrelStack": (barrel_stack, TRIS),
    "Planter": (planter, TRIS),
    "WallShelf": (wall_shelf, TRIS),
    "Trophy": (trophy, TRIS),
    "Tapestry": (tapestry, TRIS),
    "Chandelier": (chandelier, TRIS),
    "Lantern": (lantern_hang, TRIS),
    "KitchenShelf": (kitchen_shelf, TRIS),
    "PotRack": (pot_rack, TRIS),
    "HerbHang": (herb_hang, TRIS),
    "SackPile": (sack_pile, TRIS),
    "Crates": (crates, TRIS),
    "Barrel": (barrel, TRIS),
    "WashTub": (wash_tub, TRIS),
}
