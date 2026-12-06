"""The Emberhollow Willow: a towering willow in the middle of the town, hollow at the base. The hollow is the
players' respawn point (spawn at the centre, floor top y = 1). Modelled after the approved reference: twisting
trunk with glowing gold runes, wide flat roots with moss, umbrella-shaped leaf domes on big limbs, long serrated
leaf-blade fronds, fireflies.

Two meshes so each stays under the 20k per-mesh import limit:
- Hub_Willow: hollow trunk (4 arched doorways, each >= 13 wide x 16 high), dome ceiling, roots, limbs, runes,
  interior floor and lanterns. Glow faces split into Hub_Willow_Glow (Neon).
- Hub_Willow_Crown: leaf domes and the drooping fronds.
Local frame like every landmark: base centre at the origin, z up. Doorways face +-X and +-Y."""
import math

from mathutils import Vector

from geo import OCTA, Geo, M, box, cyl, mixed, tube

N = 48  # sides round the trunk; one wall bin per 7.5 degrees
DOOR = 30  # doorway half angle (deg)
HOLLOW_R = 13  # inner radius of the room
LOWER_TOP = 30  # top of the pillar/lintel layer; the continuous trunk starts here
TRUNK_TOP = 64  # where the trunk splits into limbs
TWIST = 1.3  # radians the trunk turns between LOWER_TOP and TRUNK_TOP

# (z, outer radius) of the trunk silhouette
PROFILE = [(0, 23), (30, 20), (40, 18.6), (50, 16.6), (58, 13.4), (TRUNK_TOP, 9.5)]

LEAF = ["hubgrass_3", "hubgrass_3", "hubgrass_4", "leaf_bright", "meadow_4", "field_green"]
LEAF_DEEP = ["leaf_bright", "hubgrass_3", "leaf_bright", "leaf"]


def r_out(z):
    for (z0, r0), (z1, r1) in zip(PROFILE, PROFILE[1:]):
        if z <= z1:
            return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
    return PROFILE[-1][1]


def twist(z):
    return 0.0 if z <= LOWER_TOP else TWIST * ((z - LOWER_TOP) / (TRUNK_TOP - LOWER_TOP)) ** 1.2


def rip(a, z):
    """Bark ridges (a is the angle already including the twist)."""
    return 1 + 0.045 * math.sin(6 * a + z * 0.05)


def pt(a, r, z):
    return (math.cos(a) * r, math.sin(a) * r, z)


def door_dist(a):
    return abs((math.degrees(a) + 45) % 90 - 45)


def arch(d):
    return 23.5 - 6 * (d / DOOR) ** 2


def surf(a, z, lift=0.0):
    """A point on the trunk's outer surface at base angle a (twist applied), `lift` studs out."""
    t = a + twist(z)
    return pt(t, r_out(z) * rip(t, z) + lift, z)


def lower_wall(g, rng):
    """Pillars and lintels: one hexahedron per 7.5 degree bin from the arch (or the ground) up to LOWER_TOP."""
    for i in range(N):
        a0, a1 = i / N * math.tau, (i + 1) / N * math.tau
        d = door_dist((a0 + a1) / 2)
        z0 = arch(d) if d < DOOR else 0.0
        v = []
        for z in (z0, LOWER_TOP):
            ro0, ro1 = r_out(z) * rip(a0, z), r_out(z) * rip(a1, z)
            v += [pt(a0, ro0, z), pt(a1, ro1, z), pt(a1, HOLLOW_R, z), pt(a0, HOLLOW_R, z)]
        f = [(0, 1, 5, 4), (7, 3, 2, 6), (4, 5, 6, 7), (1, 2, 6, 5), (3, 0, 4, 7), (3, 2, 1, 0)]
        g.add((v, f), mixed(rng, ["plank_dark", "bark", "plank_dark", "bark"]))


