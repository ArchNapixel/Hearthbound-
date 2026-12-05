"""Ground: 8x8 tiles of 250 studs (Vale_Tile_<x>_<z>, x from west, z from north as in Roblox) plus
four border-skirt pieces outside the map (Vale_Border_N/E/S/W) that make the valley walls.

Heights come from terrain.height, colours are per triangle (flat low-poly look): zone ramps blended
over the noisy 50-stud transitions and quantised to the palette, sand/pebble river banks, black mud
round the lake, trampled earth in the arena, rock on steep slopes. Roads/trails are laid on top."""
import math
import random

import palette as P
from geo import Geo
from vale import roads
from vale.terrain import HALF, SKIRT, TILE, TILES, n2

N = 40  # cells per tile side: 6.25 studs, 3200 tris + roads per tile
BORDER_CELL = 12.5

ZONE_RAMP = {"MeadowEdge": "meadow", "Whisperwood": "whisper", "Riverbend": "river", "OldGrove": "grove", "wilds": "wilds"}
_CANDS = [P.idx(f"{r}_{i}") for r in ZONE_RAMP.values() for i in range(len(P.RAMPS[r]))]


def _ramp_rgb(name, s):
    shades = P.RAMPS[name]
    t = min(max(s, 0), 0.999) * (len(shades) - 1)
    i = int(t)
    a, b = shades[i], shades[min(i + 1, len(shades) - 1)]
    return [a[k] + (b[k] - a[k]) * (t - i) for k in range(3)]


def color(V, x, y, h, nz, rng):
    """Palette index for a ground triangle centred at (x, y, h) with normal z component nz."""
    if nz < 0.8:
        return P.ramp("cliff", 0.5 + 0.45 * n2(x, y, 30, 21))
    dl = V.lake_dist(x, y)
    if dl < 10:
        return P.idx("mud_0") if dl < -1 else P.idx("mud_1") if dl < 5 else P.idx("moss_grove")
    dr = V.river_dist(x, y) + 1.5 * n2(x, y, 25, 7)
    if dr < 9:
        if dr < -4:
            return P.idx("wet_0") if dr < -8 else P.idx("wet_1")
        if dr < 1:
            return P.idx("pebble_0") if n2(x, y, 9, 22) > 0 else P.idx("wet_2")
        return P.ramp("sand", 0.5 + 0.5 * n2(x, y, 11, 23)) if n2(x, y, 30, 24) > -0.25 else P.idx("pebble_1")
    (ax, ay), ar = V.arena
    da = math.hypot(x - ax, y - ay) - ar
    if da < 6 + 4 * n2(x, y, 15, 25):
        return P.ramp("arena", 0.5 + 0.4 * n2(x, y, 14, 26) + (0.25 if da > -10 else 0))
    s = 0.5 + 0.32 * n2(x, y, 55, 8) + 0.18 * n2(x, y, 12, 9) + min(max(0.0, h) * 0.004, 0.2)
    rgb = [0.0, 0.0, 0.0]
    # outside the map the valley walls take the palette of the zone they rise behind
    cx, cy = min(max(x, -HALF + 1), HALF - 1), min(max(y, -HALF + 1), HALF - 1)
    for zid, w in V.weights(cx, cy).items():
        if w > 0:
            c = _ramp_rgb(ZONE_RAMP[zid], s)
            for k in range(3):
                rgb[k] += c[k] * w
    rgb = [c + rng.uniform(-5, 5) for c in rgb]
    return min(_CANDS, key=lambda i: sum((P.RGB[P.NAMES[i]][k] - rgb[k]) ** 2 for k in range(3)))


def _grid(V, x0, y0, nx, ny, cell, rng, jitter, paint=color):
    """Triangulated height grid (alternating diagonals). Jitter never moves verts off the piece's edges.
    paint(V, x, y, h, nz, rng) -> palette index (the hub passes its own)."""
    verts = []
    for j in range(ny + 1):
        for i in range(nx + 1):
            gx, gy = x0 + i * cell, y0 + j * cell
            jx = 0 if not jitter or i in (0, nx) else 1.6 * n2(gx, gy, 3.3, 31)
            jy = 0 if not jitter or j in (0, ny) else 1.6 * n2(gx, gy, 3.3, 32)
            x, y = gx + jx, gy + jy
            verts.append((x, y, V.height(x, y)))
    faces = []
    for j in range(ny):
        for i in range(nx):
            a = j * (nx + 1) + i
            b, c, d = a + 1, a + nx + 2, a + nx + 1
            faces += [(a, b, c), (a, c, d)] if (i + j) % 2 else [(a, b, d), (b, c, d)]

    def col(vs):
        (ax, ay, az), (bx, by, bz), (cx, cy, cz) = vs
        ux, uy, uz, wx, wy, wz = bx - ax, by - ay, bz - az, cx - ax, cy - ay, cz - az
        nx_, ny_, nz_ = uy * wz - uz * wy, uz * wx - ux * wz, ux * wy - uy * wx
        nz = nz_ / max(math.sqrt(nx_ * nx_ + ny_ * ny_ + nz_ * nz_), 1e-9)
        return paint(V, (ax + bx + cx) / 3, (ay + by + cy) / 3, (az + bz + cz) / 3, nz, rng)

    return Geo().add((verts, faces), col)


def tile_name(tx, ty):
    return "Vale_Tile_%d_%d" % (tx, TILES - 1 - ty)  # z index counts from the north, like Roblox Z


def tiles(V, only=None):
    """[(name, Geo)] for every tile (or those overlapping rect `only` = (x0, y0, x1, y1))."""
    road_polys = roads.polys(V)
    out = []
    for ty in range(TILES):
        for tx in range(TILES):
            x0, y0 = -HALF + tx * TILE, -HALF + ty * TILE
            if only and (x0 > only[2] or x0 + TILE < only[0] or y0 > only[3] or y0 + TILE < only[1]):
                continue
            rng = random.Random(tx * 100 + ty)
            g = _grid(V, x0, y0, N, N, TILE / N, rng, True)
            for poly, c in road_polys:
                if max(p[0] for p in poly) < x0 or min(p[0] for p in poly) > x0 + TILE or \
                   max(p[1] for p in poly) < y0 or min(p[1] for p in poly) > y0 + TILE:
                    continue
                cut = roads.clip(poly, x0, y0, x0 + TILE, y0 + TILE)
                if len(cut) >= 3:
                    g.add((cut, [tuple(range(len(cut)))]), c)
            out.append((tile_name(tx, ty), g))
    return out


def borders(V):
    # N/S walls are split in two: a Roblox MeshPart may be at most 2048 studs on any side.
    E = HALF + SKIRT
    n_half, n_short = int(E / BORDER_CELL), int(SKIRT / BORDER_CELL)
    pieces = {
        "N1": (-E, HALF, n_half, n_short), "N2": (0, HALF, n_half, n_short),
        "S1": (-E, -E, n_half, n_short), "S2": (0, -E, n_half, n_short),
        "E": (HALF, -HALF, n_short, int(2 * HALF / BORDER_CELL)), "W": (-E, -HALF, n_short, int(2 * HALF / BORDER_CELL)),
    }
    return [("Vale_Border_" + k, _grid(V, x0, y0, nx, ny, BORDER_CELL, random.Random(k), False))
            for k, (x0, y0, nx, ny) in pieces.items()]
