"""Kitchen stations and tavern placeables (INTERIOR_DESIGN.md step 3): Stations.<Name> and Props.MenuBoard.

Unlike the kit, these are fitted by AssetLoader into the greybox box TavernBuilder makes (uniform scale,
centred), so each is authored at exactly that box size: x = width, y = depth, z = height from z 0, centred
on x/y. The front (where the cook / player stands) is -y. MenuBoard's front is -y too (TavernBuilder turns it
to face the room; the menu text is code-drawn on that face).

A station's heat plate (recoloured by KitchenService, food sits on it) is its own object "<Name>_Heat";
TavernBuilder renames it to "Glow". Faces in glow_* colours still become "<Name>_Glow" (Neon)."""
import math

from mathutils import Matrix, Vector

import palette as P
from geo import OCTA, Geo, M, box, cyl, mixed, prism, tube

TRIS = 2000


BIG = 6000  # the reference-matched stations (brick courses, rivets, chain links)

# Colours for the reference-matched stations (registered once; appended to the palette like creature colours).
for _n, _rgb in {
    "brick": (170, 92, 62), "brick_dark": (130, 70, 50), "brick_light": (196, 120, 84), "grout_dark": (58, 44, 40),
    "pave": (150, 124, 104), "pave_dark": (116, 96, 82), "pave_light": (176, 152, 128),
    "iron": (40, 40, 44), "iron_edge": (78, 74, 72), "rivet": (132, 120, 104),
    "steel": (178, 182, 188), "steel_dark": (122, 126, 134),
    "wicker": (180, 132, 72), "wicker_dark": (140, 98, 54),
    "stone_brown": (132, 112, 94), "stone_brown_dark": (98, 82, 70), "stone_brown_light": (160, 138, 114),
    "sandstone": (210, 188, 142),
    "glow_crystal": (70, 230, 205),
}.items():
    if _n not in P.RGB:
        P.add_solid(_n, _rgb)

STONE_BRICKS = ["stone", "stone_light", "stone_dark", "stone"]
RED_BRICKS = ["brick", "brick", "brick_dark", "brick_light"]
PAVERS = ["pave", "pave_light", "pave_dark"]
BROWN_STONE = ["stone_brown", "stone_brown_light", "stone_brown_dark"]


def cbox(sx, sy, sz):
    """Box centred on the origin."""
    v, f = box(sx, sy, sz)
    return [(x, y, z - sz / 2) for x, y, z in v], f


def frame(c, t, n):
    """Transform putting a part's x on t, y on n and z on t x n, at c."""
    t = Vector(t).normalized()
    n = Vector(n)
    n = (n - t * t.dot(n)).normalized()
    b = t.cross(n)
    return Matrix(((t.x, n.x, b.x, c[0]), (t.y, n.y, b.y, c[1]), (t.z, n.z, b.z, c[2]), (0, 0, 0, 1)))


def flip(part):
    v, f = part
    return v, [tuple(reversed(x)) for x in f]


def bowl(n, r0, r1, h, t):
    """Open vessel (pan, pot, basket): outer wall, rim, inner wall and floor, so you can look inside."""
    rings = [(r0, 0), (r1, h), (r1 - t, h), (r0 - t, t)]
    v = [(math.cos(i / n * math.tau) * r, math.sin(i / n * math.tau) * r, z) for r, z in rings for i in range(n)]
    f = []
    for k in range(3):  # outer wall, rim, inner wall
        a, b = k * n, (k + 1) * n
        f += [(a + i, a + (i + 1) % n, b + (i + 1) % n, b + i) for i in range(n)]
    f.append(tuple(range(3 * n, 4 * n)))  # inner floor, up
    f.append(tuple(range(n - 1, -1, -1)))  # bottom, down
    return v, f


def ring(n, r0, r1, h):
    """Flat annulus (washer) from z 0 to h."""
    rings = [(r1, 0), (r1, h), (r0, h), (r0, 0)]
    v = [(math.cos(i / n * math.tau) * r, math.sin(i / n * math.tau) * r, z) for r, z in rings for i in range(n)]
    f = []
    for k in range(4):
        a, b = k * n, ((k + 1) % 4) * n
        f += [(a + i, a + (i + 1) % n, b + (i + 1) % n, b + i) for i in range(n)]
    return v, f


def sector(r0, r1, a0, a1, h, steps=3):
    """Annular slab between angles a0..a1 (a cracked flagstone)."""
    angs = [a0 + (a1 - a0) * k / steps for k in range(steps + 1)]
    outline = [(math.cos(a) * r1, math.sin(a) * r1) for a in angs] + [(math.cos(a) * r0, math.sin(a) * r0) for a in reversed(angs)]
    n = len(outline)
    v = [(x, y, 0) for x, y in outline] + [(x, y, h) for x, y in outline]
    f = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]
    f += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return v, f