def revolve(g, prof, color_at):
    """Surface of revolution with the trunk's twist. prof = [(r, z)] bottom to top; r == 0 is one shared vertex."""
    v, rows = [], []
    for r, z in prof:
        if r == 0:
            rows.append([len(v)] * N)
            v.append((0, 0, z))
        else:
            row = []
            for i in range(N):
                a = i / N * math.tau + (twist(z) if z > LOWER_TOP else 0)
                row.append(len(v))
                v.append(pt(a, r * (rip(a, z) if z >= LOWER_TOP else 1), z))
            rows.append(row)
    for k in range(len(prof) - 1):
        col = color_at(k)
        for i in range(N):
            j = (i + 1) % N
            q = [rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]]
            q = [x for n, x in enumerate(q) if x not in q[:n]]
            if len(q) >= 3:
                g.add(([v[x] for x in q], [tuple(range(len(q)))]), col)


def roots(g, rng):
    """Wide buttress roots spreading from each pillar sector over the ground; they stay out of the doorways."""
    for k in range(4):
        for off, big in ((-10, 1.0), (0, 1.2), (10, 1.0)):
            a = math.radians(45 + 90 * k + off + rng.uniform(-2, 2))
            reach = 48 * big + rng.uniform(-4, 5)
            w = a + (0.12 if off >= 0 else -0.12) * rng.uniform(0.5, 1.3)
            pts = [pt(a, 16, 22 * big + 2), pt(a, 22, 9 * big + 1), pt(a + (w - a) * 0.5, reach * 0.5, 3.2 * big),
                   pt(w, reach * 0.78, 0.7), pt(w, reach, -1.2)]
            rad = [4.6 * big, 4.2 * big, 3.2 * big, 2.2, 1.5]
            g.add(tube(pts, rad, 6), mixed(rng, ["bark", "plank_dark", "bark"]))
    for k in range(4):  # moss on the roots and a few rocks
        for off in (-14, 2, 14):
            a = math.radians(45 + 90 * k + off + rng.uniform(-3, 3))
            x, y, _ = pt(a, rng.uniform(26, 38), 0)
            g.blob(rng, (x, y, 0.3), rng.uniform(3, 4.6), mixed(rng, ["moss", "moss_dark", "leaf"]), (1, 1, 0.22), sub=1, lump=0.1)
    for a, r in ((0.55, 40), (2.2, 36), (3.9, 42), (5.3, 38)):
        x, y, _ = pt(a, r, 0)
        g.blob(rng, (x, y, 1.2), rng.uniform(2, 3), mixed(rng, ["stone", "stone_dark"]), (1, 1, 0.7), sub=1, lump=0.2)


def trunk_detail(g, rng):
    """Twisting bark strands, hanging vines, gold runes and cracks."""
    for k in range(3):  # strands winding up the trunk
        a0 = k / 3 * math.tau + 0.4
        pts, rad = [], []
        for s in range(9):
            z = LOWER_TOP + (TRUNK_TOP - 4 - LOWER_TOP) * s / 8
            pts.append(surf(a0 + 2.0 * s / 8, z, 0.5))
            rad.append(2.0 - 0.9 * s / 8)
        g.add(tube(pts, rad, 5), "bark_pale" if k == 0 else "bark")
    for _ in range(10):  # vines down the trunk
        a, z0 = rng.uniform(0, math.tau), rng.uniform(46, 62)
        if door_dist(a) < 12:
            continue
        pts = [surf(a + rng.uniform(-0.05, 0.05), z0 - 7 * s, 0.7) for s in range(4)]
        g.add(tube(pts, [0.45, 0.4, 0.35, 0.2], 4), "vine")
        g.blob(rng, pts[-1], 1.0, "leaf", (1, 1, 0.5), sub=1, lump=0.1)
    for k in range(4):  # runes on every pillar and a glowing crack above every doorway
        for z, off in ((38, -9), (47, 5), (56, -3)):
            a = math.radians(45 + 90 * k + off)
            g.add(OCTA, "glow_lantern", M(surf(a, z, -0.15), (0, 0, a + twist(z) + math.pi / 2), (1.5, 0.45, 2.3)))
        ak = math.radians(90 * k)
        pts = [surf(ak + (0.07 if s % 2 else -0.07) * (1 if k % 2 else -1), 31 + 5.5 * s, 0.25) for s in range(6)]
        g.add(tube(pts, [0.35] * 6, 4), "glow_lantern")
        arc = [surf(ak + math.radians(d), arch(abs(d)) + 0.1, 0.25) for d in range(-DOOR + 2, DOOR - 1, 6)]
        g.add(tube(arc, [0.3] * len(arc), 4), "glow_lantern")  # lit rim over the arch


