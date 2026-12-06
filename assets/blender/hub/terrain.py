"""Emberhollow geometry in Blender space (X east, Y north, studs) from hub_layout.json only.
Hub origin is (0, 0, 0): Roblox (x, y, z) -> Blender (x, -z, y).

height(x, y) is the one ground function. Walkable rule: exactly 0 inside the map except the outer
EDGE_BAND, which rises to EDGE_H to meet the hills outside (SKIRT deep)."""
import math

from vale.terrain import n2, seg_dist, smooth

EDGE_BAND = 20
EDGE_H = 3.0
SKIRT = 160
TX, TZ = 4, 5  # tiles across (x) and down (Roblox z)
DIRS = {"North": (0, 1), "South": (0, -1), "East": (1, 0), "West": (-1, 0)}


def xy(p):
    return p[0], -p[2]


# Town lanes (Roblox x, z pairs). Art only: flat cobble streets for the backdrop town to face. They join the
# layout's roads, so ground, lamp posts, clearance and the walkable check treat them as roads. Gameplay
# (anchors, plots, the real roads) is untouched.
LANE_W = 14
LANES = [((-290, -110), (290, -110)), ((-290, -175), (-24, -175)), ((24, -175), (290, -175)),
         ((-110, -175), (-110, -10)), ((110, -175), (110, -10)),
         ((-255, -175), (-255, 440)), ((255, -175), (255, 440)), ((-255, 440), (255, 440))]


class Hub:
    def __init__(self, data):
        H = self.H = data["hub"]
        W, D = H["size"]
        cz = 150  # greybox ground centre (Roblox z), see HubBuilder
        self.x0, self.x1, self.y0, self.y1 = -W / 2, W / 2, -cz - D / 2, -cz + D / 2
        # roads as Greybox.strip lays them: each end extends by w / 2
        self.roads = []
        for r in H["roads"]:
            (ax, ay), (bx, by), w = xy(r["a"]), xy(r["b"]), r["w"]
            L = math.hypot(bx - ax, by - ay)
            ux, uy = (bx - ax) / L, (by - ay) / L
            self.roads.append(((ax - ux * w / 2, ay - uy * w / 2), (bx + ux * w / 2, by + uy * w / 2), w))
        for (ax, az), (bx, bz) in LANES:
            self.roads.append((xy((ax, 0, az)), xy((bx, 0, bz)), LANE_W))
        self.square = (*xy(H["square"]["center"]), H["square"]["size"][0] / 2, H["square"]["size"][1] / 2)
        s = H["plotSize"] / 2
        self.lots = [(*xy(p["center"]), s, DIRS[p["facing"]]) for p in H["plots"]]
        self.spawn = xy(H["spawn"])
        self.fountain = (xy(H["fountain"]["center"]), H["fountain"]["radius"])

    def edge_dist(self, x, y):
        """Distance inside the map edge (negative outside)."""
        return min(x - self.x0, self.x1 - x, y - self.y0, self.y1 - y)

    def out_dist(self, x, y):
        dx = max(self.x0 - x, 0, x - self.x1)
        dy = max(self.y0 - y, 0, y - self.y1)
        return math.hypot(dx, dy)

    def road_dist(self, x, y):
        """Distance outside the nearest road or the square (negative inside)."""
        d = min(seg_dist(x, y, *a, *b)[0] - w / 2 for a, b, w in self.roads)
        cx, cy, hx, hy = self.square
        return min(d, max(abs(x - cx) - hx, abs(y - cy) - hy))

    def in_lot(self, x, y, pad=0):
        return any(abs(x - cx) <= s + pad and abs(y - cy) <= s + pad for cx, cy, s, _ in self.lots)

    def height(self, x, y):
        e = self.edge_dist(x, y)
        if e >= EDGE_BAND:
            return 0.0
        if e >= 0:
            return EDGE_H * smooth(EDGE_BAND, 0, e)
        d = self.out_dist(x, y)
        return EDGE_H + 22 * smooth(0, 50 + 20 * n2(x, y, 60, 41), d) + 46 * smooth(30, SKIRT, d) * (0.55 + 0.45 * n2(x, y, 140, 42))

    def check_walkable(self, step=5):
        """Ground is exactly 0 on every road, the square, the plot lots and the spawn pad."""
        pts = []
        for (ax, ay), (bx, by), w in self.roads:
            n = max(1, int(math.dist((ax, ay), (bx, by)) / step))
            for i in range(n + 1):
                for q in (-0.5, 0, 0.5):
                    t = i / n
                    L = math.dist((ax, ay), (bx, by))
                    nx, ny = -(by - ay) / L, (bx - ax) / L
                    pts.append((ax + (bx - ax) * t + nx * w * q, ay + (by - ay) * t + ny * w * q))
        cx, cy, hx, hy = self.square
        rects = [(cx, cy, hx, hy), (*self.spawn, 6, 6)] + [(lx, ly, s, s) for lx, ly, s, _ in self.lots]
        for rx, ry, hx, hy in rects:
            pts += [(rx + i, ry + j) for i in range(-int(hx), int(hx) + 1, step) for j in range(-int(hy), int(hy) + 1, step)]
        for x, y in pts:
            h = self.height(x, y)
            if abs(h) > 1e-6:
                raise AssertionError("hub walkable ground at (%.1f, %.1f) is %.3f, not 0" % (x, y, h))
        return len(pts)