def loop(pts, r, n=5):
    return tube(pts, [r] * len(pts), n)


def brick_block(g, rng, w, d, h, z0, cols, at=(0, 0), course=0.5, blen=1.0, faces="flr", hole=None):
    """A grout core faced with staggered bricks on the given faces (f front -y, b back, l left, r right).
    hole(u, z) -> True skips front bricks there (u = x on the front face)."""
    ax, ay = at
    rows = max(1, round(h / course))
    ch = h / rows
    sides = {"f": ((0, -d / 2), (1, 0, 0), (0, -1, 0), w), "b": ((0, d / 2), (-1, 0, 0), (0, 1, 0), w),
             "l": ((-w / 2, 0), (0, -1, 0), (-1, 0, 0), d), "r": ((w / 2, 0), (0, 1, 0), (1, 0, 0), d)}
    for r in range(rows):
        zc = z0 + (r + 0.5) * ch
        for k in faces:
            (cx, cy), t, nrm, L = sides[k]
            s = -L / 2 - (r % 2) * blen / 2
            while s < L / 2 - 0.01:
                a, b = max(s, -L / 2), min(s + blen, L / 2)
                s += blen
                u = (a + b) / 2
                if b - a < 0.25 or (hole and k == "f" and hole(u, zc)):
                    continue
                c = (ax + cx + t[0] * u, ay + cy + t[1] * u, zc)
                g.add(cbox(b - a - 0.08, 0.16, ch - 0.08), rng.choice(cols), frame(c, t, nrm))


def flames(g, rng, cx, cy, z, n, spread, tall):
    for k in range(n):
        x = cx + (k - (n - 1) / 2) * spread / max(1, n - 1) + rng.uniform(-0.05, 0.05)
        h = tall * rng.uniform(0.6, 1.0) * (1 - 0.5 * abs(k - (n - 1) / 2) / max(1, n / 2))
        g.add(cyl(5, 0.22, 0, h), "glow_fire", M((x, cy + rng.uniform(-0.1, 0.1), z)))


def logs(g, cx, cy, z, span):
    for s in (-1, 1):
        g.add(cyl(6, 0.16, 0.16, span), "bark", M((cx, cy, z + 0.16), (0, math.pi / 2, s * 0.35)) @ M((0, 0, -span / 2)))


def pan(rng):
    """Stone-brick hearth (6 x 5 x 4) with a fire in an arched firebox, a low brick back wall, and a big
    cast-iron skillet on top; the oil in the skillet is the heat plate."""
    g = Geo()
    R, zs = 1.0, 0.95  # firebox arch radius, spring height
    def hole(u, z):
        return abs(u) < R + 0.05 and (z < zs or (z - zs) ** 2 + u * u < (R + 0.05) ** 2)
    # Core with a recess behind the arch: back block, two front jambs, a bridge over the arch, a sill.
    d, w, h, dep = 4.8, 5.8, 2.4, 0.9
    g.add(box(w - 0.16, d - 0.16 - dep, h), "grout_dark", M((0, dep / 2, 0)))
    for s in (-1, 1):
        g.add(box((w - 0.16) / 2 - R, dep, h), "grout_dark", M((s * ((w - 0.16) / 4 + R / 2), -d / 2 + 0.08 + dep / 2, 0)))
    g.add(box(2 * R, dep, h - zs - R), "grout_dark", M((0, -d / 2 + 0.08 + dep / 2, zs + R)))
    g.add(box(2 * R, dep, 0.3), "stone_dark", M((0, -d / 2 + 0.08 + dep / 2, 0)))
    brick_block(g, rng, w, d, h, 0, STONE_BRICKS, faces="flrb", hole=hole)
    for k in range(9):  # arch stones
        a = k / 8 * math.pi
        c = (math.cos(a) * (R + 0.25), -d / 2 - 0.02, zs + math.sin(a) * (R + 0.25))
        g.add(cbox(0.5, 0.18, 0.36), "stone_light", frame(c, (math.cos(a), 0, math.sin(a)), (0, -1, 0)))
    logs(g, 0, -d / 2 + 0.6, 0.3, 1.6)
    flames(g, rng, 0, -d / 2 + 0.6, 0.45, 5, 1.2, 1.1)
    g.add(box(6, 5, 0.3), "stone_dark", M((0, 0, h)))  # hearth top
    # Back wall behind the pan.
    brick_block(g, rng, 5.8, 0.5, 1.2, h + 0.3, STONE_BRICKS, at=(0, 2.2), faces="flr")
    g.add(box(6, 0.7, 0.15), "stone_dark", M((0, 2.2, h + 1.5)))
    # Skillet: deep cast-iron pan, long handle to the right.
    cx, cy, z = -0.7, -0.3, h + 0.3
    g.add(bowl(20, 1.75, 2.05, 0.55, 0.12), "iron", M((cx, cy, z)))
    g.add(tube([(cx + 1.95, cy, z + 0.4), (cx + 2.7, cy, z + 0.55), (3.0 - 0.25, cy, z + 0.7)], [0.15, 0.13, 0.12], 6), "iron")
    g.add(loop([(2.55, cy - 0.22, z + 0.72), (2.95, cy - 0.2, z + 0.74), (2.95, cy + 0.2, z + 0.74), (2.55, cy + 0.22, z + 0.72)], 0.06), "iron_edge")
    for k in range(6):  # the fire licks up behind the skillet
        x = cx - 1.6 + k * 0.62
        g.add(cyl(5, 0.3, 0, rng.uniform(0.7, 1.1)), "glow_fire", M((x, 1.55 + rng.uniform(-0.1, 0.1), h + 0.3)))
    heat = Geo().add(cyl(20, 1.68, 1.68, 0.04), "flower_orange", M((cx, cy, z + 0.16)))
    return [("Pan", g), ("Pan_Heat", heat)]


