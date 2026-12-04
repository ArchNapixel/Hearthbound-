"""Shared Vale geometry in Blender space (X east, Y north, studs), built from the layout JSON only.
height(x, y) is the single ground function: tiles, borders, water banks and scatter all sample it,
so neighbouring tiles share exact heights on their seams.

Walkable rule: flat 0 inside zones, roads and node areas. Raised ground only in the outer EDGE_BAND,
outside the map square (border skirt) and in the non-zone wilds beside Meadow Edge."""
import math

from mathutils import Vector, noise

import layout as L

HALF = 1000  # map half size
TILE, TILES = 250, 8
EDGE_BAND = 25  # last studs inside the map that rise to EDGE_H (nodes stay >= 25 from zone edges)
EDGE_H = 4.0
SKIRT = 200  # border skirt depth outside the map
BLEND = 50  # zone transition width
WATER_Y = -2.0  # water surface (low enough for the bridge arch to show)
RIVER_DEPTH, LAKE_DEPTH = 6.0, 7.0


def clamp01(t):
    return 0.0 if t < 0 else 1.0 if t > 1 else t


def smooth(e0, e1, x):
    t = clamp01((x - e0) / (e1 - e0))
    return t * t * (3 - 2 * t)


def n2(x, y, scale, seed=0):
    """Smooth noise, roughly -1..1."""
    return noise.noise(Vector((x / scale + seed * 31.7, y / scale - seed * 17.3, seed * 7.1)))


def seg_dist(px, py, ax, ay, bx, by):
    """(distance to segment a-b, t along it)."""
    dx, dy = bx - ax, by - ay
    t = clamp01(((px - ax) * dx + (py - ay) * dy) / max(dx * dx + dy * dy, 1e-9))
    return math.hypot(px - ax - dx * t, py - ay - dy * t), t


