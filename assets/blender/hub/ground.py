"""Emberhollow ground: 4x5 tiles Hub_Tile_<x>_<z> (x from the west, z from the north, as in Roblox)
plus four hill pieces outside the map (Hub_Border_N/E/S/W) with house silhouettes on them.

Vibrant: saturated grass (flowers come with the scatter), worn orange earth along the paths, cream cobbles in a
running bond over darker grout, terracotta and gold rings in the square, mown-stripe lawns on the plot
lots, a gold star on the spawn pad, patchwork fields on the hills. Overlays sit just above y = 0."""
import math
import random

from mathutils import Vector

import palette as P
from geo import M, Geo, box, prism
from hub.terrain import SKIRT, TX, TZ
from vale.ground import _grid
from vale.roads import clip
from vale.terrain import n2

CELL = 4  # ground grid cell (studs): tiles are 160 x 164, 40 x 41 cells
BORDER_CELL = 10
FIELDS = ["field_yellow", "field_lavender", "field_orange", "field_green", "hubgrass_3", "hubgrass_1"]
ROOFS = ["roof_tile", "roof_teal", "roof_plum", "roof_mustard"]
WALLS = ["plaster", "plaster_peach", "plaster_yellow"]

ROAD_Z, ROAD_STEP, CELL_UP = 0.06, 0.02, 0.03
SQUARE_Z, RING_Z, LOT_Z, SPAWN_Z = 0.25, 0.31, 0.03, 0.34