def pot(rng):
    """Black iron range (6 x 5 x 4) with a gas-ring style flame under a grate and a steel stock pot of soup;
    the soup is the heat plate."""
    g = Geo()
    h = 2.0
    g.add(box(6, 5, h - 0.15), "iron")
    g.add(box(6.0, 5.0, 0.15), "iron_edge", M((0, 0, h - 0.15)))
    g.add(box(5.8, 0.1, 0.25), "iron_edge", M((0, -2.53, 0)))  # kick plate
    g.add(box(3.6, 0.12, 1.2), "iron_edge", M((0, -2.53, 0.35)))  # oven door
    g.add(box(3.3, 0.1, 0.9), "iron", M((0, -2.57, 0.5)))
    g.add(box(2.4, 0.12, 0.12), "steel_dark", M((0, -2.68, 1.25)))  # door bar
    for s in (-1, 1):
        g.add(cyl(8, 0.18, 0.16, 0.18), "steel_dark", M((s * 2.3, -2.5, 1.65), (math.pi / 2, 0, 0)))  # knobs
    # Burner and grate.
    g.add(cyl(14, 1.1, 1.0, 0.12), "metal", M((0, 0, h)))
    for k in range(10):
        a = k / 10 * math.tau
        g.add(cyl(4, 0.13, 0, 0.42), "glow_fire", M((math.cos(a) * 0.85, math.sin(a) * 0.85, h + 0.08)))
    g.add(ring(16, 1.45, 1.65, 0.08), "iron", M((0, 0, h + 0.37)))  # grate ring on four legs
    for k in range(4):
        a = (k + 0.5) / 4 * math.tau
        g.add(box(0.18, 0.18, 0.45), "iron", M((math.cos(a) * 1.55, math.sin(a) * 1.55, h)))
    # Stock pot.
    z, ph = h + 0.45, 1.58
    g.add(bowl(20, 1.8, 1.85, ph, 0.1), "steel", M((0, 0, z)))
    g.add(ring(20, 1.82, 1.97, 0.1), "steel_dark", M((0, 0, z + ph - 0.1)))  # rolled lip
    g.add(ring(20, 1.79, 1.86, 0.12), "steel_dark", M((0, 0, z + 0.25)))  # base band
    for s in (-1, 1):
        x0 = s * 1.8
        g.add(loop([(x0, -0.35, z + 1.35), (x0 + s * 0.45, -0.35, z + 1.45), (x0 + s * 0.6, 0, z + 1.4),
                    (x0 + s * 0.45, 0.35, z + 1.45), (x0, 0.35, z + 1.35)], 0.07), "steel")
    soup = z + ph - 0.28
    for _ in range(30):  # herbs and veg floating on top
        a, r = rng.uniform(0, math.tau), 1.45 * math.sqrt(rng.random())
        g.add(cbox(rng.uniform(0.22, 0.34), rng.uniform(0.16, 0.26), 0.05), rng.choice(["leaf_bright", "leaf", "leaf_bright", "leaf_dark", "flower_white"]),
              M((math.cos(a) * r, math.sin(a) * r, soup + 0.05), (0, 0, rng.uniform(0, math.pi))))
    heat = Geo().add(cyl(20, 1.74, 1.74, 0.04), "flower_orange", M((0, 0, soup)))
    return [("Pot", g), ("Pot_Heat", heat)]


