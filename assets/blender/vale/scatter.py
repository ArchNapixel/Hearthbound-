"""Scatter: where every prop instance goes. Nothing here is baked into tiles; place() returns
[(asset, x, y, z, rotZ, scale)] in Blender space and build.py writes it out as vale_scatter.json.

Order: landmark keep-outs -> unique set pieces -> points of interest (~every 150 studs) -> zone trees
(density from Data/Zones, mixed across the noisy transitions) -> border framing -> undergrowth ->
waterline -> VFX markers. Everything keeps clear of roads, trails, water, docks, bridge, arch, arena
and signposts. Gathering nodes are placed at runtime by ValeBuilder (Roblox Random), so they cannot be
avoided here: the Roblox loader skips scatter that lands inside a node's clearing."""
import math
import random

from vale import landmarks
from vale.terrain import EDGE_BAND, HALF, WATER_Y, n2

TREE_MULT = 4.0  # Data/Zones `trees` counts were tuned for greybox; x4 is the art density. Phone knob.
DENSITY = 1.0  # undergrowth multiplier. Phone knob.

RADIUS = {
    "tree_oak": 5, "tree_forest": 5, "tree_pine": 4, "tree_apple": 4.5, "tree_willow": 5, "tree_ancient": 10,
    "tree_dead": 3, "tree_hive": 5, "rock_small": 1.3, "rock_large": 5, "rock_mossy": 3.5, "rock_wet": 2,
    "rock_cliff": 7, "bush_round": 2.5, "bush_flower": 2.5, "log_fallen": 5, "stump": 1.8, "hay_bale": 2.2,
    "fence_ruin": 4.5, "campfire": 2.6, "shrine": 3, "standing_stone": 2, "rune_stone": 2, "ruin_wall": 5.5,
    "ruin_pillar": 3, "windmill": 6, "bones": 2.2,
}
SMALL = {"grass_clump", "grass_grove", "fern", "flower_patch", "mushroom_cluster", "mushroom_glow", "reeds", "lily_pad"}
TREES = {a for a in RADIUS if a.startswith("tree_")}

ZONE_TREES = {
    "MeadowEdge": [("tree_apple", 5), ("tree_oak", 5)],
    "Whisperwood": [("tree_pine", 10), ("tree_forest", 9), ("tree_hive", 1)],
    "Riverbend": [("tree_oak", 10), ("tree_pine", 2)],
    "OldGrove": [("tree_ancient", 10), ("tree_pine", 6), ("tree_dead", 4)],
    "wilds": [("tree_oak", 6), ("tree_pine", 4)],
}
ZONE_SCALE = {"Whisperwood": (1.0, 1.3), "OldGrove": (0.9, 1.3)}
UNDERGROWTH = {  # instances per 10k square studs
    "MeadowEdge": {"grass_clump": 9, "flower_patch": 3.5, "bush_round": 0.7, "bush_flower": 0.6, "rock_small": 0.5,
                   "mushroom_cluster": 0.15, "stump": 0.1},
    "Whisperwood": {"fern": 6, "grass_clump": 1.5, "mushroom_cluster": 0.8, "mushroom_glow": 0.4, "rock_mossy": 0.5,
                    "bush_round": 1.0, "stump": 0.3, "log_fallen": 0.15},
    "Riverbend": {"grass_clump": 6, "flower_patch": 0.8, "bush_round": 0.8, "rock_small": 0.6, "fern": 0.6},
    "OldGrove": {"grass_grove": 4, "fern": 1.0, "rock_mossy": 0.5, "mushroom_glow": 0.15, "bones": 0.08, "standing_stone": 0.06},
    "wilds": {"grass_clump": 3, "bush_round": 0.6, "rock_small": 0.4, "rock_large": 0.15, "flower_patch": 0.5},
}


def _pick(rng, table):
    items = list(table.items()) if isinstance(table, dict) else table
    return rng.choices([a for a, _ in items], [w for _, w in items])[0]


