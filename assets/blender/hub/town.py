"""The bustling town (HUB_DESIGN.md Part 2, step 5): skyline landmarks, continuous rows of houses along every
road and lane (front doors on the street, party walls touching, backs to each other), street dressing, and an
invisible collider box per house so nobody walks through walls.

Everything here is axis-aligned (the lanes are), so keep-outs are plain rectangles. Writes into the Scatter:
s.put() for instances, s.rects for later passes, s.colliders for HubArt.json (see build.py)."""
import math

from hub import houses as HK
from hub.landmarks import facing_rot
from hub.scatter import local
from hub.terrain import EDGE_BAND

HOUSE_DENSITY = 1.0  # 0..1 chance a slot in a row gets a house (phone knob)
SETBACK = 4.0  # road edge to house front: lamp posts and stoop props stand in this strip
GAP = 0.4  # between neighbours (the party wall)
COLLIDE_H = 24

SHOPS = ("F", "H", "I", "N", "C", "G")
COTTAGES = ("M", "B")
VARIANTS = list("ABCDEFGHIJKLMNOP")
STOOP = ["barrel", "crate_stack", "sack_pile", "planter", "bush_flower"]
BACKYARD = ["dovecote", "chicken_coop", "drying_rack", "rain_barrel", "ladder_wall", "woodpile", "barrel", "hay_bale"]


def rect_of(x, y, fx, fy, w, d):
    hx, hy = (w / 2, d / 2) if fy else (d / 2, w / 2)
    return x - hx, y - hy, x + hx, y + hy


def overlap(a, b, m=0.0):
    return a[0] < b[2] + m and b[0] < a[2] + m and a[1] < b[3] + m and b[1] < a[3] + m


def fits(s, r, edge=True):
    """Is rect r clear of every keep-out, road, lot, the square, placed solids and the map edge?"""
    H = s.H
    if any(overlap(r, k, 0.3) for k in s.rects):
        return False
    x0, y0, x1, y1 = r
    pts = [(x0 + (x1 - x0) * i / 4, y0 + (y1 - y0) * j / 4) for i in range(5) for j in range(5)]
    for x, y in pts:
        if H.road_dist(x, y) < 1.5 or H.in_lot(x, y, 5):
            return False
        if edge and H.edge_dist(x, y) < 6:
            return False
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    hx, hy = (x1 - x0) / 2, (y1 - y0) / 2
    for a, b, rr in s.solid:
        if abs(a - cx) < hx + rr and abs(b - cy) < hy + rr:
            return False
    return True


def reserve(s, r):
    s.rects.append(r)


# --- skyline landmarks ---------------------------------------------------------------------------------

# name: (width, depth, collider (shape, lx, ly, zc, sx, sy, sz), targets [(x, y)], hill?)
LANDMARKS = {
    "Hub_ClockTower": (21, 21, [("box", 0, 0, 46, 20, 92, 20)], [(82, 82), (-82, 82), (82, -82), (-82, -82)], False),
    "Hub_Chapel": (24, 52, [("box", 0, -5, 22, 24, 44, 50)], [(-62, 145), (62, 145), (-62, -145)], False),
    "Hub_Watchtower": (18, 18, [("box", 0, 0, 28, 18, 56, 18)], [(-190, 150), (190, 150), (-190, -150)], False),
    "Hub_Windmill": (26, 26, [("cyl", 0, 0, 25, 24, 50, 24)], [(-350, 60), (350, 60), (-350, -200)], True),
}


