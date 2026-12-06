"""Emberhollow buildings and landmarks, one mesh each (glow faces split into <name>_Glow -> Neon).
Budgets: buildings 8k triangles (they include an interior), landmarks 5k.

Local frame for all of them: base centre at the origin, the front (door, opening, street side) faces
-Y. placements() turns each to its layout facing.

Gameplay rules (HUB_DESIGN.md section 2) baked in here:
- Building walls sit exactly on the greybox walls (2 thick, centred on the footprint edge): the greybox
  stays as invisible collision. Doorway 12 wide x 16 high in the middle of the front wall.
- Floors top out at 1, like the greybox floor. The counter/desk/anvil stands where the greybox counter
  was (local y = depth / 4) and the anchor spot in front of it is kept clear.
- The Waygate opening stays >= 24 wide x 33 high (the portal plane is code-made)."""
import math

from mathutils import Vector

from geo import OCTA, Geo, M, box, cyl, mixed, prism, tube
from hub import houses, skyline, willow as willow_tree

BOOKS = ["banner", "roof_teal", "roof_mustard", "roof_plum", "flower_blue", "awning_gold", "leaf"]


def ccw(poly):
    """Order an XZ polygon counter-clockwise seen from -Y (what prism() expects for outward faces)."""
    a = sum(x0 * z1 - x1 * z0 for (x0, z0), (x1, z1) in zip(poly, poly[1:] + poly[:1]))
    return poly if a > 0 else poly[::-1]


def ring_wall(g, r0, r1, z0, z1, col, n=16, m=None):
    """Annulus extruded from z0 to z1 (basin rims, bowls)."""
    base = m if m is not None else M()
    for i in range(n):
        a, b = i / n * math.tau, (i + 1) / n * math.tau
        pts = [(math.cos(a) * r0, math.sin(a) * r0), (math.cos(a) * r1, math.sin(a) * r1),
               (math.cos(b) * r1, math.sin(b) * r1), (math.cos(b) * r0, math.sin(b) * r0)]
        v = [(x, y, z0) for x, y in pts] + [(x, y, z1) for x, y in pts]
        f = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        g.add((v, f), col, base)


def lantern(g, x, y, z, s=1.0, m=None):
    base = m if m is not None else M()
    g.add(box(s, s, 0.2 * s), "metal", base @ M((x, y, z)))
    g.add(box(0.75 * s, 0.75 * s, 0.9 * s), "glow_lantern", base @ M((x, y, z + 0.2 * s)))
    g.add(cyl(4, 0.8 * s, 0, 0.5 * s), "metal", base @ M((x, y, z + 1.1 * s), (0, 0, math.pi / 4)))


# --- walls ----------------------------------------------------------------------------------------
# Wall-local frame: x along the wall, y = 0 on the wall's centre line, outside is -y, z up.

def wall(g, length, height, openings, color, m, thick=2.0, bands=()):
    """Wall from -length/2 to length/2 minus openings [(cx, width, z0, z1)]; color(z) picks by height,
    and pieces are cut at `bands` so each colour band is its own box."""
    xs = sorted({-length / 2, length / 2} | {o[0] - o[1] / 2 for o in openings} | {o[0] + o[1] / 2 for o in openings})
    for a, b in zip(xs, xs[1:]):
        mid = (a + b) / 2
        holes = sorted((o[2], o[3]) for o in openings if o[0] - o[1] / 2 <= mid <= o[0] + o[1] / 2)
        spans, cur = [], 0.0
        for z0, z1 in holes:
            if z0 > cur:
                spans.append((cur, z0))
            cur = max(cur, z1)
        if cur < height:
            spans.append((cur, height))
        for z0, z1 in spans:
            cuts = [z0] + [bz for bz in bands if z0 < bz < z1] + [z1]
            for c0, c1 in zip(cuts, cuts[1:]):
                g.add(box(b - a, thick, c1 - c0), color((c0 + c1) / 2), m @ M(((a + b) / 2, 0, c0)))


def window(g, cx, w, z0, z1, m, shutters=None, frame="timber", pane_y=0.0):
    """Glowing pane in an opening (or on a solid face, pane_y), outside frame with a cross, optional shutters."""
    g.add(box(w, 0.3, z1 - z0), "glow_window", m @ M((cx, pane_y, z0)))
    g.add(box(w + 1.2, 1.4, 0.6), frame, m @ M((cx, -0.9, z0 - 0.6)))  # sill
    g.add(box(w + 1.2, 0.8, 0.8), frame, m @ M((cx, -1.0, z1)))  # lintel
    g.add(box(0.4, 0.5, z1 - z0), frame, m @ M((cx, -0.4, z0)))
    g.add(box(w, 0.5, 0.4), frame, m @ M((cx, -0.4, (z0 + z1) / 2 - 0.2)))
    if shutters:
        for s in (-1, 1):
            g.add(box(w / 2, 0.3, z1 - z0), shutters, m @ M((cx + s * (w * 0.75 + 0.3), -1.3, z0)))


def door_frame(g, m, col="timber", top=16):
    for s in (-1, 1):
        g.add(box(1.2, 0.8, top), col, m @ M((s * 6.6, -1.3, 0)))
    g.add(box(14.4, 0.8, 1.4), col, m @ M((0, -1.3, top)))
    g.add(box(14, 3, 0.5), "stone_light", m @ M((0, -2.5, 0)))  # threshold stone


def sides(w, d):
    """Wall transforms: front (-Y), back, left (-X), right (+X); each wall's outside is its local -y."""
    return {"front": (M((0, -d / 2, 0)), w), "back": (M((0, d / 2, 0), (0, 0, math.pi)), w),
            "left": (M((-w / 2, 0, 0), (0, 0, -math.pi / 2)), d), "right": (M((w / 2, 0, 0), (0, 0, math.pi / 2)), d)}


def gable_roof(g, w, d, h, rh, roof, gable, over=2.0, t=1.0):
    """Gable ends (wall material) on the front/back walls and two roof slabs; ridge runs along y."""
    for y in (-d / 2, d / 2):
        g.add(prism(ccw([(-w / 2 - 1, h), (w / 2 + 1, h), (0, h + rh)]), y - 1, y + 1), gable)
    ex, ez = w / 2 + over, h - over * rh / (w / 2)
    for s in (-1, 1):
        poly = [(0, h + rh), (s * ex, ez), (s * ex, ez + t), (0, h + rh + t)]
        g.add(prism(ccw(poly), -d / 2 - over, d / 2 + over), roof)
    g.add(box(1.4, d + 2 * over + 0.4, 1.2), "timber", M((0, 0, h + rh + t - 0.4)))  # ridge beam