class Scatter:
    def __init__(self, V, seed=7):
        self.V, self.rng, self.out = V, random.Random(seed), []
        self.grid = {}  # 16-stud cells -> [(x, y, r)] of solid items
        self.keep_out = []  # (x, y, r) circles
        self.keep_rect = []  # (x0, y0, x1, y1)

    # --- checks -----------------------------------------------------------------------------------
    def blocked(self, x, y, r, road=6.0, trail=3.0, water=3.0, border=False, solid=True):
        V = self.V
        if not border and V.edge_dist(x, y) < EDGE_BAND + r:
            return True
        if V.road_dist(x, y, False) < road + r or V.road_dist(x, y, True) < trail + r:
            return True
        if water is not None and V.water_dist(x, y) < water + r:
            return True
        for cx, cy, cr in self.keep_out:
            if (x - cx) ** 2 + (y - cy) ** 2 < (cr + r) ** 2:
                return True
        for x0, y0, x1, y1 in self.keep_rect:
            if x0 - r < x < x1 + r and y0 - r < y < y1 + r:
                return True
        gi, gj = int(x // 16), int(y // 16)
        for i in range(gi - 1, gi + 2):
            for j in range(gj - 1, gj + 2):
                for ox, oy, orr in self.grid.get((i, j), ()):
                    lim = (orr + r) * 0.85 if solid else orr * 0.7 + r * 0.3
                    if (x - ox) ** 2 + (y - oy) ** 2 < lim * lim:
                        return True
        return False

    def put(self, asset, x, y, rot=None, scale=None, z=None, sink=0.2, check=None):
        """Place one instance. check = blocked() kwargs, or None to place unconditionally."""
        small = asset in SMALL or asset.startswith("marker_")
        r = RADIUS.get(asset, 1.0) * (scale or 1)
        if check is not None and self.blocked(x, y, r, solid=not small, **check):
            return False
        rng = self.rng
        rot = rng.uniform(0, math.tau) if rot is None else rot
        scale = rng.uniform(0.8, 1.3) if scale is None else scale
        z = self.V.height(x, y) - sink if z is None else z
        self.out.append((asset, x, y, z, rot, scale))
        if not small:
            self.grid.setdefault((int(x // 16), int(y // 16)), []).append((x, y, r))
        return True

    def near(self, x, y, spread, n=12):
        for _ in range(n):
            a, d = self.rng.uniform(0, math.tau), self.rng.uniform(0, spread)
            yield x + math.cos(a) * d, y + math.sin(a) * d

    def cluster(self, asset, x, y, count, spread, check, **kw):
        placed = 0
        for px, py in self.near(x, y, spread, count * 6):
            if placed >= count:
                break
            placed += self.put(asset, px, py, check=check, **kw)
        return placed


# --- set pieces and points of interest -------------------------------------------------------------
LOOSE = {"road": 4.0, "trail": 2.0, "water": 2.0}


def poi_hay(s, x, y):
    s.cluster("hay_bale", x, y, s.rng.randint(2, 4), 7, LOOSE)
    s.cluster("flower_patch", x, y, 2, 9, LOOSE)


def poi_fence(s, x, y):
    a = s.rng.uniform(0, math.pi)
    for k in range(-2, 3):
        if s.rng.random() < 0.8:  # gaps where the fence fell
            s.put("fence_ruin", x + math.cos(a) * k * 8.2, y + math.sin(a) * k * 8.2, rot=a + s.rng.uniform(-0.08, 0.08), scale=1, check=LOOSE)
    s.cluster("grass_clump", x, y, 5, 12, LOOSE)


def poi_campfire(s, x, y):
    if s.put("campfire", x, y, scale=1, check=LOOSE):
        for k in range(2):
            a = s.rng.uniform(0, math.tau)
            s.put("log_fallen", x + math.cos(a) * 5, y + math.sin(a) * 5, rot=a + math.pi / 2, scale=0.5, check=LOOSE)
        s.cluster("stump", x, y, 1, 6, LOOSE)


def poi_flowers(s, x, y):
    s.cluster("flower_patch", x, y, 6, 10, LOOSE)
    s.cluster("bush_flower", x, y, 2, 10, LOOSE)
    s.put("marker_butterfly", x, y, z=s.V.height(x, y) + 3, scale=1)


def poi_big_apple(s, x, y):
    if s.put("tree_apple", x, y, scale=1.4, check=LOOSE):
        s.cluster("flower_patch", x, y, 3, 9, LOOSE)
        s.cluster("hay_bale", x, y, 1, 9, LOOSE)


def poi_log(s, x, y):
    if s.put("log_fallen", x, y, check=LOOSE):
        s.cluster("mushroom_cluster", x, y, 2, 5, LOOSE)
        s.cluster("fern", x, y, 4, 7, LOOSE)


def poi_mushroom_ring(s, x, y, r=6.0):
    if s.blocked(x, y, r + 2, **LOOSE):
        return
    for k in range(9):
        a = k / 9 * math.tau
        s.put("mushroom_glow", x + math.cos(a) * r, y + math.sin(a) * r, scale=s.rng.uniform(0.8, 1.1))
    s.keep_out.append((x, y, r - 1))


def poi_boulders(s, x, y):
    s.cluster("rock_mossy", x, y, 3, 8, LOOSE)
    s.cluster("fern", x, y, 4, 9, LOOSE)


def poi_hive(s, x, y):
    if s.put("tree_hive", x, y, scale=1.15, check=LOOSE):
        s.cluster("fern", x, y, 3, 8, LOOSE)


def poi_rocks(s, x, y):
    s.cluster("rock_large", x, y, 1, 3, LOOSE)
    s.cluster("rock_small", x, y, 3, 8, LOOSE)
    s.cluster("bush_round", x, y, 1, 8, LOOSE)


def poi_stones(s, x, y):
    a0 = s.rng.uniform(0, math.tau)
    for k in range(s.rng.randint(3, 5)):
        a = a0 + k * 0.55
        s.put("rune_stone" if k % 2 else "standing_stone", x + math.cos(a) * 9, y + math.sin(a) * 9,
              rot=a + math.pi / 2, scale=s.rng.uniform(0.9, 1.2), check=LOOSE)


def poi_ruin(s, x, y):
    a = s.rng.uniform(0, math.tau)
    s.put("ruin_wall", x, y, rot=a, check=LOOSE)
    s.put("ruin_wall", x + math.cos(a + 1.4) * 10, y + math.sin(a + 1.4) * 10, rot=a + 1.5, scale=0.8, check=LOOSE)
    s.cluster("ruin_pillar", x, y, 2, 12, LOOSE)
    s.cluster("rock_mossy", x, y, 1, 10, LOOSE)


def poi_dead(s, x, y):
    s.cluster("tree_dead", x, y, 3, 10, LOOSE)
    s.cluster("bones", x, y, 1, 6, LOOSE)


def poi_mist(s, x, y):
    s.put("marker_mist", x, y, z=s.V.height(x, y), scale=1)
    s.keep_out.append((x, y, 18))  # an open clearing for fog to pool in


def poi_ancient(s, x, y):
    if s.put("tree_ancient", x, y, scale=1.25, check=LOOSE):
        s.cluster("rock_mossy", x, y, 2, 14, LOOSE)


POIS = {
    "MeadowEdge": [(poi_hay, 3), (poi_fence, 2), (poi_campfire, 1), (poi_flowers, 4), (poi_big_apple, 2)],
    "Whisperwood": [(poi_log, 3), (poi_mushroom_ring, 2), (poi_boulders, 2), (poi_hive, 2)],
    "Riverbend": [(poi_campfire, 1), (poi_rocks, 2), (poi_flowers, 1), (poi_log, 1)],
    "OldGrove": [(poi_stones, 3), (poi_ruin, 3), (poi_dead, 2), (poi_mist, 2), (poi_ancient, 1)],
}


def set_pieces(s):
    V, rng = s.V, s.rng
    # Whisperwood: the forgotten shrine at the end of its winding trail, with a ring of glowing mushrooms
    sx, sy = V.shrine
    s.put("shrine", sx, sy, rot=rng.uniform(0, math.tau), scale=1.2, check=None)
    for k in range(7):
        a = k / 7 * math.tau
        s.put("mushroom_glow", sx + math.cos(a) * 6, sy + math.sin(a) * 6, scale=0.9)
    s.keep_out.append((sx, sy, 9))
    poi_mushroom_ring(s, *V.ring_clearing, r=8)
    # Riverbend: camp on the far bank, at the end of the bridge trail
    poi_campfire(s, *V.river_camp)
    # Meadow Edge: an old farm corner (fence ruin + hay) west of the arrival road
    cx, cy, hx, hy = V.zones["MeadowEdge"]
    fx, fy = cx - hx * 0.4, cy - hy * 0.15
    for k in range(5):
        s.put("fence_ruin", fx + k * 8.2, fy, rot=rng.uniform(-0.06, 0.06), scale=1, check=LOOSE)
    for k in range(3):
        s.put("fence_ruin", fx - 4, fy + 4 + k * 8.2, rot=math.pi / 2 + rng.uniform(-0.06, 0.06), scale=1, check=LOOSE)
    s.cluster("hay_bale", fx + 14, fy + 12, 4, 7, LOOSE)
    # Meadow Edge: windmill on the east wild hills, a silhouette above the meadow
    wx, wy = cx + hx + 110, cy + hy * 0.1
    s.put("windmill", wx, wy, rot=-0.5, scale=1.5, sink=0.8, check=None)
    # Old Grove: an elder tree where the north road ends
    for a, b, _ in V.roads:
        e = b if a == V.fork else a
        if V.zone_at(*e) == "OldGrove":
            s.put("tree_ancient", e[0] + 34, e[1] + 16, scale=1.5, check={"road": 2.0, "trail": 1.0, "water": 2.0})
    # Riverbend: rocks where the river springs (north end) and a reedy marsh where it ends (south)
    r = V.river
    for k in range(5):
        s.put(rng.choice(["rock_large", "rock_mossy"]), r["x"] + rng.uniform(-22, 22), r["y1"] + rng.uniform(4, 14), check={"road": 4, "trail": 2, "water": 0})
    for k in range(14):
        s.put("reeds", r["x"] + rng.uniform(-22, 22), r["y0"] + rng.uniform(-2, 16), check={"road": 2, "trail": 1, "water": None})


def pois(s):
    V, rng = s.V, s.rng
    for zid, choices in POIS.items():
        cx, cy, hx, hy = V.zones[zid]
        x = cx - hx + 75
        while x < cx + hx:
            y = cy - hy + 75
            while y < cy + hy:
                best = None
                for _ in range(25):
                    px, py = x + rng.uniform(-60, 60), y + rng.uniform(-60, 60)
                    if V.zone_at(px, py) != zid or s.blocked(px, py, 10, **LOOSE):
                        continue
                    rd = V.road_dist(px, py)
                    score = 1.0 if 12 < rd < 39 else 0.0  # a little off a road or trail: seen while walking
                    if best is None or score > best[0]:
                        best = (score, px, py)
                if best:
                    _pick(rng, choices)(s, best[1], best[2])
                y += 150
            x += 150


# --- trees, border, undergrowth, waterline, markers ------------------------------------------------
def trees(s):
    V, rng = s.V, s.rng
    for zid, (cx, cy, hx, hy) in V.zones.items():
        want = int(V.zone_data[zid]["trees"] * TREE_MULT)
        placed = 0
        for _ in range(want * 15):
            if placed >= want:
                break
            # sample past the zone edge and keep with the zone's blend weight: density fades out
            # across the transition instead of stopping on a line
            x, y = rng.uniform(cx - hx - 150, cx + hx + 150), rng.uniform(cy - hy - 150, cy + hy + 150)
            if rng.random() > 0.25 + 0.75 * max(0.0, n2(x, y, 110, 40) + 0.35):  # groves and clearings
                continue
            w = V.weights(x, y)
            sd = V.zone_sd(zid, x, y)
            if rng.random() < w.get(zid, 0):
                src = _pick(rng, [(k, a) for k, a in w.items() if a > 0])
            elif sd > 0 and rng.random() < 0.12 * (1 - sd / 150):  # a few outliers fray the edge
                src = zid
            else:
                continue
            asset = _pick(rng, ZONE_TREES[src])
            lo, hi = ZONE_SCALE.get(src, (0.8, 1.3))
            placed += s.put(asset, x, y, scale=rng.uniform(lo, hi), sink=0.4, check={"road": 10, "trail": 3, "water": 6})
    # the wild hills beside Meadow Edge (outside every zone)
    placed = 0
    for _ in range(1500):
        if placed >= 70:
            break
        x, y = rng.uniform(-HALF, HALF), rng.uniform(-HALF, HALF)
        if V.zone_at(x, y) is None and V.edge_dist(x, y) > 0 and rng.random() < 0.3 + 0.7 * max(0.0, n2(x, y, 90, 42) + 0.3):
            placed += s.put(_pick(rng, ZONE_TREES["wilds"]), x, y, scale=rng.uniform(1.0, 1.4), sink=0.6,
                            check={"road": 10, "trail": 3, "water": 6})
    # willows leaning over the river (their +X faces the water)
    r = V.river
    for _ in range(40):
        y = rng.uniform(r["y0"] + 10, r["y1"] - 10)
        side = rng.choice((-1, 1))
        x = V.river_cx(y) + side * (r["w"] / 2 + rng.uniform(3, 9))
        s.put("tree_willow", x, y, rot=(math.pi if side > 0 else 0.0) + rng.uniform(-0.4, 0.4), sink=0.4,
              check={"road": 8, "trail": 3, "water": None})
    # dead trees at the black lake's edge
    (lx, ly), lr = V.lake
    for k in range(14):
        a = k / 14 * math.tau + rng.uniform(-0.15, 0.15)
        d = lr + rng.uniform(6, 16)
        s.put("tree_dead", lx + math.cos(a) * d, ly + math.sin(a) * d, sink=0.4, check={"road": 6, "trail": 3, "water": 1})


def border(s):
    """Taller trees and crags along (mostly just outside) the map edge: a valley, not a cut-off square."""
    V, rng = s.V, s.rng
    E = HALF
    for side in range(4):
        t = -E - 120
        while t < E + 120:
            for _ in range(2):
                depth = rng.uniform(-8, 110)  # studs outside the edge
                x, y = [(t, E + depth), (E + depth, t), (t, -E - depth), (-E - depth, t)][side]
                if depth > 45 and rng.random() < 0.25:
                    s.put("rock_cliff", x, y, scale=rng.uniform(1.0, 1.8), sink=2.0, check={"road": 0, "trail": 0, "water": None, "border": True})
                elif rng.random() < 0.75:  # trees take the mood of the zone they frame
                    grove = V.zone_at(min(max(x, -E), E), min(max(y, -E), E)) == "OldGrove"
                    asset = rng.choice(["tree_pine", "tree_pine", "tree_dead"] if grove else ["tree_pine", "tree_pine", "tree_forest", "tree_oak"])
                    s.put(asset, x, y, scale=rng.uniform(1.2, 1.6), sink=0.8, check={"road": 6, "trail": 2, "water": None, "border": True})
            t += 11


def undergrowth(s):
    V, rng = s.V, s.rng
    for zid, (cx, cy, hx, hy) in list(V.zones.items()) + [("wilds", (0, 0, HALF, HALF))]:
        table = UNDERGROWTH[zid]
        area = 4 * hx * hy
        if zid == "wilds":  # the map minus the zones
            area -= sum(4 * zhx * zhy for _, _, zhx, zhy in V.zones.values())
        n = int(sum(table.values()) * area / 10000 * DENSITY)
        placed = 0
        for _ in range(n * 6):
            if placed >= n:
                break
            x, y = rng.uniform(cx - hx, cx + hx), rng.uniform(cy - hy, cy + hy)
            if (zid == "wilds") != (V.zone_at(x, y) is None):
                continue
            if rng.random() > 0.35 + 0.65 * max(0.0, n2(x, y, 45, 41) + 0.4):  # patchy, not uniform
                continue
            w = V.weights(x, y)
            src = _pick(rng, [(k, a) for k, a in w.items() if a > 0])
            asset = _pick(rng, UNDERGROWTH[src])
            small = asset in SMALL
            placed += s.put(asset, x, y, sink=0.05 if small else 0.3,
                            check={"road": 1.5 if small else 5, "trail": 0.5 if small else 2, "water": 1.0})


def waterline(s):
    V, rng = s.V, s.rng
    r = V.river
    y = r["y0"] + 6
    while y < r["y1"] - 6:
        for side in (-1, 1):
            edge = V.river_cx(y) + side * r["w"] / 2
            if rng.random() < 0.5:
                s.put("reeds", edge - side * rng.uniform(1, 3.5), y + rng.uniform(-2, 2), check={"road": 2, "trail": 1, "water": None})
            if rng.random() < 0.12:
                s.put("rock_wet", edge - side * rng.uniform(2, 7), y, sink=0.6, check={"road": 2, "trail": 1, "water": None})
            if rng.random() < 0.09:
                s.put("lily_pad", edge - side * rng.uniform(6, 14), y, z=WATER_Y + 0.02, check={"road": 2, "trail": 1, "water": None})
        y += 6
    (lx, ly), lr = V.lake
    for k in range(20):
        a = rng.uniform(0, math.tau)
        d = lr + rng.uniform(-6, -1)
        s.put("reeds" if k % 3 else "rock_wet", lx + math.cos(a) * d, ly + math.sin(a) * d, check={"road": 2, "trail": 1, "water": None})


def markers(s):
    """Future VFX anchors: butterflies over Meadow flowers, mist in Whisperwood / Old Grove clearings."""
    V, rng = s.V, s.rng
    flowers = [p for p in s.out if p[0] == "flower_patch" and V.zone_at(p[1], p[2]) == "MeadowEdge"]
    for p in rng.sample(flowers, min(20, len(flowers))):
        s.put("marker_butterfly", p[1], p[2], z=p[3] + 3, scale=1)
    for zid in ("Whisperwood", "OldGrove"):
        cx, cy, hx, hy = V.zones[zid]
        for _ in range(60):
            x, y = rng.uniform(cx - hx + 40, cx + hx - 40), rng.uniform(cy - hy + 40, cy + hy - 40)
            if not s.blocked(x, y, 16, **LOOSE):
                s.put("marker_mist", x, y, z=V.height(x, y), scale=1)


def place(V):
    s = Scatter(V)
    (ax, ay), ar = V.arena
    s.keep_out += [(ax, ay, ar + 14), (V.gate[0], V.gate[1], 28), (V.arrival[0], V.arrival[1], 22), (V.fork[0], V.fork[1], 30)]
    s.keep_out += [(x, y, 6) for (x, y), _ in V.signs]
    for asset, x, y, rot in landmarks.placements(V):
        if asset == "Vale_Dock":
            s.keep_out.append((x + math.cos(rot) * 6, y + math.sin(rot) * 6, 15))
    bx, by = V.bridge
    half = V.river["w"] / 2 + 18
    s.keep_rect.append((bx - half, by - 18, bx + half, by + 18))
    set_pieces(s)
    pois(s)
    trees(s)
    border(s)
    undergrowth(s)
    waterline(s)
    markers(s)
    return s.out