def landmarks(s):
    H = s.H
    for name, (w, d, cols, targets, hill) in LANDMARKS.items():
        for tx, ty in targets:
            best = None
            for r in range(0, 70, 4):
                for k in range(0, 360, 20) if r else (0,):
                    x, y = tx + r * math.cos(math.radians(k)), ty + r * math.sin(math.radians(k))
                    # face the nearest part of the willow square (hills: face the town)
                    fx, fy = (-1 if x > 0 else 1, 0) if abs(x) > abs(y) else (0, -1 if y > 0 else 1)
                    rc = rect_of(x, y, fx, fy, w, d)
                    if hill:
                        if H.edge_dist(x, y) < -10 and not any(overlap(rc, k2, 4) for k2 in s.rects):
                            best = (x, y, fx, fy, rc)
                    elif fits(s, rc):
                        best = (x, y, fx, fy, rc)
                    if best:
                        break
                if best:
                    break
            if not best:
                continue
            x, y, fx, fy, rc = best
            rot = facing_rot(fx, fy)
            s.put(name, x, y, rot, r=0)
            reserve(s, (rc[0] - 3, rc[1] - 3, rc[2] + 3, rc[3] + 3))
            for shape, lx, ly, zc, sx, sy, sz in cols:
                wx, wy = local(x, y, rot, lx, ly)
                swap = fy == 0  # local x runs along the facing's perpendicular
                s.colliders.append((name, 1 if shape == "cyl" else 2, wx, zc, wy, sx if not swap else sz, sy, sz if not swap else sx))
            print("landmark", name, round(x), round(y), (fx, fy))
            break


# --- house rows ----------------------------------------------------------------------------------------

def pick(s, x, y):
    rng = s.rng
    d = math.hypot(x, y)
    w = {k: 1.0 for k in VARIANTS}
    for k in SHOPS:
        w[k] *= 3.0 if d < 170 else 0.8
    for k in COTTAGES:
        w[k] *= 0.6 if d < 170 else 3.0
    if y < -200:  # tavern street and south: stables, warehouses
        w["J"] *= 3
        w["K"] *= 3
    return rng.choices(VARIANTS, [w[k] for k in VARIANTS])[0]


def rows(s):
    H, rng = s.H, s.rng
    n = 0
    for (ax, ay), (bx, by), rw in H.roads:
        L = math.hypot(bx - ax, by - ay)
        ux, uy = (bx - ax) / L, (by - ay) / L
        for side in (-1, 1):
            nx, ny = -uy * side, ux * side  # away from the road centre line
            fx, fy = -nx, -ny
            t = -rw / 2
            while t < L + rw / 2:
                k = pick(s, ax + ux * t, ay + uy * t)
                name = "Hub_House_" + k
                (W, D), chim, h = HK.INFO[name]
                tc = t + W / 2
                off = rw / 2 + SETBACK + D / 2
                x, y = ax + ux * tc + nx * off, ay + uy * tc + ny * off
                rc = rect_of(x, y, round(fx), round(fy), W, D)
                if rng.random() > HOUSE_DENSITY or not fits(s, rc):
                    t += 3
                    continue
                rot = facing_rot(round(fx), round(fy))
                s.put(name, x, y, rot)
                reserve(s, rc)
                s.houses.append((name, x, y, round(fx), round(fy), W, D))
                s.colliders.append((name, 2, x, h / 2 if h > COLLIDE_H else COLLIDE_H / 2, y, rc[2] - rc[0], max(h, COLLIDE_H), rc[3] - rc[1]))
                if chim and n % 3 == 0:
                    mx, my = local(x, y, rot, chim[0], chim[1])
                    s.put("marker_smoke", mx, my, z=chim[2])
                n += 1
                t += W + GAP
    print("houses", n)


# --- street life ---------------------------------------------------------------------------------------