def limbs(g, rng):
    """Limbs that carry the leaf domes."""
    for i, (x, y, z, _) in enumerate(DOMES):
        a, r = math.atan2(y, x), math.hypot(x, y)
        s = (0, 0, 58) if i == 0 else (math.cos(a) * 7, math.sin(a) * 7, 56 if z > 75 else 48)
        mid = (s[0] + (x - s[0]) * 0.5 + math.sin(a) * 3, s[1] + (y - s[1]) * 0.5 - math.cos(a) * 3, s[2] + (z - s[2]) * 0.45)
        g.add(tube([s, mid, (x * 0.93, y * 0.93, z - 4)], [5.0 if r == 0 else 3.8, 3.2, 2.0], 6), "bark")


def interior(g, rng):
    g.add(cyl(24, HOLLOW_R + 0.5, HOLLOW_R + 0.5, 1.0), "moss")  # floor, top at y = 1
    g.add(cyl(24, 9.6, 9.6, 0.08), "sq_terracotta", M((0, 0, 1.0)))
    g.add(cyl(24, 8.8, 8.8, 0.1), "sq_cream", M((0, 0, 1.0)))
    g.add(cyl(24, 6.0, 6.0, 0.14), "sq_gold", M((0, 0, 1.0)))
    g.add(cyl(24, 5.2, 5.2, 0.16), "plank", M((0, 0, 1.0)))
    for k in range(8):  # wall lanterns on the pillars
        a = math.radians(45 + 90 * (k // 2) + (-12 if k % 2 else 12))
        x, y = math.cos(a) * (HOLLOW_R - 0.1), math.sin(a) * (HOLLOW_R - 0.1)
        g.add(box(1.0, 1.0, 0.2), "metal", M((x, y, 12.7), (0, 0, a)))
        g.add(box(0.8, 0.8, 1.1), "glow_lantern", M((x * 0.97, y * 0.97, 11.7), (0, 0, a)))
    g.add(cyl(6, 0.12, 0.12, 10), "metal", M((0, 0, 35)))  # chain and a hanging glow lamp
    g.blob(rng, (0, 0, 34.2), 1.6, "glow_lantern", sub=1, lump=0.05)
    for k in range(12):  # glow runes carved round the dome
        a = k / 12 * math.tau
        g.add(OCTA, "glow_rune", M(pt(a, 10.6, 33.4), s=0.45))


def willow(rng):
    g = Geo()
    lower_wall(g, rng)
    dome_prof = [(0, 43.5), (4, 43), (8, 40.5), (11.5, 35.5), (HOLLOW_R, LOWER_TOP)]
    trunk = [(r_out(z), z) for z in (30, 34, 40, 45, 50, 54, 58, 61, TRUNK_TOP)] + [(0, TRUNK_TOP + 2)]
    n_dome = len(dome_prof) - 1
    revolve(g, dome_prof + trunk, lambda k: "bark_dark" if k <= n_dome else mixed(rng, ["plank_dark", "bark", "plank_dark", "plank"]))
    roots(g, rng)
    trunk_detail(g, rng)
    limbs(g, rng)
    interior(g, rng)
    return [("Hub_Willow", g)]


# Leaf domes (x, y, z, radius): one on top, four high, four low (the low ones carry the longest fronds).
DOMES = [(0, 0, 97, 30)]
DOMES += [(math.cos(a) * 38, math.sin(a) * 38, 87, 25) for a in (k / 4 * math.tau + 0.35 for k in range(4))]
DOMES += [(math.cos(a) * 53, math.sin(a) * 53, 71, 20) for a in (k / 4 * math.tau + 0.35 + math.pi / 4 for k in range(4))]


def dome(g, rng, c, r):
    """An umbrella of overlapping leaf plates: a flat lumpy cap with rings of kite-shaped shingles on top."""
    cx, cy, cz = c
    k = 0.5  # height / radius
    g.blob(rng, (cx, cy, cz - r * 0.12), r * 0.98, mixed(rng, LEAF_DEEP), (1, 1, k * 0.8), sub=2, lump=0.12)
    for el, n, size in ((72, 9, 0.2), (52, 14, 0.2), (32, 20, 0.2), (14, 26, 0.19)):
        phi = math.radians(el)
        for i in range(n):
            th = i / n * math.tau + rng.uniform(-0.1, 0.1) + el
            p = Vector((cx + math.sin(phi) * math.cos(th) * r, cy + math.sin(phi) * math.sin(th) * r, cz + math.cos(phi) * r * k))
            down = Vector((math.cos(phi) * math.cos(th), math.cos(phi) * math.sin(th), -math.sin(phi) * k)).normalized()
            side = Vector((-math.sin(th), math.cos(th), 0))
            n_out = side.cross(down)
            if n_out.z < 0:
                n_out = -n_out
            ln, w = r * size * 2.6, r * size * 0.85
            p = p + n_out * 0.35
            quad = [tuple(p), tuple(p + side * w + down * ln * 0.4), tuple(p + down * ln), tuple(p - side * w + down * ln * 0.4)]
            up = (Vector(quad[1]) - Vector(quad[0])).cross(Vector(quad[3]) - Vector(quad[0])).dot(n_out) > 0
            g.add((quad, [(0, 1, 2, 3) if up else (3, 2, 1, 0)]), mixed(rng, LEAF))


def frond(g, rng, x, y, z, ang, hang, w0):
    """A long leaf blade hanging from (x, y, z), widest near the top, serrated edges, double-sided."""
    seg = 6
    rad = Vector((math.cos(ang), math.sin(ang), 0))
    side = Vector((-math.sin(ang), math.cos(ang), 0))
    ph = rng.uniform(0, 6.3)
    col = mixed(rng, LEAF)
    row = []
    for s in range(seg + 1):
        t = s / seg
        c = Vector((x, y, z - t * hang)) + rad * (math.sin(ph + t * 3) * 1.4 + t * 3.0 + 1.0) + side * math.sin(ph * 2 + t * 4) * 1.6
        w = w0 * (0.75 + 0.25 * t / 0.3 if t < 0.3 else max(0.0, 1 - ((t - 0.3) / 0.7) ** 1.35))
        if s % 2:
            w *= 0.72  # saw-tooth edge
        row.append((c - side * w / 2, c + side * w / 2))
    for s in range(seg):
        (l0, r0), (l1, r1) = row[s], row[s + 1]
        g.add(([tuple(l0), tuple(r0), tuple(r1), tuple(l1)], [(0, 1, 2, 3), (3, 2, 1, 0)]), col)


def crown(rng):
    g = Geo()
    for x, y, z, r in DOMES:
        dome(g, rng, (x, y, z), r)
    for i, (x, y, z, r) in enumerate(DOMES):
        low = i >= 5
        for _ in range(0 if i == 0 else (46 if low else 34)):
            th = rng.uniform(0, math.tau)
            rr = r * rng.uniform(0.7, 1.0)
            fx, fy, fz = x + math.cos(th) * rr, y + math.sin(th) * rr, z - r * 0.2 * (rr / r)
            if door_dist(math.atan2(fy, fx)) < 7 and math.hypot(fx, fy) < 48:
                continue  # keep the doorway lines open
            if math.cos(th - math.atan2(y, x)) < -0.2:
                continue  # fronds hang from the outer rim only, so the trunk stays visible
            hang = min(fz - 5, rng.uniform(40, 66) if low else rng.uniform(30, 58))
            frond(g, rng, fx, fy, fz, math.atan2(fy, fx), hang, rng.uniform(5, 7.5))
    for _ in range(45):  # fireflies caught in the fronds
        a, rr = rng.uniform(0, math.tau), rng.uniform(26, 60)
        if door_dist(a) < 8:
            continue
        g.add(OCTA, "glow_lantern", M(pt(a, rr, rng.uniform(22, 85)), s=0.5))
    return [("Hub_Willow_Crown", g)]