def fryer(rng):
    """Black riveted iron fryer cabinet (6 x 5 x 4): hooded top over a sunken oil well, two knobs, a firebox
    door, a lever on the left and a wicker basket on a bracket at the right. The oil is the heat plate."""
    g = Geo()
    cx = -0.5
    g.add(box(5.0, 4.6, 0.35), "iron_edge", M((cx, 0, 0)))  # plinth
    for x in (cx - 2.3, cx + 2.3):
        for y in (-2.1, 2.1):
            g.add(box(0.5, 0.5, 0.18), "iron", M((x, y, 0)))  # feet
    g.add(box(4.6, 4.2, 2.2), "iron", M((cx, 0, 0.35)))  # body
    for x in (cx - 2.3, cx + 2.3):  # corner posts up to the hood
        g.add(box(0.36, 0.36, 2.2), "iron_edge", M((x, -2.1, 0.35)))
        g.add(box(0.36, 0.36, 3.45), "iron_edge", M((x, 2.1, 0.35)))
        g.add(box(0.3, 2.6, 1.15), "iron", M((x, 0.8, 2.55)))  # hood sides
    g.add(box(4.6, 0.3, 1.15), "iron", M((cx, 2.05, 2.55)))  # hood back
    g.add(cyl(12, 0.9, 0.9, 0.3, caps=True), "iron", M((cx, 2.05, 3.5), (math.pi / 2, 0, 0)) @ M((0, 0, -0.15)))  # crest
    g.add(box(5.2, 3.6, 0.28), "iron", M((cx, 0.55, 3.7)))  # hood top
    g.add(box(5.4, 3.8, 0.1), "iron_edge", M((cx, 0.55, 3.66)))
    g.add(box(4.9, 0.5, 0.25), "iron_edge", M((cx, -2.15, 2.35)))  # front ledge
    # Oil well rim (the oil is the heat plate).
    for (sx, sy, x, y) in ((3.6, 0.25, 0, -1.3), (3.6, 0.25, 0, 1.0), (0.25, 2.55, -1.8, -0.15), (0.25, 2.55, 1.8, -0.15)):
        g.add(box(sx, sy, 0.3), "iron_edge", M((cx + x, y, 2.55)))
    g.add(box(3.4, 2.1, 0.05), "iron", M((cx, -0.15, 2.55)))
    # Front: knob strip, firebox door.
    g.add(box(3.8, 0.14, 0.55), "iron_edge", M((cx, -2.16, 1.55)))
    for x in (-1.0, 1.0):
        g.add(cyl(8, 0.22, 0.18, 0.22), "rivet", M((cx + x, -2.2, 1.82), (math.pi / 2, 0, 0)))
    g.add(box(1.9, 0.14, 1.2), "iron_edge", M((cx, -2.16, 0.25)))
    g.add(box(1.6, 0.1, 0.9), "iron", M((cx, -2.2, 0.4)))
    g.add(cyl(8, 0.13, 0.11, 0.18), "rivet", M((cx + 0.55, -2.25, 0.85), (math.pi / 2, 0, 0)))
    g.add(box(1.0, 0.06, 0.1), "glow_fire", M((cx, -2.24, 0.48)))  # fire glimpsed under the door
    # Rivets on the front posts, ledge and door frame.
    riv = lambda x, y, z: g.add(OCTA, "rivet", M((x, y, z), s=0.09))  # noqa: E731
    for x in (cx - 2.3, cx + 2.3):
        for k in range(5):
            riv(x, -2.3, 0.6 + k * 0.45)
    for k in range(9):
        riv(cx - 2.2 + k * 0.55, -2.42, 2.47)
    for x in (cx - 0.85, cx + 0.85):
        for z in (0.35, 1.35):
            riv(x, -2.25, z)
    for k in range(8):
        riv(cx - 2.4 + k * 0.68, -1.27, 3.75)
    # Lever on the left.
    g.add(tube([(cx - 2.45, -1.0, 2.0), (cx - 2.5, -1.2, 2.6), (cx - 2.5, -1.4, 3.0)], [0.08, 0.07, 0.07], 5), "iron_edge")
    g.add(cyl(6, 0.14, 0.14, 0.3), "timber_dark", M((cx - 2.5, -1.4, 2.95)))
    # Wicker basket on a bracket at the right.
    bx, by = 2.38, -0.6
    g.add(box(1.25, 1.2, 0.12), "iron_edge", M((bx, by, 1.95)))
    g.add(tube([(cx + 2.4, by, 1.6), (bx, by, 1.95)], [0.06, 0.06], 4), "iron_edge")
    g.add(bowl(12, 0.45, 0.6, 0.62, 0.06), mixed(rng, ["wicker", "wicker_dark", "wicker"]), M((bx, by, 2.07)))
    g.add(ring(12, 0.56, 0.66, 0.08), "wicker_dark", M((bx, by, 2.66)))
    g.add(tube([(bx - 0.58, by, 2.7), (bx - 0.4, by, 3.15), (bx, by, 3.3), (bx + 0.4, by, 3.15), (bx + 0.58, by, 2.7)], [0.05] * 5, 5), "wicker_dark")
    heat = Geo().add(box(3.35, 2.05, 0.05), "flower_yellow", M((cx, -0.15, 2.68)))
    return [("Fryer", g), ("Fryer_Heat", heat)]