def paint(H, x, y, h, nz, rng):
    """Palette index for a ground triangle."""
    d_out = H.out_dist(x, y)
    if d_out > 0:
        if nz < 0.82:
            return P.ramp("hubgrass", 0.1)
        if d_out > 35 + 15 * n2(x, y, 40, 43):  # patchwork fields on the hills, rotated cells
            a = 0.5
            u, v = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)
            return P.idx(random.Random(int(u // 55) * 7919 + int(v // 40)).choice(FIELDS))
        return P.ramp("hubgrass", 0.5 + 0.3 * n2(x, y, 30, 44))
    rd = H.road_dist(x, y)
    if rd < 2.5 + 1.8 * n2(x, y, 9, 45):
        return P.ramp("path", 0.5 + 0.5 * n2(x, y, 7, 46))
    return P.ramp("hubgrass", 0.5 + 0.35 * n2(x, y, 45, 47) + 0.15 * n2(x, y, 11, 48) + rng.uniform(-0.05, 0.05))


def _rect(cx, cy, ux, uy, a0, a1, b0, b1, z):
    """Quad in a frame centred at (cx, cy) with axis u: a along u, b across it (CCW from above)."""
    vx, vy = -uy, ux
    return [(cx + ux * a + vx * b, cy + uy * a + vy * b, z) for a, b in ((a0, b0), (a1, b0), (a1, b1), (a0, b1))]


def cobbles(cx, cy, ux, uy, L, W, z, seed, cell=4.0, gap=0.4):
    """Running-bond cobbles over a grout slab, L along u, W across."""
    rng = random.Random(seed)
    out = [(_rect(cx, cy, ux, uy, -L / 2, L / 2, -W / 2, W / 2, z), P.idx("grout"))]
    rows = max(1, round(W / cell))
    ch = W / rows
    for j in range(rows):
        b0 = -W / 2 + j * ch
        a = -L / 2 - (cell / 2 if j % 2 else 0)
        while a < L / 2:
            a0, a1 = max(a, -L / 2), min(a + cell, L / 2)
            if a1 - a0 > gap * 2:
                out.append((_rect(cx, cy, ux, uy, a0 + gap / 2, a1 - gap / 2, b0 + gap / 2, b0 + ch - gap / 2, z + CELL_UP),
                            P.ramp("cobble", rng.random())))
            a += cell
    return out


def ring(c, r0, r1, z, col, n=28):
    out = []
    for i in range(n):
        a, b = i / n * math.tau, (i + 1) / n * math.tau
        out.append(([(c[0] + math.cos(a) * r0, c[1] + math.sin(a) * r0, z), (c[0] + math.cos(a) * r1, c[1] + math.sin(a) * r1, z),
                     (c[0] + math.cos(b) * r1, c[1] + math.sin(b) * r1, z), (c[0] + math.cos(b) * r0, c[1] + math.sin(b) * r0, z)],
                    P.idx(col)))
    return out


def star(c, r0, r1, z, col, points=8):
    da = math.pi / points
    out = []
    for i in range(points):
        a = i / points * math.tau
        out.append(([(c[0], c[1], z), (c[0] + math.cos(a - da) * r0, c[1] + math.sin(a - da) * r0, z),
                     (c[0] + math.cos(a) * r1, c[1] + math.sin(a) * r1, z),
                     (c[0] + math.cos(a + da) * r0, c[1] + math.sin(a + da) * r0, z)], P.idx(col)))
    return out


def overlays(H):
    out = []
    for i, ((ax, ay), (bx, by), w) in enumerate(H.roads):
        L = math.dist((ax, ay), (bx, by))
        out += cobbles((ax + bx) / 2, (ay + by) / 2, (bx - ax) / L, (by - ay) / L, L, w, ROAD_Z + min(ROAD_STEP * i, 0.1), i + 1)
    cx, cy, hx, hy = H.square
    out += cobbles(cx, cy, 1, 0, hx * 2, hy * 2, SQUARE_Z, 99)
    (fx, fy), fr = (0.0, 0.0), 14  # rings round the willow
    for r0, r1, col in ((fr + 2, fr + 5, "sq_terracotta"), (fr + 5, fr + 6, "sq_cream"), (fr + 18, fr + 21, "sq_gold"),
                        (fr + 21, fr + 22, "sq_cream"), (fr + 34, fr + 38, "sq_terracotta")):
        out += ring((fx, fy), r0, r1, RING_Z, col)
    for k in range(4):  # gold diamonds in the square's corners
        sx, sy = cx + (hx - 10) * (1 if k % 2 else -1), cy + (hy - 10) * (1 if k < 2 else -1)
        out.append(([(sx - 5, sy, RING_Z), (sx, sy - 5, RING_Z), (sx + 5, sy, RING_Z), (sx, sy + 5, RING_Z)], P.idx("sq_gold")))
    out += ring(H.spawn, 5.2, 6, SPAWN_Z, "sq_terracotta", 16)
    out += star(H.spawn, 2, 5, SPAWN_Z + 0.01, "sq_gold")
    for lx, ly, s, (dx, dy) in H.lots:  # mown stripes running toward the street
        n = 10
        for k in range(n):
            b0 = -s + k * 2 * s / n
            out.append((_rect(lx, ly, dx, dy, -s, s, b0, b0 + 2 * s / n, LOT_Z), P.ramp("lawn", k % 2)))
    return out


def tile_name(tx, ty):
    return "Hub_Tile_%d_%d" % (tx, TZ - 1 - ty)  # z index counts from the north, like Roblox Z


def tiles(H):
    tw, th = (H.x1 - H.x0) / TX, (H.y1 - H.y0) / TZ
    polys = overlays(H)
    out = []
    for ty in range(TZ):
        for tx in range(TX):
            x0, y0 = H.x0 + tx * tw, H.y0 + ty * th
            g = _grid(H, x0, y0, round(tw / CELL), round(th / CELL), CELL, random.Random(tx * 100 + ty), True, paint)
            for poly, c in polys:
                if max(p[0] for p in poly) < x0 or min(p[0] for p in poly) > x0 + tw or \
                   max(p[1] for p in poly) < y0 or min(p[1] for p in poly) > y0 + th:
                    continue
                cut = clip(poly, x0, y0, x0 + tw, y0 + th)
                if len(cut) >= 3:
                    g.add((cut, [tuple(range(len(cut)))]), c)
            out.append((tile_name(tx, ty), g))
    return out


def house(rng):
    """Backdrop silhouette for the hills: plaster box + gable roof in a bright colour."""
    w, d, h = rng.uniform(12, 18), rng.uniform(10, 14), rng.uniform(12, 17)
    g = Geo().add(box(w, d, h), rng.choice(WALLS))
    r = rng.uniform(5, 8)
    return g.add(prism([(-w / 2 - 1, h), (w / 2 + 1, h), (0, h + r)], -d / 2 - 1, d / 2 + 1), rng.choice(ROOFS))


def merge(dst, src, m):
    o = len(dst.v)
    dst.v += [tuple(m @ Vector(p)) for p in src.v]
    dst.f += [tuple(i + o for i in f) for f in src.f]
    dst.c += src.c


def borders(H):
    """Hill pieces outside the map, each with a few houses on it, gable ends toward the town."""
    S, c = SKIRT, BORDER_CELL
    pieces = {
        "N": (H.x0 - S, H.y1, round((H.x1 - H.x0 + 2 * S) / c), round(S / c)),
        "S": (H.x0 - S, H.y0 - S, round((H.x1 - H.x0 + 2 * S) / c), round(S / c)),
        "E": (H.x1, H.y0, round(S / c), round((H.y1 - H.y0) / c)),
        "W": (H.x0 - S, H.y0, round(S / c), round((H.y1 - H.y0) / c)),
    }
    out = []
    for k, (x0, y0, nx, ny) in pieces.items():
        rng = random.Random("houses" + k)
        g = _grid(H, x0, y0, nx, ny, c, random.Random(k), False, paint)
        x1, y1 = x0 + nx * c, y0 + ny * c
        n = int(max(x1 - x0, y1 - y0) / 55)
        for i in range(n):
            if rng.random() < 0.3:
                continue
            t = (i + 0.5 + rng.uniform(-0.25, 0.25)) / n
            dd = rng.uniform(45, 120)
            if k in "NS":
                x, y = x0 + (x1 - x0) * t, (H.y1 + dd) if k == "N" else (H.y0 - dd)
            else:
                x, y = (H.x1 + dd) if k == "E" else (H.x0 - dd), y0 + (y1 - y0) * t
            if H.out_dist(x, y) < 40:
                continue
            ang = math.atan2(-y - 150, -x) + math.pi / 2  # local +Y toward the town centre
            z = min(H.height(x + a, y + b) for a in (-9, 9) for b in (-9, 9)) - 1.5
            merge(g, house(rng), M((x, y, z), (0, 0, ang)))
        out.append(("Hub_Border_" + k, g))
    return out