def timber_frame(g, length, z0, z1, m, posts, braces=()):
    """Half-timbering on a wall's outside face: beams at z0/z1, posts at x, braces between posts."""
    for z in (z0, z1 - 0.8):
        g.add(box(length + 0.4, 0.5, 0.8), "timber", m @ M((0, -1.2, z)))
    for x in posts:
        g.add(box(0.8, 0.5, z1 - z0), "timber", m @ M((x, -1.2, z0)))
    for a, b in braces:
        L = math.hypot(b - a, z1 - z0 - 0.8)
        ang = math.atan2(z1 - z0 - 0.8, b - a)
        g.add(box(L, 0.4, 0.6), "timber", m @ M(((a + b) / 2, -1.15, (z0 + z1) / 2 - 0.3), (0, -ang, 0)) @ M((0, 0, -0.3)))


# --- buildings ------------------------------------------------------------------------------------

def guild_hall(rng):
    """Timber-and-stone hall. Footprint 70 x 56, walls 30, roof 21. Crest over the door; inside a
    recruit desk at the anchor, a trophy wall, benches and banners."""
    g = Geo()
    w, d, h, band = 70, 56, 30, 11
    rh = 0.3 * w
    stone = mixed(rng, ["stone", "stone", "stone_light"])
    color = lambda z: stone if z < band else "plaster"  # noqa: E731
    g.add(box(w - 2, d - 2, 1), mixed(rng, ["plank", "plank", "wood_light"]))
    win = [(-22, 7, 17, 25), (22, 7, 17, 25)]
    ops = {"front": [(0, 12, 0, 16)] + win, "back": [(-16, 7, 17, 25), (16, 7, 17, 25)],
           "left": [(-14, 7, 17, 25), (14, 7, 17, 25), (0, 5, 4, 9)], "right": [(-14, 7, 17, 25), (14, 7, 17, 25), (0, 5, 4, 9)]}
    for side, (m, L) in sides(w, d).items():
        wall(g, L, h, ops[side], color, m, bands=(band,))
        for cx, ww, z0, z1 in ops[side]:
            if z0 > 0:
                window(g, cx, ww, z0, z1, m, "roof_teal" if z0 > 10 else None)
        posts = [-L / 2 + 0.4, L / 2 - 0.4] + [cx + s * (ww / 2 + 2.6) for cx, ww, z0, _ in ops[side] if z0 > 10 for s in (-1, 1)]
        timber_frame(g, L, band, h, m, posts, [(-L / 2 + 1, -L / 2 + 7), (L / 2 - 1, L / 2 - 7)])
        g.add(box(L + 0.6, 0.6, 1.0), "stone_light", m @ M((0, -1.1, band - 1)))  # stone string course
    fm = sides(w, d)["front"][0]
    door_frame(g, fm)
    # crest over the door: red shield with a gold ember, gold rim
    g.add(prism(ccw([(-3.5, 17.5), (3.5, 17.5), (3.5, 21.5), (0, 23), (-3.5, 21.5)]), -d / 2 - 1.9, -d / 2 - 1.3), "banner")
    g.add(prism(ccw([(-4.1, 17.1), (4.1, 17.1), (4.1, 21.8), (0, 23.6), (-4.1, 21.8)]), -d / 2 - 1.6, -d / 2 - 1.1), "sq_gold")
    g.add(OCTA, "glow_fire", M((0, -d / 2 - 2.0, 20.3), s=(1.2, 0.3, 1.8)))
    for s in (-1, 1):  # banners either side of the door
        g.add(box(0.4, 1.2, 0.4), "metal", M((s * 10, -d / 2 - 1.6, 26)))
        g.add(box(3.2, 0.25, 8), "banner", M((s * 10, -d / 2 - 2.2, 18)))
        g.add(box(3.2, 0.3, 0.8), "sq_gold", M((s * 10, -d / 2 - 2.3, 18)))
        lantern(g, s * 8.2, -d / 2 - 2.0, 12.5, 1.1)
    gable_roof(g, w, d, h, rh, "roof_tile", "plaster")
    # inside: recruit desk where the counter was (anchor spot in front of it stays clear)
    dy = d / 4
    g.add(box(14, 4, 3.6), "timber", M((0, dy, 1)))
    g.add(box(14.6, 4.6, 0.4), "plank", M((0, dy, 4.6)))
    g.add(box(12, 0.3, 2.8), "banner", M((0, dy - 2.1, 1.4)))
    for x in (-4, -1.5, 3):
        g.add(box(1.6, 2.2, 0.1), "white", M((x + rng.uniform(-0.4, 0.4), dy, 5.0), (0, 0, rng.uniform(-0.3, 0.3))))
    g.add(cyl(6, 0.5, 0.4, 0.8), "metal", M((5, dy + 0.6, 5.0)))
    g.add(cyl(4, 0.06, 0.02, 2.2), "white", M((5, dy + 0.6, 5.6), (0.3, 0, 0)))
    # trophy wall on the back wall: round shields with crossed swords, a boar head in the middle
    by = d / 2 - 1.2
    for i, x in enumerate((-20, -12, 12, 20)):
        g.add(cyl(8, 2.6, 2.6, 0.5), ["banner", "roof_teal", "sq_gold", "roof_plum"][i], M((x, by, 18), (math.pi / 2, 0, 0)))
        g.add(cyl(8, 0.8, 0.8, 0.7), "sq_gold", M((x, by - 0.1, 18), (math.pi / 2, 0, 0)))
        for s in (-1, 1):
            g.add(box(0.4, 0.3, 7), "metal", M((x, by - 0.6, 14.5), (0, s * 0.6, 0)))
    g.blob(rng, (0, by - 1.2, 20), 2.4, "cap_brown", (1, 0.8, 0.9), sub=1)
    g.blob(rng, (0, by - 3.0, 19.4), 1.2, "bark_dark", (0.8, 1, 0.7), sub=1)
    for s in (-1, 1):
        g.add(cyl(4, 0.3, 0.05, 1.8), "bone", M((s * 0.9, by - 3.6, 18.8), (0.9, s * 0.4, 0)))
        g.add(cyl(4, 0.35, 0.1, 2.6), "bone", M((s * 1.6, by - 1.2, 21.5), (0, s * 0.7, 0)))
    g.add(prism(ccw([(-3.5, 24), (3.5, 24), (0, 26.5)]), by - 0.6, by - 0.2), "sq_gold")
    # benches along the side walls (clear of the door-to-desk path), hanging banners above them
    for s in (-1, 1):
        for y in (-14, 0):
            g.add(box(2.6, 10, 0.6), "plank", M((s * (w / 2 - 4), y, 2.6)))
            for yy in (y - 4, y + 4):
                g.add(box(2.2, 0.6, 1.6), "timber", M((s * (w / 2 - 4), yy, 1)))
        for y in (-18, 0, 18):
            g.add(box(0.25, 3.6, 9), rng.choice(["banner", "roof_teal", "roof_mustard"]), M((s * (w / 2 - 1.3), y, 16)))
    # chandelier
    g.add(cyl(8, 4, 4, 0.5), "metal", M((0, 0, 24)))
    g.add(box(0.2, 0.2, 6), "metal", M((0, 0, 24.5)))
    for i in range(6):
        a = i / 6 * math.tau
        g.add(box(0.5, 0.5, 1.0), "glow_window", M((math.cos(a) * 3.8, math.sin(a) * 3.8, 24.5)))
    return g