class Vale:
    def __init__(self, data):
        v = data["vale"]
        self.data = data
        p = lambda w: L.to_bl(data, w)[:2]  # noqa: E731
        ox, _, oz = v["origin"]
        self.zones = {}
        for zid, z in v["zones"].items():
            cx, cy = p(z["center"])
            self.zones[zid] = (cx, cy, z["size"][0] / 2, z["size"][1] / 2)
        self.zone_data = data["zones_by_id"]
        self.roads = [(p(r["a"]), p(r["b"]), r["w"]) for r in v["roads"]]
        ends = [e for a, b, _ in self.roads for e in (a, b)]
        self.fork = max(ends, key=ends.count)  # the shared road junction
        rv = v["river"]
        ya, yb = sorted((-(rv["zFrom"] - oz), -(rv["zTo"] - oz)))
        self.river = {"x": rv["x"] - ox, "y0": ya, "y1": yb, "w": rv["width"]}
        self.bridge = p(v["bridge"])
        self.bridge_gap = v["bridgeGap"]
        self.docks = [p(f) for f in v["fishingSpots"]]
        self.lake = (p(v["lake"]["center"]), v["lake"]["radius"])
        self.arena = (p(v["bossArena"]["center"]), v["bossArena"]["radius"])
        self.arrival = p(v["arrival"])
        self.gate = p(v["arrivalGate"])
        self.signs = [(p(s["pos"]), s.get("text") or s.get("zone")) for s in v["signposts"]]
        self.trails = []  # winding decorative paths, filled in by roads.trails()

    # --- zones -------------------------------------------------------------------------------------
    def zone_sd(self, zid, x, y):
        """Signed distance to a zone rect (negative inside)."""
        cx, cy, hx, hy = self.zones[zid]
        dx, dy = abs(x - cx) - hx, abs(y - cy) - hy
        return math.hypot(max(dx, 0), max(dy, 0)) + min(max(dx, dy), 0)

    def zone_at(self, x, y):
        for zid in self.zones:
            if self.zone_sd(zid, x, y) <= 0:
                return zid
        return None

    def weights(self, x, y):
        """Zone blend weights with noisy 50-stud transitions; leftover weight is 'wilds'."""
        jitter = 30 * n2(x, y, 130, 1) + 8 * n2(x, y, 35, 9)  # meandering, never ruler-straight
        w = {zid: smooth(BLEND / 2, -BLEND / 2, self.zone_sd(zid, x, y) + jitter) for zid in self.zones}
        tot = sum(w.values())
        if tot > 1:
            w = {k: a / tot for k, a in w.items()}
        w["wilds"] = max(0.0, 1 - min(tot, 1))
        return w

    # --- distances (studs; negative = inside) ---------------------------------------------------
    ROAD_FAR = 40  # road_dist answers "40" for anything farther than that (callers test smaller margins)

    def _seg_grid(self):
        """Spatial hash (50-stud cells) of road and trail segments, built once after trails are set."""
        if getattr(self, "_grid_for", None) is not self.trails:
            grid = {}
            segs = [(a, b, w, False) for a, b, w in self.roads]
            segs += [(a, b, w, True) for pts, w in self.trails for a, b in zip(pts, pts[1:])]
            for s in segs:
                (ax, ay), (bx, by), w, _ = s
                m = w / 2 + self.ROAD_FAR
                for i in range(int((min(ax, bx) - m) // 50), int((max(ax, bx) + m) // 50) + 1):
                    for j in range(int((min(ay, by) - m) // 50), int((max(ay, by) + m) // 50) + 1):
                        grid.setdefault((i, j), []).append(s)
            self._grid, self._grid_for = grid, self.trails
        return self._grid

    def road_dist(self, x, y, trails=True):
        """Distance to the nearest road edge (and trail edge when trails=True), capped at ROAD_FAR."""
        d = self.ROAD_FAR
        for (ax, ay), (bx, by), w, is_trail in self._seg_grid().get((int(x // 50), int(y // 50)), ()):
            if trails or not is_trail:
                d = min(d, seg_dist(x, y, ax, ay, bx, by)[0] - w / 2)
        return d

    def river_cx(self, y):
        # gentle meander; the visible waterline stays within ~4 studs of the straight water volume
        return self.river["x"] + 3 * n2(0, y, 140, 2) + 1.5 * n2(0, y, 45, 3)

    def river_dist(self, x, y):
        """Distance from the river's water edge. The river is a capsule inside its water volume box."""
        r = self.river
        hw = r["w"] / 2 + 3 * n2(x, y, 60, 15)  # uneven banks
        yy = min(max(y, r["y0"] + r["w"] / 2), r["y1"] - r["w"] / 2)
        return math.hypot(x - self.river_cx(yy), y - yy) - hw

    def lake_dist(self, x, y):
        (cx, cy), r = self.lake
        a = math.atan2(y - cy, x - cx)
        return math.hypot(x - cx, y - cy) - r - 5 * n2(math.cos(a) * 40, math.sin(a) * 40, 30, 4)

    def water_dist(self, x, y):
        return min(self.river_dist(x, y), self.lake_dist(x, y))

    def edge_dist(self, x, y):
        """Distance to the map edge, positive inside."""
        return HALF - max(abs(x), abs(y))

    def check_walkable(self, step=10):
        """The hard constraint: ground is exactly y = 0 wherever pawns walk (zones away from the
        edge band and water banks, and every road). Raises with the first bad point."""
        pts = []
        for cx, cy, hx, hy in self.zones.values():
            x = cx - hx + EDGE_BAND
            while x <= cx + hx - EDGE_BAND:
                y = cy - hy + EDGE_BAND
                while y <= cy + hy - EDGE_BAND:
                    if self.water_dist(x, y) > 5 and self.edge_dist(x, y) >= EDGE_BAND:
                        pts.append((x, y))
                    y += step
                x += step
        for (ax, ay), (bx, by), w in self.roads:
            n = int(math.dist((ax, ay), (bx, by)) / step)
            pts += [(ax + (bx - ax) * i / n, ay + (by - ay) * i / n) for i in range(n + 1)]
        for x, y in pts:
            h = self.height(x, y)
            if abs(h) > 1e-6:
                raise AssertionError("walkable ground at (%.1f, %.1f) is %.3f, not 0" % (x, y, h))
        return len(pts)

    # --- height --------------------------------------------------------------------------------
    def height(self, x, y):
        e = self.edge_dist(x, y)
        if e < 0:  # border skirt: valley walls, continuous with EDGE_H on the map edge
            d = -e
            cliff = 18 * smooth(50, 58, d + 45 * n2(x, y, 110, 6))
            return EDGE_H + 24 * smooth(0, 45 + 25 * n2(x, y, 70, 11), d) + 70 * smooth(30, 170, d) * (0.55 + 0.45 * n2(x, y, 160, 5)) + cliff
        h = 0.0
        out = min(self.zone_sd(z, x, y) for z in self.zones)
        if out > 0:  # wilds beside Meadow Edge: rolling non-walkable hills
            h += 34 * smooth(15, 110, out - 18 * (n2(x, y, 90, 8) + 1)) * (0.55 + 0.45 * n2(x, y, 140, 3))
        dr = self.river_dist(x, y) + 1.5 * n2(x, y, 25, 7)
        if dr < 3:
            h -= RIVER_DEPTH * smooth(3, -12, dr)
        dl = self.lake_dist(x, y)
        if dl < 3:
            h -= LAKE_DEPTH * smooth(3, -16, dl)
        t = smooth(0, EDGE_BAND * (0.75 + 0.25 * n2(x, y, 60, 10)), e)  # h(edge) stays EDGE_H exactly
        return EDGE_H * (1 - t) + h * t
