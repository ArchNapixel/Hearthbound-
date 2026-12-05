"""Emberhollow scatter: every prop, backdrop house and VFX marker. place() returns
[(asset, x, y, z, rotZ, scale)] in Blender space; build.py writes it into HubArt.json.

Order: set dressing placed by hand from the layout (square, roads, market, buildings, tavern street)
-> backdrop houses with their gardens -> trees -> undergrowth -> VFX markers.
Clearance (HUB_DESIGN.md 5): random scatter keeps 8 studs off every path, the square, doorways, plot
interiors, the spawn pad, landmarks and signs. Set dressing is placed on purpose (lamp posts at road
edges, benches in the square, bunting overhead) and only has to keep doorways and the spawn clear."""
import math
import random

from hub.landmarks import facing_rot, placements
from hub.terrain import DIRS, EDGE_BAND, xy
from vale.terrain import seg_dist

CLEAR = 8  # studs off paths, doorways, lots, spawn
TREES = 130  # tree budget on the edges. Phone knob.
UNDERGROWTH = 1.0  # bushes / flowers / grass multiplier. Phone knob.
HOUSE_R = 17  # backdrop house footprint radius
HOUSE_CHIMNEY = {"Hub_House_A": (6, 5, 31.4), "Hub_House_B": (-10, 0, 17.6), "Hub_House_C": (8, 2, 29)}


def local(px, py, rot, lx, ly):
    c, s = math.cos(rot), math.sin(rot)
    return px + lx * c - ly * s, py + lx * s + ly * c


class Scatter:
    def __init__(self, H, seed=11):
        self.H, self.rng, self.out = H, random.Random(seed), []
        self.solid = []  # (x, y, r) placed things that other scatter must avoid
        self.rects = []  # keep-out rects (x0, y0, x1, y1): buildings, doorways, landmarks, signs, market
        L = H.H
        for b in L["buildings"]:  # footprint (+ canopy) and a doorway corridor out to the road
            cx, cy = xy(b["center"])
            fx, fy = DIRS[b["facing"]]
            w, _, d = b["size"]
            hx, hy = (d / 2, w / 2) if fx else (w / 2, d / 2)
            self.rect(cx - hx - 4, cy - hy - 4, cx + hx + 4, cy + hy + 4)
            front = (cx + fx * d / 2, cy + fy * d / 2)
            far = (front[0] + fx * 30, front[1] + fy * 30)
            self.rect(min(front[0], far[0]) - (8 if fx == 0 else 0), min(front[1], far[1]) - (8 if fy == 0 else 0),
                      max(front[0], far[0]) + (8 if fx == 0 else 0), max(front[1], far[1]) + (8 if fy == 0 else 0))
            sign = (cx + fx * (min(w, d) / 2 + 8), cy + fy * (min(w, d) / 2 + 8) - 10)
            self.rect(sign[0] - 6, sign[1] - 6, sign[0] + 6, sign[1] + 6)
        wx, wy = xy(L["waygate"]["center"])
        sx, sy = xy(L["spectator"]["center"])
        self.rect(wx - 45, wy - 12, sx + 45, sy + L["spectator"]["size"][2] / 2 + 6)  # gate, terrace, steps
        self.rect(wx + 14, wy - 22, wx + 26, wy - 10)  # "Thornwood Vale" sign
        mx, my = xy(L["menuBoard"])
        self.rect(mx - 10, my - 6, mx + 10, my + 6)
        ms = L["marketStalls"]
        self.market = xy(ms["center"])
        self.rect(self.market[0] - 45, self.market[1] - 35, self.market[0] + 45, self.market[1] + 35)
        self.rect(self.market[0] + 44, self.market[1] - 6, self.market[0] + 56, self.market[1] + 6)  # "Market" sign
        spx, spy = H.spawn
        self.rect(spx - 6 - CLEAR, spy - 6 - CLEAR, spx + 6 + CLEAR, spy + 6 + CLEAR)

    def rect(self, x0, y0, x1, y1):
        self.rects.append((x0, y0, x1, y1))

    def free(self, x, y, r, clear=CLEAR):
        H = self.H
        if H.road_dist(x, y) < r + clear or H.in_lot(x, y, r + clear * 0.5):
            return False
        if H.edge_dist(x, y) < r + 2:
            return False
        if any(x0 - r <= x <= x1 + r and y0 - r <= y <= y1 + r for x0, y0, x1, y1 in self.rects):
            return False
        return all(math.hypot(x - a, y - b) >= r + rr for a, b, rr in self.solid)

    def put(self, asset, x, y, rot=0.0, scale=1.0, z=None, r=0.0):
        self.out.append((asset, x, y, self.H.height(x, y) if z is None else z, rot % math.tau, scale))
        if r:
            self.solid.append((x, y, r))