def oven(rng):
    """Brick dome oven (6 x 5 x 7) on a stone stand topped with flagstones; an arched mouth glows inside, and
    a short flue at the back. The floor inside the mouth is the heat plate."""
    g = Geo()
    base = 2.6
    brick_block(g, rng, 5.8, 4.8, base - 0.2, 0, PAVERS, course=0.6, blen=1.4, faces="flrb")
    g.add(box(5.64, 4.64, base - 0.2), "grout_dark")
    # Flagstones on top (they stick out a little in front of the dome).
    g.add(box(6, 5, 0.12), "grout_dark", M((0, 0, base - 0.2)))
    y = -2.5
    for dy in (1.3, 1.2, 1.25, 1.25):
        x = -3.0
        while x < 2.99:
            dx = min(rng.uniform(1.0, 1.8), 3.0 - x)
            g.add(box(dx - 0.08, dy - 0.08, 0.2), rng.choice(PAVERS), M((x + dx / 2, y + dy / 2, base - 0.2)))
            x += dx
        y += dy
    # Dome: ellipsoid, centre (0, cy), radii rx, ry, rz.
    cy, rx, ry, rz = 0.4, 2.75, 2.15, 3.4
    R, zs = 1.15, base + 0.85  # mouth radius and spring height
    def in_mouth(x, y, z, pad=0.0):
        return y < cy and abs(x) < R + pad and (z < zs or (z - zs) ** 2 + x * x < (R + pad) ** 2)
    n, J = 28, 9
    V, F = [], []
    for j in range(J + 1):
        phi = j / J * math.pi / 2
        for i in range(n):
            th = i / n * math.tau
            V.append((0.96 * rx * math.cos(phi) * math.cos(th), cy + 0.96 * ry * math.cos(phi) * math.sin(th), base + 0.96 * rz * math.sin(phi)))
    for j in range(J):
        for i in range(n):
            q = (j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i)
            c = [sum(V[k][a] for k in q) / 4 for a in range(3)]
            if not in_mouth(*c):
                F.append(q)
    g.add((V, F), "grout_dark")
    # Brick courses.
    courses = 9
    for j in range(courses):
        phi = (j + 0.5) / courses * math.pi / 2 * 0.94
        cnt = max(5, round(math.tau * rx * math.cos(phi) / 0.8))
        for i in range(cnt):
            th = (i + 0.5 * (j % 2)) / cnt * math.tau
            p = Vector((rx * math.cos(phi) * math.cos(th), cy + ry * math.cos(phi) * math.sin(th), base + rz * math.sin(phi)))
            if in_mouth(p.x, p.y, p.z, 0.45):
                continue
            nrm = Vector((p.x / rx ** 2, (p.y - cy) / ry ** 2, (p.z - base) / rz ** 2))
            t = Vector((-math.sin(th) * rx, math.cos(th) * ry, 0))
            L = math.tau * (rx + ry) / 2 * math.cos(phi) / cnt - 0.09
            H = math.pi / 2 * 0.94 / courses * (rx + rz) / 2 - 0.08
            g.add(cbox(max(0.25, L), 0.3, H), rng.choice(RED_BRICKS), frame(p, t, nrm))
    g.blob(rng, (0, cy, base + rz - 0.15), 0.85, "brick_dark", squash=(1.1, 0.9, 0.35), sub=1, lump=0.05)
    # Arch stones around the mouth (on the dome surface).
    def front_y(x, z):
        k = 1 - (x / rx) ** 2 - ((z - base) / rz) ** 2
        return cy - ry * math.sqrt(max(0.0, k))
    stones = [(math.cos(a), math.sin(a)) for a in (k / 8 * math.pi for k in range(9))]
    for ux, uz in stones:
        x, z = ux * (R + 0.28), zs + uz * (R + 0.28)
        g.add(cbox(0.56, 0.4, 0.42), "brick_light", frame((x, front_y(x, z) - 0.05, z), (ux, 0, uz), (0, -1, 0)))
    for s in (-1, 1):
        for z in (base + 0.25, base + 0.65):
            x = s * (R + 0.28)
            g.add(cbox(0.56, 0.4, 0.38), "brick_light", frame((x, front_y(x, z) - 0.05, z), (s, 0, 0), (0, -1, 0)))
    # Mouth tunnel: inward-facing arch prism, glowing back wall.
    arch = [(-R, base), (R, base), (R, zs)] + [(math.cos(a) * R, zs + math.sin(a) * R) for a in (k / 10 * math.pi for k in range(1, 10))] + [(-R, zs)]
    v, f = prism(arch, cy - ry - 0.2, cy - 0.7)
    m = len(arch)
    g.add((v, [tuple(reversed(x)) for x in f[2:]]), mixed(rng, ["brick_dark", "brick"]))
    g.add((v, [tuple(range(m, 2 * m))]), "glow_fire")
    logs(g, 0, cy - 1.1, base, 1.3)
    flames(g, rng, 0, cy - 1.0, base + 0.1, 4, 1.3, 1.3)
    # Flue at the back.
    g.add(box(0.9, 0.9, 1.4), "brick_dark", M((0, cy + 1.3, base + rz - 0.5)))
    g.add(box(1.1, 1.1, 0.2), "stone_dark", M((0, cy + 1.3, base + rz + 0.85)))
    heat = Geo().add(box(2 * R - 0.1, ry - 0.5, 0.05), "flower_orange", M((0, cy - ry / 2 - 0.65, base + 0.01)))
    return [("Oven", g), ("Oven_Heat", heat)]