def library(rng):
    """Old stone library, slate roof, round reading tower at the back-left corner. Footprint 56 x 44,
    walls 34. Inside: shelves along the walls, reading tables, a lectern at the anchor."""
    g = Geo()
    w, d, h = 56, 44, 34
    rh = 0.3 * w
    stone = mixed(rng, ["sq_cream", "sq_cream", "cobble_2"])  # warm cream stone
    color = lambda z: "stone" if z < 3 else stone  # noqa: E731
    g.add(box(w - 2, d - 2, 1), mixed(rng, ["sq_cream", "cobble_1", "sq_cream"]))
    tall = lambda xs: [(x, 6, 9, 25) for x in xs]  # noqa: E731
    ops = {"front": [(0, 12, 0, 16)] + tall((-18, 18)), "back": tall((-12, 12)),
           "left": tall((-12, 4)), "right": tall((-12, 0, 12))}
    for side, (m, L) in sides(w, d).items():
        wall(g, L, h, ops[side], color, m, bands=(3,))
        for cx, ww, z0, z1 in ops[side]:
            if z0 > 0:
                window(g, cx, ww, z0, z1, m, None, "stone")
                g.add(prism(ccw([(-ww / 2 - 1, z1 + 0.8), (ww / 2 + 1, z1 + 0.8), (0, z1 + 3.5)]), -1.6, -1.0), "sq_terracotta", m @ M((cx, 0, 0)))
        g.add(box(L + 1, 1.4, 1.4), "sq_terracotta", m @ M((0, -1.0, h - 1.4)))  # cornice
        for x in (-L / 2 + 1, L / 2 - 1):  # corner buttresses
            g.add(box(3, 3, h - 6), "cobble_1", m @ M((x, -2, 0)))
    fm = sides(w, d)["front"][0]
    door_frame(g, fm, "stone")
    g.add(prism(ccw([(-8, 17.4), (8, 17.4), (0, 22)]), -d / 2 - 1.9, -d / 2 - 1.2), "sq_terracotta")  # pediment over the door
    g.add(box(4, 0.4, 1.6), "sq_gold", M((0, -d / 2 - 2.1, 18.2)))
    for s in (-1, 1):
        lantern(g, s * 8.5, -d / 2 - 2.0, 11, 1.1)
        g.add(box(3, 2.4, 1.2), "plank_dark", M((s * 10.5, -d / 2 - 3, 0)))  # flower boxes
        for k in range(3):
            g.blob(rng, (s * 10.5 + (k - 1) * 0.9, -d / 2 - 3, 1.5), 0.7, rng.choice(["flower_pink", "flower_blue", "flower_yellow"]), sub=1)
    gable_roof(g, w, d, h, rh, "roof_slate", stone)
    # reading tower, back-left corner
    tx, ty = -w / 2, d / 2
    TH = 60  # clears the roof ridge (~51) so the tower reads from the square
    g.add(cyl(10, 9, 8.5, TH), stone, M((tx, ty, 0)))
    g.add(cyl(10, 9.8, 9.8, 1.4), "sq_terracotta", M((tx, ty, 35)))
    g.add(cyl(10, 9.4, 9.4, 1.0), "sq_terracotta", M((tx, ty, TH - 0.6)))
    g.add(cyl(10, 10.4, 0, 16), "roof_slate", M((tx, ty, TH)))
    g.add(OCTA, "sq_gold", M((tx, ty, TH + 16.2), s=(0.8, 0.8, 1.4)))
    for i in range(5):
        a = math.pi + (i - 2) * 0.55  # windows on the outer side (away from the hall)
        g.add(box(2.2, 0.4, 5), "glow_window", M((tx + math.cos(a) * 8.6, ty + math.sin(a) * 8.6, 52), (0, 0, a + math.pi / 2)))
    # inside: shelf units along the side walls, books in bright spines
    for s in (-1, 1):
        for y in (-12, 0, 12):
            if s < 0 and y == 12:
                continue  # the tower corner
            x = s * (w / 2 - 2.8)
            g.add(box(3, 10, 15), "timber", M((x, y, 1)))
            for k in range(4):
                z = 2 + k * 3.4
                g.add(box(3.4, 10.2, 0.4), "plank", M((x, y, z)))
                yy = y - 4.4
                while yy < y + 4.2:
                    bw = rng.uniform(0.9, 1.8)
                    g.add(box(2.2, bw - 0.1, rng.uniform(2.0, 2.8)), rng.choice(BOOKS), M((x - s * 0.9, yy + bw / 2, z + 0.4)))
                    yy += bw
    for s in (-1, 1):  # reading tables with candles, either side of the aisle
        g.add(box(8, 5, 0.5), "plank", M((s * 15, -6, 4)))
        for x in (-3, 3):
            g.add(box(0.6, 0.6, 3), "timber", M((s * 15 + x, -6, 1)))
        g.add(box(0.5, 0.5, 1.0), "glow_window", M((s * 15, -6, 4.5)))
        g.add(box(2.4, 1.6, 0.5), rng.choice(BOOKS), M((s * 15 + 2, -5.5, 4.5), (0, 0, 0.3)))
    # lectern where the counter was
    dy = d / 4
    g.add(cyl(6, 1.6, 1.2, 0.6), "timber", M((0, dy, 1)))
    g.add(box(0.8, 0.8, 3.4), "timber", M((0, dy, 1.6)))
    g.add(box(4, 3, 0.4), "plank", M((0, dy, 5), (0.35, 0, 0)))
    g.add(box(3.4, 2.4, 0.2), "white", M((0, dy - 0.05, 5.4), (0.35, 0, 0)))
    g.add(box(0.15, 2.4, 0.25), "banner", M((0, dy - 0.05, 5.5), (0.35, 0, 0)))
    return g


