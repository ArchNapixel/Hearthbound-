"""Roads and trails: wobbly dirt ribbons laid just above the flat ground (y = 0 stays walkable),
clipped per tile by ground.py. Trails are decorative winding paths (not gameplay) that lead to
points of interest: the Whisperwood shrine, the bridge, the boss clearing and the black lake."""
import math

import palette as P
from vale.terrain import n2, smooth

ROAD_Z = 0.06  # + ROAD_STEP per road so overlapping ribbons never z-fight
ROAD_STEP = 0.03
TRAIL_Z = 0.03
PLAZA_Z = 0.2


def far_end(V, zone):
    """End of the road that leads into `zone` (the end away from the fork)."""
    for a, b, _ in V.roads:
        e = b if a == V.fork else a
        if V.zone_at(*e) == zone:
            return e
    return None


def setup(V):
    """Fills V.trails and the fixed points of interest the trails lead to."""
    cx, cy, hx, hy = V.zones["Whisperwood"]
    V.shrine = (cx - hx * 0.4, cy + hy * 0.45)
    V.ring_clearing = (cx + hx * 0.1, cy + hy * 0.55)
    rcx, rcy, rhx, rhy = V.zones["Riverbend"]
    V.river_camp = (rcx + rhx * 0.55, rcy + rhy * 0.2)
    bx, by = V.bridge
    half = V.river["w"] / 2 + 10
    (ax, ay), ar = V.arena
    (lx, ly), lr = V.lake
    trails = []

    def wind(a, b, w, seed, amp=12):
        L = math.dist(a, b)
        n = max(2, int(L / 10))
        nx, ny = -(b[1] - a[1]) / L, (b[0] - a[0]) / L
        pts = []
        for i in range(n + 1):
            t = i / n
            off = (amp * n2(t * 3, seed * 3.0, 1, seed) + amp * 0.5 * n2(t * 9, seed * 5.0, 1, seed + 1)) * math.sin(math.pi * t)
            pts.append((a[0] + (b[0] - a[0]) * t + nx * off, a[1] + (b[1] - a[1]) * t + ny * off))
        trails.append((pts, w))

    def toward(c, r, p):
        d = math.dist(c, p)
        return (c[0] + (p[0] - c[0]) / d * r, c[1] + (p[1] - c[1]) / d * r)

    we, re, ge = far_end(V, "Whisperwood"), far_end(V, "Riverbend"), far_end(V, "OldGrove")
    if we:
        wind(we, V.shrine, 5, 1, 45)
        mid = ((we[0] + V.fork[0]) / 2, (we[1] + V.fork[1]) / 2)
        wind(mid, V.ring_clearing, 5, 2, 40)
    if re:
        wind(re, (bx - half + 2, by), 8, 3, 6)
        wind((bx + half - 2, by), V.river_camp, 7, 4, 14)
    if ge:
        wind(ge, toward((ax, ay), ar + 6, ge), 6, 5, 30)
        wind(ge, toward((lx, ly), lr + 14, ge), 6, 6, 30)
    V.trails = trails


def _ribbon(V, pts, w, z, seed, taper0, taper1):
    """Ribbon polygons [(verts, palette idx)] along a polyline: dark edges, lighter worn centre."""
    seg = [math.dist(a, b) for a, b in zip(pts, pts[1:])]
    L = sum(seg)
    samples, d, k = [], 0.0, 0
    n = max(2, int(L / 5))
    for i in range(n + 1):
        s = L * i / n
        while k < len(seg) - 1 and d + seg[k] < s:
            d += seg[k]
            k += 1
        t = (s - d) / max(seg[k], 1e-9)
        a, b = pts[k], pts[k + 1]
        tx, ty = (b[0] - a[0]) / max(seg[k], 1e-9), (b[1] - a[1]) / max(seg[k], 1e-9)
        nx, ny = -ty, tx
        wob = 2.0 * n2(s, seed * 50, 40, 12) * min(1, s / 15, (L - s) / 15)
        hw = w / 2 * (1 + 0.12 * n2(s, seed * 50, 25, 13))
        if taper0:
            hw *= 0.3 + 0.7 * smooth(0, 24, s)
        if taper1:
            hw *= 0.3 + 0.7 * smooth(0, 24, L - s)
        cx, cy = a[0] + (b[0] - a[0]) * t + nx * wob, a[1] + (b[1] - a[1]) * t + ny * wob
        samples.append([(cx + nx * hw * q, cy + ny * hw * q, z) for q in (-1, -0.55, 0.55, 1)])
    out = []
    for i, (p, q) in enumerate(zip(samples, samples[1:])):
        ramp = "arena" if V.weights(p[1][0], p[1][1]).get("OldGrove", 0) > 0.5 else "dirt"
        centre = P.ramp(ramp, 0.4 if n2(i * 5.0, seed, 30, 14) > 0.35 else 0.9)
        for c, col in ((0, P.ramp(ramp, 0.2)), (1, centre), (2, P.ramp(ramp, 0.2))):
            out.append(([p[c], q[c], q[c + 1], p[c + 1]], col))
    return out


def _plaza(c, r, z, seed):
    vs = []
    for i in range(18):
        a = i / 18 * math.tau
        rr = r * (1 + 0.1 * n2(math.cos(a) * 3, math.sin(a) * 3, 1, seed))
        vs.append((c[0] + math.cos(a) * rr, c[1] + math.sin(a) * rr, z))
    return [(vs, P.ramp("dirt", 0.9))]


def polys(V):
    out = []
    for i, (a, b, w) in enumerate(V.roads):
        free_a, free_b = a not in (V.fork, V.arrival), b not in (V.fork, V.arrival)
        out += _ribbon(V, [a, b], w, ROAD_Z + ROAD_STEP * i, i + 1, free_a, free_b)
    for i, (pts, w) in enumerate(V.trails):
        out += _ribbon(V, pts, w, TRAIL_Z, 20 + i, False, True)
    out += _plaza(V.fork, 24, PLAZA_Z, 1)
    out += _plaza(V.arrival, 16, PLAZA_Z, 2)
    return out


def clip(poly, x0, y0, x1, y1):
    """Sutherland-Hodgman clip of a polygon (list of xyz) to an axis-aligned rect."""
    for axis, lim, keep_less in ((0, x0, False), (0, x1, True), (1, y0, False), (1, y1, True)):
        out = []
        for i, p in enumerate(poly):
            q = poly[i - 1]
            pin = p[axis] <= lim if keep_less else p[axis] >= lim
            qin = q[axis] <= lim if keep_less else q[axis] >= lim
            if pin != qin:
                t = (lim - q[axis]) / (p[axis] - q[axis])
                out.append(tuple(q[k] + (p[k] - q[k]) * t for k in range(3)))
            if pin:
                out.append(p)
        poly = out
        if not poly:
            break
    return poly