# --- set dressing ---------------------------------------------------------------------------------

def lamps(s):
    """Lamp posts along the roads about every 40 studs, lantern arm over the road. Skips the square,
    plot lots, junctions, signs and doorways."""
    H = s.H
    for (ax, ay), (bx, by), w in H.roads:
        L = math.dist((ax, ay), (bx, by))
        ux, uy = (bx - ax) / L, (by - ay) / L
        n = int(L // 40)
        for i in range(n + 1):
            t = (i + 0.5) * L / (n + 1)
            for side in (-1, 1):
                nx, ny = -uy * side, ux * side
                off = w / 2 + 2.0
                x, y = ax + ux * t + nx * off, ay + uy * t + ny * off
                cx, cy, hx, hy = H.square
                if abs(x - cx) < hx + 3 and abs(y - cy) < hy + 3:
                    continue
                if H.in_lot(x, y, 1) or H.road_dist(x, y) < 1.0 or not s.free(x, y, 1, clear=0):
                    continue
                if any(math.hypot(x - a, y - b) < 20 for a, b, _ in s.solid):
                    continue
                s.put("lamp_post", x, y, math.atan2(-ny, -nx), r=1.5)


def square(s):
    """Benches facing the fountain with planters beside them, lamp posts on the corners, ember banners
    flanking each way into the square."""
    cx, cy, hx, hy = s.H.square
    e = hx - 8
    for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        for t in (-30, 30):
            x, y = (cx + t, cy + dy * e) if dx == 0 else (cx + dx * e, cy + t)
            rot = facing_rot(-dx, -dy)
            s.put("bench", x, y, rot, r=4)
            for k in (-1, 1):
                px, py = local(x, y, rot, k * 6.5, 0.5)
                s.put("planter", px, py, rot + math.pi / 2, r=3)
    for sx in (-1, 1):
        for sy in (-1, 1):
            s.put("lamp_post", cx + sx * (hx - 3), cy + sy * (hy - 3), math.atan2(-sy, -sx), r=1.5)
    for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        for k in (-1, 1):
            x = cx + (dx * (hx - 2) if dx else k * 17)
            y = cy + (dy * (hy - 2) if dy else k * 17)
            s.put("banner_pole", x, y, facing_rot(dx, dy), r=1.5)


def market(s):
    """Clutter behind each stall, bunting between the stall pairs, the farmer's cart and the well on
    the market's edge."""
    L = s.H.H["marketStalls"]
    mx, my = s.market
    stalls = [(mx + o[0], my - o[2]) for o in L["stalls"]]
    clutter = ["crate_stack", "barrel", "sack_pile"]
    for i, (x, y) in enumerate(stalls):
        for k in (-1, 1):
            a = clutter[(2 * i + k) % 3]
            s.put(a, x + k * 7.5 + s.rng.uniform(-0.8, 0.8), y + 7.2, s.rng.uniform(0, math.tau), r=2.5)
    for y in sorted({y for _, y in stalls}):
        s.put("bunting", mx, y + 1, 0.0, 1.5, z=8.0)  # string ends at 11, the awning height
    s.put("produce_cart", mx - 44, my + 4, 0.4, r=6)
    s.put("well", mx - 52, my - 34, 0.3, r=5)
    s.put("barrel", mx + 32, my - 30, 0, r=2)
    s.put("crate_stack", mx + 38, my - 32, 0.5, r=3)


def buildings(s):
    """Notice board by the Guild Hall door, planters by the Library door, woodpiles and barrels at the
    Blacksmith's."""
    for b in s.H.H["buildings"]:
        cx, cy = xy(b["center"])
        fx, fy = DIRS[b["facing"]]
        w, _, d = b["size"]
        rot = facing_rot(fx, fy)
        if b["id"] == "GuildHall":
            x, y = local(cx, cy, rot, 16, -d / 2 - 6)
            s.put("notice_board", x, y, rot, r=4)
            x, y = local(cx, cy, rot, -18, -d / 2 - 4)
            s.put("bench", x, y, rot, r=4)
        elif b["id"] == "Library":
            for k in (-1, 1):
                x, y = local(cx, cy, rot, k * 14, -d / 2 - 4)
                s.put("planter", x, y, rot, r=3)
            x, y = local(cx, cy, rot, 16, -d / 2 - 9)
            s.put("bench", x, y, rot, r=4)
        elif b["id"] == "Blacksmith":
            for t in (-12, 2):
                x, y = local(cx, cy, rot, -w / 2 - 3.5, t)
                s.put("woodpile", x, y, rot + math.pi / 2, r=3.5)
            for lx, a in ((w / 2 + 4, "barrel"), (w / 2 + 4.5, "crate_stack"), (-w / 2 - 4, "barrel")):
                x, y = local(cx, cy, rot, lx, -d / 2 - 14 if a != "crate_stack" else -d / 2 - 19)
                s.put(a, x, y, s.rng.uniform(0, math.tau), r=2.5)


def tavern_street(s):
    """Bunting across the street between facing lot gate pillars (their lanterns hold the ends)."""
    H = s.H
    (ax, ay), (bx, by), w = max(H.roads, key=lambda r: r[2])  # the widest road is the tavern street
    xs = sorted({round(lx + k * s_, 3) for lx, ly, s_, _ in H.lots for k in (-1, 1)})
    for x in xs:
        s.put("bunting", x, ay, math.pi / 2, w / 20, z=3.0)


# --- backdrop houses, trees, undergrowth ----------------------------------------------------------

def nearest_road_dir(H, x, y):
    best = None
    for (ax, ay), (bx, by), w in H.roads:
        d, t = seg_dist(x, y, ax, ay, bx, by)
        if best is None or d - w / 2 < best[0]:
            best = (d - w / 2, ax + (bx - ax) * t - x, ay + (by - ay) * t - y)
    _, dx, dy = best
    return (1 if dx > 0 else -1, 0) if abs(dx) > abs(dy) else (0, 1 if dy > 0 else -1)


def houses(s):
    """Backdrop houses filling the district edges, each facing its nearest road, with a garden: a fence
    or hedge in front, a woodpile at one side, flowers."""
    H, rng = s.H, s.rng
    cands = []
    for gx in range(int(H.x0) + 30, int(H.x1) - 29, 36):
        for gy in range(int(H.y0) + 30, int(H.y1) - 29, 36):
            x, y = gx + rng.uniform(-8, 8), gy + rng.uniform(-8, 8)
            if s.free(x, y, HOUSE_R, clear=10) and H.edge_dist(x, y) > EDGE_BAND + HOUSE_R:
                cands.append((H.road_dist(x, y), x, y))
    kinds = ["Hub_House_A", "Hub_House_B", "Hub_House_C"]
    placed = 0
    for _, x, y in sorted(cands):
        if placed >= 22 or not s.free(x, y, HOUSE_R, clear=10):
            continue
        fx, fy = nearest_road_dir(H, x, y)
        rot = facing_rot(fx, fy)
        kind = kinds[placed % 3]
        s.put(kind, x, y, rot, r=HOUSE_R)
        lx, ly, lz = HOUSE_CHIMNEY[kind]
        mx, my = local(x, y, rot, lx, ly)
        s.put("marker_smoke", mx, my, z=lz + 1)
        # garden pieces sit just outside the house's keep-out circle (HOUSE_R)
        gx, gy = local(x, y, rot, rng.choice([-7, 7]), -23)
        if s.free(gx, gy, 4.5, clear=3):
            s.put(rng.choice(["fence_wood", "hedge"]), gx, gy, rot, r=4.5)
        wx, wy = local(x, y, rot, rng.choice([-1, 1]) * 21, 2)
        if s.free(wx, wy, 3, clear=3):
            s.put(rng.choice(["woodpile", "barrel", "planter"]), wx, wy, rot + math.pi / 2, r=3)
        for k in range(3):
            fx2, fy2 = local(x, y, rot, rng.uniform(-10, 10), -rng.uniform(19, 22))
            if s.free(fx2, fy2, 1.5, clear=2):
                s.put(rng.choice(["flower_patch", "bush_flower", "flower_patch"]), fx2, fy2, rng.uniform(0, math.tau), rng.uniform(0.8, 1.2))
        placed += 1


def trees(s):
    """Orchard rows of apple trees in the open south, oaks round the edges, pines along the map rim."""
    H, rng = s.H, s.rng
    n = 0
    oy = H.y0 + 70  # orchard: rows between the plot lots and the south edge
    for gx in range(-180, 181, 24):
        for gy in (oy, oy + 22):
            x, y = gx + rng.uniform(-2, 2), gy + rng.uniform(-2, 2)
            if s.free(x, y, 5) and n < TREES:
                s.put("tree_apple", x, y, rng.uniform(0, math.tau), rng.uniform(0.9, 1.15), r=5)
                n += 1
    tries = 0
    while n < TREES and tries < 4000:
        tries += 1
        x, y = rng.uniform(H.x0 + 6, H.x1 - 6), rng.uniform(H.y0 + 6, H.y1 - 6)
        rim = H.edge_dist(x, y) < EDGE_BAND + 25
        if not rim and rng.random() < 0.6:
            continue  # trees thicken toward the edges
        kind = "tree_pine" if rim and rng.random() < 0.6 else "tree_oak"
        r = 4.5 if kind == "tree_pine" else 5.5
        if s.free(x, y, r, clear=10):
            s.put(kind, x, y, rng.uniform(0, math.tau), rng.uniform(0.85, 1.25), r=r)
            n += 1


def undergrowth(s):
    """Bushes, flowers, grass and the odd rock on open grass, a touch denser near the edges."""
    H, rng = s.H, s.rng
    table = [("grass_clump", 10), ("flower_patch", 6), ("bush_flower", 2), ("bush_round", 2), ("rock_small", 0.8),
             ("stump", 0.3), ("hay_bale", 0.3)]
    area = (H.x1 - H.x0) * (H.y1 - H.y0)
    want = int(area / 10000 * 9 * UNDERGROWTH)
    tries = 0
    placed = 0
    while placed < want and tries < want * 15:
        tries += 1
        x, y = rng.uniform(H.x0 + 4, H.x1 - 4), rng.uniform(H.y0 + 4, H.y1 - 4)
        a = rng.choices([t for t, _ in table], [w for _, w in table])[0]
        r = 2.5 if a in ("bush_flower", "bush_round", "hay_bale") else 1.2
        if s.free(x, y, r):
            s.put(a, x, y, rng.uniform(0, math.tau), rng.uniform(0.8, 1.25), r=r if r > 2 else 0)
            placed += 1


def markers(s):
    """VFX markers: smoke from the Blacksmith chimney, embers over its forge and the fountain brazier."""
    for name, x, y, rot in placements(s.H):
        if name == "Hub_Blacksmith":
            mx, my = local(x, y, rot, 19, 17)
            s.put("marker_smoke", mx, my, z=46.5)
            mx, my = local(x, y, rot, 18, 12.5)
            s.put("marker_embers", mx, my, z=6)
        elif name == "Hub_Fountain":
            s.put("marker_embers", x, y, z=16)


def place(H):
    s = Scatter(H)
    square(s)
    market(s)
    buildings(s)
    tavern_street(s)
    lamps(s)
    houses(s)
    trees(s)
    undergrowth(s)
    markers(s)
    return s.out