def blacksmith(rng):
    """Forge with a front wall opened up by big forge windows and a teal lean-to canopy. Footprint
    50 x 44, walls 24. Inside: forge + hood under the chimney, anvil at the anchor, quench trough,
    tool rack."""
    g = Geo()
    w, d, h, band = 50, 44, 24, 8
    rh = 0.3 * w
    color = lambda z: mixed(rng, ["stone_dark", "stone"]) if z < band else mixed(rng, ["plank", "plank_dark"])  # noqa: E731
    g.add(box(w - 2, d - 2, 1), mixed(rng, ["stone_dark", "ash", "stone"]))
    ops = {"front": [(0, 12, 0, 16), (-15.5, 13, 4, 16), (15.5, 13, 4, 16)], "back": [(-12, 6, 12, 18)],
           "left": [(-6, 6, 12, 18)], "right": [(-8, 6, 12, 18)]}
    for side, (m, L) in sides(w, d).items():
        wall(g, L, h, ops[side], color, m, bands=(band,))
        for cx, ww, z0, z1 in ops[side]:
            if ww == 6:
                window(g, cx, ww, z0, z1, m, "roof_mustard")
        for x in (-L / 2 + 0.4, L / 2 - 0.4):
            g.add(box(1, 0.6, h - band), "timber", m @ M((x, -1.2, band)))
        g.add(box(L + 0.4, 0.6, 0.8), "timber", m @ M((0, -1.2, band)))
    fm = sides(w, d)["front"][0]
    door_frame(g, fm)
    for s in (-1, 1):  # sills of the forge windows
        g.add(box(13.6, 2.4, 0.6), "timber", fm @ M((s * 15.5, -0.4, 3.6)))
    # teal lean-to canopy over the front, on two posts
    cz0, cz1, depth = 19, 15, 10
    ang = math.atan2(cz0 - cz1, depth)
    g.add(box(w + 2, math.hypot(depth, cz0 - cz1) + 1, 0.6), "roof_teal",
          M((0, -d / 2 - 1 - depth / 2, (cz0 + cz1) / 2), (ang, 0, 0)))
    for s in (-1, 1):
        g.add(box(1, 1, cz1), "timber", M((s * (w / 2), -d / 2 - 1 - depth + 0.6, 0)))
    g.add(box(w + 1, 0.8, 0.8), "timber", M((0, -d / 2 - depth + 0.4, cz1 - 0.8)))
    # hanging sign: anvil shape on a bracket
    g.add(box(0.4, 4, 0.4), "metal", M((-9, -d / 2 - 3, 21.5)))
    g.add(box(3.6, 0.3, 2.4), "awning_gold", M((-9, -d / 2 - 4.5, 18.8)))
    gable_roof(g, w, d, h, rh, "roof_teal", "plank_dark")
    # chimney + forge in the back-right corner
    chx, chy = w / 2 - 6, d / 2 - 5
    g.add(box(8, 7, h + rh + 6), mixed(rng, ["stone_dark", "stone"]), M((chx, chy, 0)))
    g.add(box(9.4, 8.4, 1.2), "stone", M((chx, chy, h + rh + 6)))
    g.add(box(11, 8, 4), "stone", M((chx - 1, chy - 4, 1)))
    g.add(box(8, 5, 0.4), "glow_forge", M((chx - 1, chy - 4.5, 5)))
    for k in range(5):
        g.blob(rng, (chx - 4 + k * 1.6, chy - 4.5, 5.4), 0.7, "glow_fire", sub=1)
    g.add(cyl(4, 7, 3.6, 7), "stone_dark", M((chx - 1, chy - 3, 11), (0, 0, math.pi / 4)))  # hood
    g.add(box(3, 5, 1.6), "cap_brown", M((chx - 8, chy - 3, 2)))  # bellows
    g.add(box(3.2, 0.4, 1.8), "plank_dark", M((chx - 8, chy - 3, 3.6), (0.2, 0, 0)))
    # anvil where the counter was (the anchor spot in front stays clear)
    dy = d / 4
    g.add(cyl(8, 1.8, 1.6, 2.2), "bark", M((0, dy, 1)))
    g.add(box(2.4, 1.6, 0.8), "metal", M((0, dy, 3.2)))
    g.add(box(1.4, 1.0, 0.9), "metal", M((0, dy, 3.9)))
    g.add(box(4.6, 1.8, 0.8), "metal", M((0, dy, 4.7)))
    g.add(cyl(4, 0.8, 0, 1.6), "metal", M((-2.3, dy, 5.1), (0, -math.pi / 2, 0)))
    g.add(box(0.3, 2.2, 0.3), "timber", M((1.2, dy - 0.6, 5.5)))  # hammer
    g.add(box(0.9, 0.7, 0.7), "metal", M((1.2, dy - 1.6, 5.3)))
    # quench trough and a barrel of blades
    g.add(box(6, 2.6, 2.6), "plank_dark", M((9, dy, 1)))
    g.add(box(5.4, 2.0, 0.2), "river_water", M((9, dy, 3.3)))
    g.add(cyl(8, 1.4, 1.4, 3), "plank", M((-9, dy + 1, 1)))
    for k in range(4):
        g.add(box(0.3, 0.6, 3.5), "metal", M((-9 + rng.uniform(-0.6, 0.6), dy + 1 + rng.uniform(-0.6, 0.6), 3), (rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), 0)))
    # tool rack on the left wall
    g.add(box(0.5, 12, 6), "plank", M((-w / 2 + 1.3, 6, 7)))
    for k in range(5):
        y = 1.5 + k * 2.3
        g.add(box(0.3, 0.3, 3.6), "timber", M((-w / 2 + 1.8, y, 8)))
        g.add(box(0.4, 1.0, 0.8), "metal", M((-w / 2 + 1.8, y, 11.2)))
    return g


# --- landmarks ------------------------------------------------------------------------------------