def smoker(rng):
    """6 x 7 x 5 timber smokehouse cabinet: firebox below, open rack chamber, roof and stack."""
    g = Geo()
    g.add(box(6, 5, 2), mixed(rng, ["stone", "stone_dark"]))  # firebox
    g.add(box(2.4, 0.1, 1), "glow_fire", M((0, -2.55, 0.4)))
    g.add(box(6, 5, 0.3), "plank_dark", M((0, 0, 2)))
    g.add(box(6, 0.4, 3.6), "plank_dark", M((0, 2.3, 2.3)))  # back
    for s in (-1, 1):
        g.add(box(0.4, 5, 3.6), "plank", M((s * 2.8, 0, 2.3)))
    g.add(box(6, 5, 0.4), "plank_dark", M((0, 0, 5.9)))
    g.add(box(4.6, 4, 0.4), "plank", M((0, 0, 6.3)))
    g.add(cyl(6, 0.4, 0.4, 0.7), "metal", M((1.6, 1.2, 6.3)))  # stack
    for z in (4.6, 5.3):
        g.add(box(5, 0.15, 0.15), "metal", M((0, 0, z)))  # hanging rails
        for x in (-1.6, 0, 1.6):
            g.add(cyl(5, 0.25, 0.3, 0.6), "cap_red", M((x, 0, z - 0.65)))  # sausages
    return [("Smoker", g), ("Smoker_Heat", Geo().add(box(4.6, 3.6, 0.1), "metal", M((0, -0.2, 2.9))))]


def pantry(rng):
    """6 x 6 x 6 open pantry cupboard: shelves of jars, a cheese wheel, sacks below."""
    g = Geo()
    g.add(box(6, 0.4, 6), "plank_dark", M((0, 2.8, 0)))
    for s in (-1, 1):
        g.add(box(0.4, 6, 6), "plank", M((s * 2.8, 0, 0)))
    g.add(box(6, 6, 0.4), "timber_dark", M((0, 0, 5.6)))
    for z in (2.2, 3.9):
        g.add(box(5.2, 5.4, 0.25), "plank", M((0, 0.1, z)))
    for k in range(4):
        g.add(cyl(6, 0.45, 0.4, 0.9), rng.choice(["sq_cream", "honey", "sq_terracotta"]), M((-1.8 + k * 1.2, 0.5, 2.45)))
    g.add(cyl(8, 1.0, 1.0, 0.7), "field_yellow", M((-1.2, 0, 4.15)))  # cheese wheel
    g.add(cyl(6, 0.4, 0.4, 1.0), "leaf_dark", M((1.0, 0.6, 4.15)))
    g.add(cyl(6, 0.4, 0.4, 0.8), "apple", M((2.0, 0.4, 4.15)))
    for x in (-1.3, 1.3):
        g.blob(rng, (x, 0.2, 1), 1.0, rng.choice(["cloth", "hay"]), (1, 1, 0.9), sub=1, lump=0.12)
    return g