def dressing(s):
    H, rng = s.H, s.rng
    for name, x, y, fx, fy, W, D in s.houses:
        rot = facing_rot(fx, fy)
        k = name[-1]
        if rng.random() < 0.45:  # at the front corners
            lx = rng.choice([-1, 1]) * (W / 2 - 2.2)
            ly = -(D / 2 + 1.6)
            px, py = local(x, y, rot, lx, ly)
            a = "shop_signpost" if k in SHOPS and rng.random() < 0.25 else rng.choice(STOOP)
            if s.free(px, py, 1.4, clear=0):
                s.put(a, px, py, rot, r=1.4)
        if k == "G" and rng.random() < 0.8:
            px, py = local(x, y, rot, W / 2 - 4, -(D / 2 + 2.6))
            s.put("hitching_post", px, py, rot, r=0)
        if rng.random() < 0.12:
            px, py = local(x, y, rot, W / 2 - 1.5, -(D / 2 + 0.4))
            s.put("ladder_wall", px, py, rot, r=0)
        if rng.random() < 0.5:  # back yard
            a = rng.choice(BACKYARD)
            px, py = local(x, y, rot, rng.uniform(-W / 2 + 3, W / 2 - 3), D / 2 + (2.4 if a in ("rain_barrel", "ladder_wall") else 5))
            if a in ("rain_barrel", "ladder_wall"):
                s.put(a, px, py, rot + math.pi, r=0)
            elif s.free(px, py, 3, clear=0):
                s.put(a, px, py, rot, r=3)
    # laundry lines across the 14-wide lanes
    for (ax, ay), (bx, by), rw in H.roads:
        if rw > 16:
            continue
        L = math.hypot(bx - ax, by - ay)
        ux, uy = (bx - ax) / L, (by - ay) / L
        for f in (0.2, 0.45, 0.7, 0.9):
            if rng.random() < 0.55:
                continue
            t = L * f
            x, y = ax + ux * t, ay + uy * t
            nx, ny = -uy, ux
            ends = [(x + nx * 10, y + ny * 10), (x - nx * 10, y - ny * 10)]
            if all(fits(s, (ex - 0.3, ey - 0.3, ex + 0.3, ey + 0.3), edge=False) for ex, ey in ends):
                s.put("laundry_line", x, y, math.atan2(ny, nx), r=0)
    # carts, troughs, braziers, cats along the street edges where the rows left room
    for kind, count, r in (("hand_cart", 28, 3.6), ("hay_wagon", 8, 6.5), ("water_trough", 14, 4.2), ("street_brazier", 24, 1.6),
                           ("low_wall_cat", 20, 5.2), ("hitching_post", 10, 4.0)):
        placed, tries = 0, 0
        while placed < count and tries < 600:
            tries += 1
            (ax, ay), (bx, by), rw = rng.choice(H.roads)
            L = math.hypot(bx - ax, by - ay)
            ux, uy = (bx - ax) / L, (by - ay) / L
            side = rng.choice([-1, 1])
            t = rng.uniform(0, L)
            off = rw / 2 + 1.2 + r
            x, y = ax + ux * t - uy * side * off, ay + uy * t + ux * side * off
            hx, hy = (r, 1.6) if abs(ux) > abs(uy) else (1.6, r)
            if r > 5:
                hx, hy = (r, r)
            rc = (x - hx, y - hy, x + hx, y + hy)
            if fits(s, rc) and s.free(x, y, 1, clear=0):
                s.put(kind, x, y, (0.0 if abs(ux) > abs(uy) else math.pi / 2), r=0)
                reserve(s, rc)
                placed += 1
    for sx in (-1, 1):  # flagpoles on the square's corners
        for sy in (-1, 1):
            s.put("town_flagpole", sx * 54, sy * 54, 0.0, r=2)


def fountain_plaza(s):
    """The fountain moved south: keep its plaza clear and ring it with benches and lamps."""
    L = s.H.H["fountain"]
    fx, fy = s.H.fountain[0]
    s.rects.append((fx - 26, fy - 26, fx + 26, fy + 26))
    for k in range(4):
        a = k / 4 * math.tau + math.pi / 4
        s.put("bench", fx + math.cos(a) * 24, fy + math.sin(a) * 24, a + math.pi / 2, r=4)
        s.put("lamp_post", fx + math.cos(a + math.pi / 4) * 26, fy + math.sin(a + math.pi / 4) * 26, a, r=1.5)


def place(s):
    s.houses, s.colliders = [], []
    fountain_plaza(s)
    landmarks(s)
    rows(s)
    dressing(s)