def fountain(rng):
    """Hearth Fountain: basin (r 14) with a gold-trimmed rim, column, upper bowl, ember brazier.
    Water surfaces and spouts are their own mesh, Hub_Fountain_Water (made translucent)."""
    g, water = Geo(), Geo()
    g.add(cyl(16, 13, 13, 1.2), "roof_teal")  # tiled basin floor
    ring_wall(g, 12.6, 14, 0, 3, mixed(rng, ["stone_light", "stone_light", "stone"]))
    ring_wall(g, 12.4, 14.3, 3, 3.5, "sq_gold")
    water.add(cyl(16, 12.7, 12.7, 0.3), "river_water", M((0, 0, 2.2)))
    g.add(cyl(8, 3, 2.6, 1.0), "stone", M((0, 0, 1.2)))
    g.add(cyl(8, 2.0, 1.5, 7), "stone_light", M((0, 0, 1.5)))
    g.add(cyl(12, 1.6, 5.5, 1.8), "stone_light", M((0, 0, 8)))  # upper bowl
    ring_wall(g, 5.3, 5.8, 9.6, 10.0, "sq_gold", 12)
    water.add(cyl(12, 5.1, 5.1, 0.2), "river_water", M((0, 0, 9.5)))
    g.add(cyl(8, 1.2, 1.0, 3.5), "stone_light", M((0, 0, 9.8)))
    g.add(cyl(8, 0.9, 2.8, 1.8), "metal", M((0, 0, 13.3)))  # brazier
    ring_wall(g, 2.7, 3.1, 14.8, 15.2, "sq_gold", 8)
    for k in range(4):
        a = k / 4 * math.tau + 0.4
        g.add(box(0.5, 0.5, 2.2), "metal", M((math.cos(a) * 2.6, math.sin(a) * 2.6, 13.1)))
    g.blob(rng, (0, 0, 15.2), 1.9, "glow_fire", (1, 1, 0.5), sub=1)
    g.add(cyl(6, 1.4, 0, 2.6), "glow_fire", M((0, 0, 15.4)))
    for k in range(4):  # spouts from the bowl into the basin
        a = k / 4 * math.tau + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        water.add(tube([(c * 5.5, s * 5.5, 9.8), (c * 6.8, s * 6.8, 9.6), (c * 7.6, s * 7.6, 7), (c * 8, s * 8, 2.5)],
                       [0.45, 0.45, 0.4, 0.5], 5), "river_water")
    for k in range(8):  # gold ember studs round the rim's face
        a = k / 8 * math.tau
        g.add(OCTA, "sq_gold", M((math.cos(a) * 14.3, math.sin(a) * 14.3, 1.6), s=0.6))
    return [("Hub_Fountain", g), ("Hub_Fountain_Water", water)]


def waygate(rng):
    """Rune-carved stone arch, blue glowing runes. Pillars at x +-15 (6 wide): the opening is 24 wide
    and 34 high, clear for the code-made portal plane (24 x 32 from z 1)."""
    g = Geo()
    for s in (-1, 1):
        x = s * 15
        g.add(box(8.4, 8.4, 2.4), "stone", M((x, 0, 0)))
        for k in range(8):  # alternating block courses
            g.add(box(6, 6, 3.95), "stone_light" if k % 2 else "stone", M((x, 0, 2.4 + k * 4)))
        g.add(box(7.4, 7.4, 1.4), "sq_gold", M((x, 0, 31.6)))
        g.add(box(7, 7, 1.0), "stone_light", M((x, 0, 33)))
        for y in (-3.05, 3.05):  # runes on both faces
            for k in range(4):
                g.add(box(1.4, 0.2, 2.0), "glow_portal", M((x + (0.8 if k % 2 else -0.8), y, 6 + k * 6)))
    g.add(box(37, 7, 5), "stone", M((0, 0, 34)))
    g.add(box(38, 7.6, 1), "stone_light", M((0, 0, 39)))
    for y in (-3.55, 3.55):
        for k in range(7):
            g.add(box(1.6, 0.2, 1.6), "glow_portal", M((-12 + k * 4, y, 35.7)))
    g.add(prism(ccw([(-14, 40), (14, 40), (0, 46)]), -2.6, 2.6), "stone_light")  # crown
    g.add(prism(ccw([(-3, 40), (3, 40), (3, 44), (0, 47.5), (-3, 44)]), -3.0, 3.0), "stone")  # keystone
    for y in (-3.1, 3.1):
        g.add(OCTA, "glow_portal", M((0, y, 43.2), s=(1.4, 0.4, 1.8)))
    for s in (-1, 1):  # small lanterns on hooks, outside the opening
        g.add(box(0.4, 3, 0.4), "metal", M((s * 19, -2, 26)))
        lantern(g, s * 19, -3.4, 22.5, 1.2)
    return g