def cutting_board(rng):
    """7 x 4 x 5 butcher block table with a board, cleaver, and chopped vegetables."""
    g = Geo()
    for x in (-3, 3):
        for y in (-2, 2):
            g.add(box(0.6, 0.6, 2.8), "plank_dark", M((x, y, 0)))
    g.add(box(6.4, 4.4, 0.25), "plank_dark", M((0, 0, 0.8)))  # lower shelf
    g.add(box(7, 5, 0.6), "wood_light", M((0, 0, 2.8)))
    g.add(box(3.6, 2.6, 0.2), "plank", M((-0.6, -0.4, 3.4)))  # board
    g.add(box(1.4, 0.7, 0.08), "metal", M((-0.2, -0.6, 3.6), (0, 0, 0.3)))  # cleaver
    g.add(box(0.9, 0.3, 0.2), "timber_dark", M((0.9, -0.3, 3.6), (0, 0, 0.3)))
    for k in range(3):
        g.blob(rng, (-1.8 + k * 0.45, 0.2, 3.75), 0.2, "flower_orange", sub=1)
    g.blob(rng, (2.4, -0.6, 3.75), 0.35, "stem", sub=1)
    g.blob(rng, (1.6, 0.6, 1.5), 0.6, "leaf_bright", sub=1)  # cabbage on the shelf
    g.add(cyl(6, 0.6, 0.7, 0.6), "plank_dark", M((-2.6, 1.6, 0.05)))  # bucket on the shelf
    return g


def pass_counter(rng):
    """30 x 4 x 4 serving counter in the hatch: panelled body, oak top, a bell and a ticket rail."""
    g = Geo()
    g.add(box(30, 3.6, 3.2), "plank_dark")
    for k in range(10):
        g.add(box(2.4, 0.15, 2.2), "plank", M((-13.5 + k * 3, -1.85, 0.5)))  # panels, both sides
        g.add(box(2.4, 0.15, 2.2), "plank", M((-13.5 + k * 3, 1.85, 0.5)))
    g.add(box(30, 4, 0.3), "wood_light", M((0, 0, 3.2)))
    g.add(cyl(8, 0.45, 0.2, 0.3), "sq_gold", M((-12, -1, 3.5)))  # service bell
    g.add(box(0.15, 0.15, 0.15), "sq_gold", M((-12, -1, 3.8)))
    for k in range(4):
        g.add(cyl(8, 0.9, 0.75, 0.08), "white", M((12.5, 0.6, 3.5 + k * 0.1)))  # plate stack
    return g


def scrying_table(rng):
    """8 x 8 x 4 stone scrying table: cracked flagstone base disc, stacked pedestal, a round top with a
    carved sandstone rune ring and a glowing teal ring, a crystal ball, and chains hung round the rim."""
    g = Geo()
    # Base disc: a centre stone and a ring of cracked flagstones.
    g.add(cyl(12, 1.3, 1.3, 0.3), "stone_brown_dark")
    for k in range(9):
        a0, a1 = k / 9 * math.tau + 0.02, (k + 1) / 9 * math.tau - 0.02
        g.add(sector(1.33, 3.0 - rng.uniform(0, 0.12), a0, a1, 0.3 - rng.uniform(0, 0.06)), rng.choice(BROWN_STONE))
    # Pedestal.
    for r0, r1, z, h, col in ((1.9, 1.8, 0.3, 0.3, "stone_brown"), (1.5, 1.4, 0.6, 0.3, "stone_brown_dark"),
                              (1.0, 1.05, 0.9, 0.55, "stone_brown"), (1.25, 1.25, 1.45, 0.2, "stone_brown_dark"),
                              (1.05, 1.0, 1.65, 0.3, "stone_brown"), (1.0, 1.7, 1.95, 0.25, "stone_brown_dark")):
        g.add(cyl(14, r0, r1, h), col, M((0, 0, z)))
    # Top: inner slab and a rim of chunky edge stones.
    zt, th = 2.2, 0.4
    g.add(cyl(20, 3.0, 3.0, th), "stone_brown", M((0, 0, zt)))
    for k in range(11):
        a0, a1 = k / 11 * math.tau + 0.015, (k + 1) / 11 * math.tau - 0.015
        g.add(sector(2.95, 3.95, a0, a1, th + rng.uniform(-0.03, 0.03)), rng.choice(BROWN_STONE), M((0, 0, zt)))
    top = zt + th
    g.add(ring(28, 2.0, 2.9, 0.04), "sandstone", M((0, 0, top)))  # rune band
    for r in (2.02, 2.86):
        g.add(ring(28, r - 0.03, r + 0.03, 0.06), "stone_brown_dark", M((0, 0, top)))
    for k in range(22):  # carved glyphs
        a = k / 22 * math.tau
        w, l = rng.uniform(0.12, 0.2), rng.uniform(0.3, 0.45)
        g.add(cbox(w, l, 0.04), "stone_brown_dark", M((math.cos(a) * 2.45, math.sin(a) * 2.45, top + 0.05), (0, 0, a)))
        if k % 2:
            g.add(cbox(l * 0.6, 0.08, 0.04), "stone_brown_dark", M((math.cos(a) * 2.45, math.sin(a) * 2.45, top + 0.05), (0, 0, a)))
    g.add(cyl(20, 2.0, 2.0, 0.03), "stone_brown_light", M((0, 0, top)))
    g.add(ring(20, 1.05, 1.45, 0.04), "glow_crystal", M((0, 0, top)))  # glowing ring
    g.add(ring(20, 0.95, 1.05, 0.06), "sandstone", M((0, 0, top)))
    g.add(cyl(10, 0.6, 0.45, 0.15), "sandstone", M((0, 0, top)))
    g.blob(rng, (0, 0, top + 0.15 + 0.82), 0.85, "glow_crystal", sub=2, lump=0.02)  # crystal ball
    # Chains hung in swags round the rim.
    for k in range(4):
        a0 = k / 4 * math.tau + 0.4
        for i in range(10):
            t = (i + 0.5) / 10
            a = a0 + 0.75 * t
            z = zt + 0.15 - 0.8 * math.sin(math.pi * t)
            p = (math.cos(a) * 4.0, math.sin(a) * 4.0, z)
            tang = (-math.sin(a), math.cos(a), -0.8 * math.pi / 0.75 / 4 * math.cos(math.pi * t))
            nrm = (math.cos(a), math.sin(a), 0) if i % 2 else (0, 0, 1)
            g.add(cbox(0.24, 0.07, 0.13), "metal", frame(p, tang, nrm))
    return g


def ledger(rng):
    """4 x 4 x 3 slanted lectern desk with the open ledger, a quill and an inkpot."""
    g = Geo()
    g.add(box(1.2, 1.2, 2.6), "plank_dark")
    g.add(box(3, 2.2, 0.3), "timber_dark", M((0, 0, 0)))
    tilt = M((0, 0, 2.9), (0.35, 0, 0))
    g.add(box(4, 3, 0.3), "plank", tilt @ M((0, 0, -0.15)))
    for s in (-1, 1):
        g.add(box(1.8, 2.4, 0.15), "sq_cream", tilt @ M((s * 0.95, 0, 0.15), (0, s * 0.06, 0)))  # pages
    g.add(box(0.15, 2.4, 0.2), "banner", tilt @ M((0, 0, 0.1)))  # spine / ribbon
    g.add(cyl(6, 0.25, 0.25, 0.4), "metal", tilt @ M((1.6, 1.2, 0.15)))  # inkpot
    g.add(box(0.1, 0.1, 1.0), "flower_white", tilt @ M((1.6, 1.2, 0.4), (0.4, 0, 0)))  # quill
    return g


def menu_board(rng):
    """10 x 8 x 1 standing chalk slate in a timber frame on two feet; the menu text is code-drawn."""
    g = Geo()
    g.add(box(9, 0.3, 6.4), "lake_water", M((0, -0.1, 1.2)))  # slate (darkest colour in the palette)
    g.add(box(10, 0.8, 0.5), "timber_dark", M((0, 0, 0.8)))
    g.add(box(10, 0.8, 0.5), "timber_dark", M((0, 0, 7.5)))
    for s in (-1, 1):
        g.add(box(0.5, 0.8, 7.2), "timber_dark", M((s * 4.75, 0, 0.8)))
        g.add(box(1.2, 1, 0.8), "timber_dark", M((s * 4.4, 0, 0)))  # feet
    g.add(box(3, 0.2, 0.6), "sq_gold", M((0, -0.45, 7.5)))  # name plate
    return g


BUILDERS = {
    "Pan": (pan, BIG),
    "Pot": (pot, BIG),
    "Oven": (oven, BIG),
    "Fryer": (fryer, BIG),
    "Smoker": (smoker, TRIS),
    "Pantry": (pantry, TRIS),
    "CuttingBoard": (cutting_board, TRIS),
    "Pass": (pass_counter, TRIS),
    "ScryingTable": (scrying_table, BIG),
    "Ledger": (ledger, TRIS),
    "MenuBoard": (menu_board, TRIS),
}


def folder(name):
    """Export folder = the registry group and the ServerStorage.Art folder to import into."""
    return "Props" if name == "MenuBoard" else "Stations"


# Where TavernBuilder puts each (tavern-local Roblox x, z; Data/Stations.luau slots + TavernBuilder), for renders.
PLACES = [("Pantry", -34, 31, 0), ("CuttingBoard", -26, 31, 0), ("Pan", -14, 31, 0), ("Pot", -6, 31, 0), ("Pan", 2, 31, 0),
          ("Oven", 10, 31, 0), ("Fryer", 18, 31, 0), ("Smoker", 26, 31, 0), ("Pass", 0, 12, 0),
          ("ScryingTable", 26, -24, 0), ("Ledger", -32, -20, 0), ("MenuBoard", 13, -34, 180)]