def spectator(rng):
    """Viewing terrace 80 x 30, top at 6 (the greybox box stays as collision). Front steps (toward
    the Waygate), stone railings, two ember banners on poles, flower planters."""
    g = Geo()
    W, D, H = 80, 30, 6
    g.add(box(W, D, H - 0.4), mixed(rng, ["stone", "stone", "stone_dark", "stone_light"]))
    g.add(box(W + 0.6, D + 0.6, 0.4), "sq_cream", M((0, 0, H - 0.4)))
    for x in range(-36, 37, 8):  # paving pattern on top
        g.add(box(3.6, D - 4, 0.05), "sq_terracotta" if (x // 8) % 2 else "sq_gold", M((x, 0, H)))
    for k in range(6):  # front steps, 1 high, 2 deep, outside the footprint
        y0 = -D / 2 - (6 - k) * 2
        g.add(box(24, 2, k + 1), "stone_light" if k % 2 else "stone", M((0, y0 + 1, 0)))
    # railings: back and sides full, front either side of the steps
    def rail(x0, y0, x1, y1):
        L = math.dist((x0, y0), (x1, y1))
        ang = math.atan2(y1 - y0, x1 - x0)
        n = max(1, int(L / 4))
        for i in range(n + 1):
            t = i / n
            g.add(box(0.9, 0.9, 3), "stone_light", M((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, H)))
        g.add(box(L + 1.2, 1.4, 0.6), "stone", M(((x0 + x1) / 2, (y0 + y1) / 2, H + 3), (0, 0, ang)))
    rail(-W / 2 + 1, D / 2 - 1, W / 2 - 1, D / 2 - 1)
    for s in (-1, 1):
        rail(s * (W / 2 - 1), -D / 2 + 1, s * (W / 2 - 1), D / 2 - 1)
        rail(s * (W / 2 - 1), -D / 2 + 1, s * 13, -D / 2 + 1)
        # banner pole with an ember banner, at the back corners
        px, py = s * (W / 2 - 4), D / 2 - 4
        g.add(cyl(6, 0.5, 0.4, 16), "metal", M((px, py, H)))
        g.add(OCTA, "sq_gold", M((px, py, H + 16.4), s=0.7))
        g.add(box(0.3, 0.3, 0.3), "metal", M((px - s * 2, py, H + 15)))
        g.add(box(4, 0.25, 0.5), "metal", M((px - s * 2.2, py, H + 15)))
        g.add(prism(ccw([(-2, 6.2), (2, 6.2), (2, 14.8), (-2, 14.8)]), -0.15, 0.15), "banner", M((px - s * 2.2, py, H)))
        g.add(OCTA, "glow_fire", M((px - s * 2.2, py - 0.3, H + 11), s=(1.0, 0.3, 1.5)))
        g.add(box(3.4, 0.2, 0.6), "sq_gold", M((px - s * 2.2, py - 0.2, H + 13.6)))
        # planters by the steps
        g.add(box(4, 4, 1.6), "plank_dark", M((s * 16, -D / 2 - 3, 0)))
        for k in range(4):
            g.blob(rng, (s * 16 + rng.uniform(-1.2, 1.2), -D / 2 - 3 + rng.uniform(-1.2, 1.2), 2.0), 0.9,
                   rng.choice(["flower_pink", "flower_yellow", "flower_blue", "flower_orange"]), sub=1)
    return g


def town_board(rng):
    """Town menu board: roofed chalkboard on posts. The board is the largest part by bounding volume
    (AssetLoader.LargestPart puts the menu text on it), so posts and roof are separate, smaller meshes."""
    board = Geo().add(box(13, 1.0, 8), "forest_dark", M((0, 0, 3.5)))
    board.add(box(14, 1.4, 0.8), "timber", M((0, 0, 2.9)))
    board.add(box(14, 1.4, 0.8), "timber", M((0, 0, 11.4)))
    for s in (-1, 1):
        board.add(box(0.8, 1.4, 9.3), "timber", M((s * 6.8, 0, 2.9)))
    board.add(box(6, 0.4, 1.2), "awning_gold", M((0, -0.8, 11.0)))  # header plaque
    for x in (-5.5, 5.5):
        board.add(OCTA, "sq_gold", M((x, -0.8, 11.8), s=0.35))
    posts = []
    for s, name in ((-1, "L"), (1, "R")):
        p = Geo().add(box(1.0, 1.0, 13.4), "timber", M((s * 7.6, 0, 0)))
        p.add(box(1.6, 1.6, 0.6), "stone", M((s * 7.6, 0, 0)))
        posts.append(("Hub_TownBoard_Post" + name, p))
    roof = Geo()
    for s in (-1, 1):
        poly = [(0, 15), (s * 2.0, 13.2), (s * 2.0, 13.7), (0, 15.5)]
        roof.add(prism(ccw(poly), -8.6, 8.6), "roof_tile", M(r=(0, 0, math.pi / 2)))
    roof.add(OCTA, "sq_gold", M((0, 0, 15.6), s=0.4))
    return [("Hub_TownBoard", board), ("Hub_TownBoard_Roof", roof)] + posts


def market_stall(rng, awning):
    """Market stall 18 x 10, 12 high: counter with produce crates, striped sloping awning on 4 poles."""
    g = Geo()
    g.add(box(16, 7, 3.4), "plank", M((0, 0.5, 0)))
    g.add(box(16.6, 7.6, 0.4), "plank_dark", M((0, 0.5, 3.4)))
    g.add(box(15, 0.3, 2.6), awning, M((0, -3.15, 0.5)))
    produce = [("apple", 0.55), ("flower_orange", 0.5), ("leaf_bright", 0.75), ("hay", 0.5), ("flower_pink", 0.5)]
    for k, x in enumerate((-5, 0, 5)):
        g.add(box(4.2, 3.2, 1.2), "plank_dark", M((x, -0.6, 3.8), (0.25, 0, 0)))
        col, r = produce[(k + (awning == "awning_gold")) % len(produce)]
        for j in range(6):
            g.blob(rng, (x + (j % 3 - 1) * 1.2, -0.6 + (j // 3 - 0.5) * 1.2, 5.0 + (j // 3) * 0.3), r, col, sub=1, lump=0.2)
    g.add(box(4, 2.6, 2.6), "plank_dark", M((-4, 2.8, 3.8)))  # back shelf with a sack
    g.blob(rng, (3.5, 2.8, 4.9), 1.3, "cloth", (1, 0.8, 1.1), sub=1)
    for sx in (-1, 1):
        for sy, hh in ((-1, 10), (1, 12)):
            g.add(box(0.7, 0.7, hh), "timber", M((sx * 8.6, sy * 4.6, 0)))
    ang = math.atan2(2, 9.2)
    L = math.hypot(9.2, 2) + 1.2
    for k in range(6):
        g.add(box(3.0, L, 0.3), awning if k % 2 == 0 else "sq_cream", M((-7.5 + k * 3, 0, 11.1), (ang, 0, 0)))
    for k in range(9):  # scalloped valance on the front edge
        g.add(prism(ccw([(-1, 0), (1, 0), (0, -1.3)]), -0.1, 0.1), awning if k % 2 == 0 else "sq_cream",
              M((-8 + k * 2, -L / 2 * math.cos(ang) - 0.1, 10.1 - 0.0)))
    return g


def market_stall_a(rng):
    return market_stall(rng, "awning_red")


def market_stall_b(rng):
    return market_stall(rng, "awning_gold")


def sell_stall(rng):
    """Buyback booth 12 x 10, 9 high: counter on the greybox block, scale, coin chest, small awning."""
    g = Geo()
    g.add(box(10, 10, 3.6), "timber", M((0, 0, 0)))
    for y in (-5.05, 5.05):
        g.add(box(9, 0.2, 2.8), "roof_teal", M((0, y, 0.4)))
    g.add(box(10.8, 10.8, 0.4), "plank", M((0, 0, 3.6)))
    # scale: post, beam, two gold pans
    g.add(box(0.4, 0.4, 3.4), "metal", M((-2, 0, 4)))
    g.add(box(4.6, 0.3, 0.3), "metal", M((-2, 0, 7.3)))
    for s in (-1, 1):
        g.add(box(0.1, 0.1, 1.6), "metal", M((-2 + s * 2.1, 0, 5.8)))
        g.add(cyl(8, 1.0, 1.2, 0.3), "sq_gold", M((-2 + s * 2.1, 0, 5.5)))
    # coin chest, lid open, coins heaped
    g.add(box(3.4, 2.4, 1.6), "plank_dark", M((2.6, 0.6, 4)))
    g.add(box(3.6, 0.3, 2.0), "plank_dark", M((2.6, 1.9, 5.6), (-0.4, 0, 0)))
    g.add(box(3.6, 2.6, 0.3), "sq_gold", M((2.6, 0.6, 4.6)))
    for k in range(6):
        g.add(cyl(6, 0.45, 0.45, 0.15), "sq_gold", M((2.6 + rng.uniform(-1.3, 1.3), 0.6 + rng.uniform(-0.9, 0.9), 5.6 + k * 0.05)))
    g.blob(rng, (2.6, 0.6, 5.6), 1.1, "awning_gold", (1.2, 0.8, 0.4), sub=1)
    # corner posts and a striped awning
    for sx in (-1, 1):
        for sy in (-1, 1):
            g.add(box(0.6, 0.6, 9), "timber", M((sx * 5.6, sy * 4.6, 0)))
    for k in range(4):
        g.add(box(3.0, 10.6, 0.3), "awning_gold" if k % 2 == 0 else "roof_teal", M((-4.5 + k * 3, 0, 9)))
    g.add(box(4, 0.3, 1.4), "sq_cream", M((0, -5.4, 7.4)))  # sign plank under the awning
    return g


def plot_lot(rng):
    """Edging for one 120 x 120 plot: cream picket fence on 3 sides, stone corner posts, and lantern
    gate pillars with flower boxes on the open street side (-Y). Empty inside."""
    g = Geo()
    s = 60
    def fence(x0, y0, x1, y1):
        L = math.dist((x0, y0), (x1, y1))
        ang = math.atan2(y1 - y0, x1 - x0)
        n = int(L / 6)
        for i in range(1, n):
            t = i / n
            g.add(box(0.6, 0.6, 3.2), "sq_cream", M((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 0), (0, 0, ang)))
        for z in (1.0, 2.4):
            g.add(box(L, 0.3, 0.5), "sq_cream", M(((x0 + x1) / 2, (y0 + y1) / 2, z), (0, 0, ang)))
    fence(-s, s, s, s)
    fence(-s, -s, -s, s)
    fence(s, -s, s, s)
    for x in (-s, s):
        g.add(box(2.2, 2.2, 4), "stone_light", M((x, s, 0)))
        g.add(box(2.6, 2.6, 0.5), "sq_gold", M((x, s, 4)))
        # gate pillars on the street side: taller, lanterns on top, flower boxes beside
        g.add(box(2.6, 2.6, 6), mixed(rng, ["stone_light", "stone"]), M((x, -s, 0)))
        g.add(box(3.0, 3.0, 0.5), "stone", M((x, -s, 6)))
        lantern(g, x, -s, 6.5, 1.4)
        bx = x - math.copysign(4, x)
        g.add(box(4, 1.8, 1.2), "plank_dark", M((bx, -s, 0)))
        for k in range(3):
            g.blob(rng, (bx + (k - 1) * 1.2, -s, 1.6), 0.7, rng.choice(["flower_pink", "flower_yellow", "flower_blue", "flower_orange"]), sub=1)
    return g


# --- backdrop houses (not enterable: closed doors, no interior) -------------------------------------
# Solid bodies, so windows sit on the face: face(m) shifts a sides() frame so the body face is at
# local y = -0.7, and window(..., pane_y=-0.8) puts the glowing pane just outside it.

def face(m):
    return m @ M((0, 0.7, 0))


def _door(g, m, x=0, col="plank_dark", w=4.4, h=7.5):
    g.add(box(w, 0.4, h), col, m @ M((x, -1.1, 0)))
    g.add(box(w + 1, 0.6, 0.7), "timber", m @ M((x, -1.2, h)))
    g.add(OCTA, "sq_gold", m @ M((x + w / 2 - 0.8, -1.4, h / 2), s=0.25))


FLOWERS = ["flower_pink", "flower_yellow", "flower_blue", "flower_orange", "leaf_bright"]


def _flowerbox(g, rng, m, x, z, w):
    g.add(box(w, 1.2, 0.8), "plank_dark", m @ M((x, -1.6, z)))
    for k in range(int(w / 0.9)):
        c = m @ Vector((x - w / 2 + 0.5 + k * 0.9, -1.6, z + 0.9))
        g.blob(rng, tuple(c), 0.45, rng.choice(FLOWERS), sub=1)


def house_a(rng):
    """Narrow two-storey townhouse: stone ground floor, jettied half-timbered upper floor in peach
    plaster, steep teal roof, chimney. Footprint 16 x 18, about 30 high."""
    g = Geo()
    w, d, h1, h2 = 16, 18, 10, 9
    up = h1 + 0.8
    g.add(box(w, d, h1), mixed(rng, ["stone", "stone_light"]))
    g.add(box(w + 2, d + 2, 0.8), "timber", M((0, 0, h1)))
    g.add(box(w + 1.6, d + 1.6, h2), "plaster_peach", M((0, 0, up)))
    for side, (m, L) in sides(w, d).items():
        mm = face(m)
        if side == "front":
            _door(g, mm)
            for x in (-5, 5):
                window(g, x, 3, 4, 7.5, mm, "roof_teal", pane_y=-0.8)
        elif side in ("left", "right"):
            window(g, 0, 3, 4, 7.5, mm, "roof_mustard", pane_y=-0.8)
    for side, (m, L) in sides(w + 1.6, d + 1.6).items():
        mm = face(m)
        timber_frame(g, L, up, up + h2, mm @ M((0, 0.5, 0)), [-L / 2 + 0.4, L / 2 - 0.4, 0], [(-L / 2 + 1, -2), (L / 2 - 1, 2)])
        for x in (-4.5, 4.5):
            window(g, x, 3, up + 2.5, up + 6.5, mm, "roof_teal", pane_y=-0.8)
        if side == "front":
            for x in (-4.5, 4.5):
                _flowerbox(g, rng, mm, x, up + 1.2, 4)
    gable_roof(g, w + 1.6, d + 1.6, up + h2, 9, "roof_teal", "plaster_peach", over=1.4)
    g.add(box(2.6, 2.6, 9), "stone_dark", M((w / 2 - 2, d / 2 - 4, up + h2 + 2)))
    g.add(box(3.2, 3.2, 0.6), "stone", M((w / 2 - 2, d / 2 - 4, up + h2 + 11)))
    return g


def house_b(rng):
    """Cottage: low cream walls, deep golden thatch, round-topped door, flower boxes, stone chimney.
    Footprint 24 x 16, about 22 high."""
    g = Geo()
    w, d, h = 24, 16, 9
    g.add(box(w, d, h), mixed(rng, ["plaster", "plaster", "sq_cream"]))
    g.add(box(w + 0.4, d + 0.4, 1.4), "stone")
    for side, (m, L) in sides(w, d).items():
        mm = face(m)
        if side == "front":
            _door(g, mm, -2, "roof_plum", 4.2, 7)
            g.add(cyl(8, 2.1, 2.1, 0.4), "roof_plum", mm @ M((-2, -1.1, 7), (math.pi / 2, 0, 0)) @ M((0, 0, -0.2)))
            for x in (-8, 6.5):
                window(g, x, 3.4, 3.5, 6.8, mm, "roof_teal", pane_y=-0.8)
                _flowerbox(g, rng, mm, x, 2.4, 4.2)
        else:
            window(g, 0, 3.4, 3.5, 6.8, mm, None if side == "back" else "roof_teal", pane_y=-0.8)
    gable_roof(g, w, d, h, 10, "hay", "plaster", over=2.4, t=1.8)  # thick thatch, low eaves
    g.add(cyl(8, 1.3, 1.3, d + 4.6), "hay_dark", M((0, -d / 2 - 2.3, h + 11.3), (-math.pi / 2, 0, 0)))  # ridge roll
    g.add(box(3, 3, 17), mixed(rng, ["stone", "stone_light"]), M((-w / 2 + 2, 0, 0)))
    g.add(box(3.6, 3.6, 0.6), "stone_dark", M((-w / 2 + 2, 0, 17)))
    for k in range(5):  # garden flowers along the front
        g.blob(rng, (-10 + k * 4.6, -d / 2 - 2.4, 0.6), 0.9, rng.choice(FLOWERS), sub=1)
    return g


def house_c(rng):
    """House over a shopfront: wide shop window and a striped awning on the ground floor, yellow
    plaster upper floor with a flowered balcony, plum roof. Footprint 22 x 16, about 30 high."""
    g = Geo()
    w, d, h1, h2 = 22, 16, 10, 9
    g.add(box(w, d, h1), "timber")
    g.add(box(w, d, h2), "plaster_yellow", M((0, 0, h1)))
    g.add(box(w + 1, d + 1, 0.8), "sq_terracotta", M((0, 0, h1 - 0.4)))
    fm = face(sides(w, d)["front"][0])
    window(g, -4.5, 10, 2, 7.5, fm, None, "plank_dark", pane_y=-0.8)  # shop window
    _door(g, fm, 6.5, "roof_teal", 4.2, 7.5)
    g.add(box(8, 0.5, 1.6), "sq_cream", fm @ M((-4.5, -1.4, 8.0)))  # shop sign with goods painted on
    for k in range(4):
        g.add(box(1.2, 0.3, 0.9), ["apple", "flower_orange", "leaf_bright", "awning_gold"][k], fm @ M((-7.5 + k * 2, -1.7, 8.35)))
    for k in range(7):  # striped awning over the shop
        g.add(box(3.2, 4.2, 0.3), "awning_red" if k % 2 == 0 else "sq_cream", fm @ M((-9.6 + k * 3.2, -2.9, 8.9), (0.45, 0, 0)))
    for side, (m, L) in sides(w, d).items():
        mm = face(m)
        for x in ((-6, 0, 6) if side in ("front", "back") else (-3.5, 3.5)):
            window(g, x, 3, h1 + 2.5, h1 + 6.5, mm, "roof_plum", pane_y=-0.8)
        if side != "front":
            window(g, 0, 4, 3, 7, mm, pane_y=-0.8)
    g.add(box(10, 2.4, 0.5), "plank", fm @ M((0, -2.0, h1 + 1.0)))  # balcony
    for x in (-4.8, -1.6, 1.6, 4.8):
        g.add(box(0.3, 0.3, 2.4), "metal", fm @ M((x, -3.0, h1 + 1.5)))
    g.add(box(10, 0.3, 0.3), "metal", fm @ M((0, -3.0, h1 + 3.8)))
    _flowerbox(g, rng, fm @ M((0, -0.6, 0)), 0, h1 + 1.5, 8)
    gable_roof(g, w, d, h1 + h2, 8, "roof_plum", "plaster_yellow", over=1.6)
    g.add(box(2.6, 2.6, 8), "stone_dark", M((w / 2 - 3, 2, h1 + h2 + 2)))
    return g


# name -> builder(rng), triangle budget
BUILDERS = {
    "Hub_GuildHall": (guild_hall, 8000), "Hub_Library": (library, 8000), "Hub_Blacksmith": (blacksmith, 8000),
    "Hub_Fountain": (fountain, 5000), "Hub_Waygate": (waygate, 5000), "Hub_Spectator": (spectator, 5000),
    "Hub_TownBoard": (town_board, 5000), "Hub_MarketStall_A": (market_stall_a, 5000), "Hub_MarketStall_B": (market_stall_b, 5000),
    "Hub_SellStall": (sell_stall, 5000), "Hub_PlotLot": (plot_lot, 5000),
    "Hub_Willow": (willow_tree.willow, 20000), "Hub_Willow_Crown": (willow_tree.crown, 20000),
    "Hub_House_A": (house_a, 5000), "Hub_House_B": (house_b, 5000), "Hub_House_C": (house_c, 5000),
}
BUILDERS.update(houses.BUILDERS)
BUILDERS.update(skyline.BUILDERS)
BUILDINGS = {"GuildHall": "Hub_GuildHall", "Library": "Hub_Library", "Blacksmith": "Hub_Blacksmith"}

# Invisible collision HubBuilder adds where the art reaches past the greybox collision (HUB_DESIGN.md
# step 3 notes). Local frame like the models: (shape, x, y, centre z, size X, size Y (up), size Z, tilt deg).
# "cyl" is an upright cylinder; "box" is tilted about its local X (a ramp rising toward the front, -Y).
COLLIDERS = {
    "Hub_Library": [("cyl", -28, 22, 30, 18, 60, 18, 0)],  # the reading tower
    "Hub_Spectator": [("box", 0, -21, 2.55, 24, 1, 13.4, 26.6)],  # ramp over the front steps (6 up over 12)
}
SHAPES = {"cyl": 1, "box": 2}


def facing_rot(fx, fy):
    """Z rotation that turns the local front (-Y) to face (fx, fy)."""
    return math.atan2(fx, -fy)


def placements(H):
    """[(asset, x, y, rotZ)] in Blender space; everything stands on y = 0."""
    from hub.terrain import DIRS, xy
    L = H.H
    out = [("Hub_Willow", 0.0, 0.0, 0.0), ("Hub_Willow_Crown", 0.0, 0.0, 0.0), ("Hub_Fountain", *xy(L["fountain"]["center"]), 0.0), ("Hub_TownBoard", *xy(L["menuBoard"]), 0.0),
           ("Hub_Waygate", *xy(L["waygate"]["center"]), 0.0), ("Hub_Spectator", *xy(L["spectator"]["center"]), 0.0)]
    out += [(BUILDINGS[b["id"]], *xy(b["center"]), facing_rot(*DIRS[b["facing"]])) for b in L["buildings"]]
    ms = L["marketStalls"]
    cx, cy = xy(ms["center"])
    out += [("Hub_MarketStall_A" if i % 2 == 0 else "Hub_MarketStall_B", cx + o[0], cy - o[2], 0.0)
            for i, o in enumerate(ms["stalls"], 1)]
    out.append(("Hub_SellStall", cx + ms["sellStall"][0], cy - ms["sellStall"][2], 0.0))
    out += [("Hub_PlotLot", x, y, facing_rot(*f)) for x, y, _, f in H.lots]
    return out
