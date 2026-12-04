"""Landmarks, each its own mesh (< 5k tris): the stone bridge (the map's photo spot), the fishing
dock (one model, placed at the four fishing spots), the ornate arrival arch, the boss arena ring and
the signpost. Gameplay (prompts, water volumes, sign text, nodes) stays in ValeBuilder.
Local frames: bridge spans X, dock pier runs +X into the water, arch spans X facing -Y (south)."""
import math

from geo import OCTA, Geo, M, box, by_height, cyl, lumpy, mixed, prism, tube

DECK_TOP = 0.25  # bridge walkway: flush with the y = 0 ground pawns walk on


def lantern(g, x, y, z, s):
    """Open lantern: base plate, glowing glass (-> Neon), little metal roof."""
    g.add(box(s, s, 0.15 * s), "metal", M((x, y, z)))
    g.add(box(0.75 * s, 0.75 * s, 0.9 * s), "glow_lantern", M((x, y, z + 0.15 * s)))
    g.add(cyl(4, 0.75 * s, 0, 0.5 * s), "metal", M((x, y, z + 1.05 * s), (0, 0, math.pi / 4)))


def bridge(V, rng):
    g = Geo()
    L = V.river["w"] / 2 + 10  # half length (matches the greybox: river width + 20)
    W = 9.5  # half width incl. parapets
    span = V.river["w"] / 2 - 1
    stone = mixed(rng, ["stone", "stone", "stone_light", "stone_dark"])

    def under(x):
        ax = abs(x)
        return -7.0 if ax >= span else -2.6 + 2.0 * math.sqrt(1 - (ax / span) ** 2)

    xs = [-L + i * 2.5 for i in range(int(2 * L / 2.5) + 1)]
    for x0, x1 in zip(xs, xs[1:]):
        u0, u1 = under(x0), under(x1)
        ring = abs(x0) < span or abs(x1) < span
        vous = "stone_dark" if int((x0 + L) / 2.5) % 2 else "stone_light"
        for y, flip in ((-W, False), (W, True)):  # side walls with a voussoir band round the arch
            bands = [(u0, u1, u0 + 0.9, u1 + 0.9, vous), (u0 + 0.9, u1 + 0.9, DECK_TOP, DECK_TOP, None)] if ring \
                else [(u0, u1, DECK_TOP, DECK_TOP, None)]
            for b0, b1, t0, t1, col in bands:
                q = [(x0, y, b0), (x1, y, b1), (x1, y, t1), (x0, y, t0)]
                g.add((q[::-1] if flip else q, [(0, 1, 2, 3)]), col or stone)
        g.add(([(x0, -W, u0), (x0, W, u0), (x1, W, u1), (x1, -W, u1)], [(0, 1, 2, 3)]), "stone_dark")
        ys = [-W, -8, -4, 0, 4, 8, W]
        for y0, y1 in zip(ys, ys[1:]):
            g.add(([(x0, y0, DECK_TOP), (x1, y0, DECK_TOP), (x1, y1, DECK_TOP), (x0, y1, DECK_TOP)], [(0, 1, 2, 3)]),
                  mixed(rng, ["stone_light", "stone", "stone"]))
    for sx in (-1, 1):  # end faces
        q = [(sx * L, -W, -7), (sx * L, -W, DECK_TOP), (sx * L, W, DECK_TOP), (sx * L, W, -7)]
        g.add((q if sx < 0 else q[::-1], [(0, 1, 2, 3)]), stone)
    for sy in (-1, 1):  # parapets: blocks with mossy capstones
        x = -L + 3
        while x < L - 3:
            seg = min(rng.uniform(4, 6), L - 3 - x)
            g.add(box(seg - 0.1, 1.5, 2.6), stone, M((x + seg / 2, sy * 8.75, DECK_TOP)))
            g.add(box(seg + 0.1, 2.0, 0.5), "moss" if rng.random() < 0.35 else "stone_light", M((x + seg / 2, sy * 8.75, DECK_TOP + 2.6)))
            x += seg
        for sx in (-1, 1):  # end posts with warm lanterns
            px, py = sx * (L - 1.5), sy * 8.5
            g.add(box(3, 3, 4.6), "stone", M((px, py, DECK_TOP)))
            g.add(cyl(4, 2.2, 0, 1.4), "stone_dark", M((px, py, DECK_TOP + 4.6), (0, 0, math.pi / 4)))
            lantern(g, px, py, DECK_TOP + 6.0, 1.3)
        for k in range(4):  # moss and vines draping over the side
            x = rng.uniform(-L + 6, L - 6)
            g.add(tube([(x, sy * 9.7, 3.0), (x + rng.uniform(-1, 1), sy * 9.9, 1.0), (x + rng.uniform(-1, 1), sy * 9.8, -1.2)],
                       [0.35, 0.3, 0.15], 5), "vine")
            g.blob(rng, (x, sy * 9.6, 2.9), 1.0, "moss", (1.8, 0.7, 0.6), sub=1)
        for k in range(3):  # flowers on the capstones
            x = rng.uniform(-L + 6, L - 6)
            g.add(OCTA, rng.choice(["flower_pink", "flower_yellow", "flower_white"]), M((x, sy * 8.75, DECK_TOP + 3.3), s=0.4))
    return g


def dock(V, rng):
    g = Geo()
    plank = mixed(rng, ["plank", "plank", "plank_dark", "wood_light"])
    for i in range(20):  # deck planks, pier from x = -4 (on the bank) to +16 (over the water)
        x = -3.5 + i
        wide = 4.6 if x > 11 else 3.1
        g.add(box(0.9, wide * 2 + rng.uniform(-0.2, 0.2), 0.25), plank, M((x, 0, 0.45), (0, 0, rng.uniform(-0.03, 0.03))))
    for y in (-2.4, 2.4):
        g.add(box(21, 0.5, 0.5), "plank_dark", M((6, y, -0.05)))
    for x in (-3, 4, 10, 16):
        for y in ((-2.9, 2.9) if x < 11 else (-4.4, 4.4)):
            g.add(cyl(6, 0.35, 0.3, 8.8 if x > 0 else 1.6), "bark_dark", M((x, y, -7.2 if x > 0 else -0.6)))
    g.add(box(12, 0.3, 0.3), "plank_dark", M((10, 4.4, 1.3)))
    g.add(box(1.6, 1.6, 1.6), "plank", M((13.5, -3.2, 0.7)))
    g.add(box(1.7, 1.7, 0.2), "plank_dark", M((13.5, -3.2, 1.35)))
    g.add(box(1.3, 1.3, 1.3), "wood_light", M((13.6, -3.1, 2.3), (0, 0, 0.3)))
    g.add(cyl(8, 0.8, 0.8, 1.7), "plank_dark", M((15.2, -1.6, 0.7)))
    g.add(cyl(8, 0.85, 0.85, 0.2), "rope", M((15.2, -1.6, 1.4)))
    g.blob(rng, (8.5, 4.6, 0.9), 1.0, "rope", (2.2, 0.35, 0.9), sub=1, lump=0.25)  # net over the rail
    g.add(tube([(12.5 + 0.9 * math.cos(a), 2.5 + 0.9 * math.sin(a), 0.85) for a in [k / 8 * math.tau for k in range(9)]],
               [0.18] * 9, 4), "rope")
    g.add(box(0.35, 0.35, 4.2), "bark_dark", M((16.6, -4.6, 0.6)))  # lantern post
    g.add(box(1.4, 0.25, 0.25), "bark_dark", M((16.6, -4.0, 4.6), (0, 0, math.pi / 2)))
    lantern(g, 16.6, -3.4, 3.0, 0.9)
    g.add(cyl(4, 0.07, 0.05, 9), "bark", M((11, 2.0, 0.7), (0.9, 0.5, 0)))  # resting fishing rod
    return g


def arrival_arch(V, rng):
    """Ornate return arch: carved pillars, voussoir arch, glowing portal frame, vines.
    The opening (|x| < 11.1, z < 24) stays clear for the gameplay portal plane."""
    g = Geo()
    carved = mixed(rng, ["stone", "stone_light", "stone"])
    g.add(box(36, 12, 0.3), "stone_dark")
    for sx in (-1, 1):
        x = sx * 14
        g.add(box(7, 7, 1.5), "stone_dark", M((x, 0, 0.3)))
        g.add(cyl(8, 2.6, 2.3, 20), carved, M((x, 0, 1.5), (0, 0, math.pi / 8)))
        for z in (5.5, 12.5, 19):
            g.add(cyl(8, 2.95, 2.95, 0.7), "stone_light", M((x, 0, z), (0, 0, math.pi / 8)))
        g.add(box(5.8, 6.2, 1.2), "stone_light", M((x, 0, 21.5)))
        g.add(box(5.8, 5.4, 1.3), "stone", M((x, 0, 22.7)))
        g.add(box(0.4, 1.2, 22.5), "glow_portal", M((sx * 11.3, 0, 1.5)))
        for z in (8, 15.5):  # carved runes on the pillar faces
            g.add(box(1.2, 0.2, 1.8), "glow_rune", M((x, -2.45, z)))
    cz, rin, rout, n = 24.0, 11.5, 16.0, 13
    for i in range(n):
        a0, a1 = i / n * math.pi + 0.01, (i + 1) / n * math.pi - 0.01
        key = i == n // 2
        ro = rout + (1.8 if key else 0)
        poly = [(math.cos(a0) * rin, cz + math.sin(a0) * rin), (math.cos(a0) * ro, cz + math.sin(a0) * ro),
                (math.cos(a1) * ro, cz + math.sin(a1) * ro), (math.cos(a1) * rin, cz + math.sin(a1) * rin)]
        g.add(prism(poly, -2.6 if not key else -3.0, 2.6 if not key else 3.0), "stone_light" if key else ("stone" if i % 2 else "stone_dark"))
        b0, b1 = i / n * math.pi, (i + 1) / n * math.pi
        frame = [(math.cos(b0) * 11.0, cz + math.sin(b0) * 11.0), (math.cos(b0) * rin, cz + math.sin(b0) * rin),
                 (math.cos(b1) * rin, cz + math.sin(b1) * rin), (math.cos(b1) * 11.0, cz + math.sin(b1) * 11.0)]
        g.add(prism(frame, -0.6, 0.6), "glow_portal")
    g.add(OCTA, "glow_portal", M((0, -3.1, cz + rout + 0.6), s=(1.0, 0.3, 1.3)))
    g.add(OCTA, "glow_portal", M((0, 3.1, cz + rout + 0.6), s=(1.0, 0.3, 1.3)))
    g.add(cyl(6, 1.4, 0, 2.5), "stone_light", M((0, 0, cz + rout + 1.6)))
    # vines climbing the west pillar and over the arch, with leaf clumps and a few blossoms
    pts = [(-14 + 2.9 * math.cos(k * 0.8), 2.9 * math.sin(k * 0.8), 1.5 + k * 1.6) for k in range(14)]
    pts += [(math.cos(a) * 16.4, 0.5, cz + math.sin(a) * 16.4) for a in (2.6, 2.2, 1.8, 1.4)]
    g.add(tube(pts, [0.3] * len(pts), 5), "vine")
    for p in pts[2::2]:
        g.blob(rng, p, 1.1, mixed(rng, ["vine", "leaf", "leaf_dark"]), (1, 1, 0.8), sub=1, lump=0.3)
    for p in pts[3::4]:
        g.add(OCTA, "flower_white", M((p[0], p[1] - 0.8, p[2]), s=0.4))
    return g


def arena(V, rng):
    """Thornback Clearing: ring of cracked standing stones with claw marks, bones, a few glowing runes."""
    g = Geo()
    r = V.arena[1]
    stone = by_height(-0.5, 14, ["moss_grove", "stone_grove", "stone_grove", "stone_grove_dark"])
    for i in range(12):
        a = i / 12 * math.tau + rng.uniform(-0.05, 0.05)
        rot = (rng.uniform(-0.06, 0.06), rng.uniform(-0.05, 0.05), a + math.pi / 2)
        base = (math.cos(a) * r, math.sin(a) * r, -0.5)
        kind = i % 3
        h = rng.uniform(14, 18) if kind == 0 else rng.uniform(10, 12)
        v, f = cyl(5, 2.3, 1.6, h)
        v = [(x * 1.5, y * 0.75, z) for x, y, z in lumpy(v, rng, 0.1)]
        g.add((v, f), stone, M(base, rot))
        if kind == 1:  # cracked: the top piece sits askew on a gap
            v, f = cyl(5, 1.6, 1.1, 4.5)
            v = [(x * 1.5, y * 0.75, z) for x, y, z in lumpy(v, rng, 0.12)]
            g.add((v, f), stone, M(base, rot) @ M((0.3, 0, h + 0.15), (0.12, -0.15, 0.1)))
        elif kind == 2:  # broken: the top lies on the ground outside the ring
            v, f = cyl(5, 1.6, 1.1, 5)
            v = [(x * 1.5, y * 0.75, z) for x, y, z in lumpy(v, rng, 0.12)]
            g.add((v, f), stone, M((math.cos(a) * (r + 4), math.sin(a) * (r + 4), 0.8), (math.pi / 2, 0, a + 0.4)))
        for k in range(3):  # claw marks on the inner face
            g.add(box(0.3, 0.15, 3.6), "claw", M(base, rot) @ M((-0.8 + k * 0.75, 1.5, 3.5 + k * 0.3), (0, 0.45, 0)))
        if i % 3 == 1:
            g.add(box(1.4, 0.2, 2.2), "glow_rune", M(base, rot) @ M((0, -1.55, 6.0)))
    for k in range(6):  # bones near the inner edge, leaving the fight area clear
        a = rng.uniform(0, math.tau)
        d = r - rng.uniform(5, 10)
        cx, cy = math.cos(a) * d, math.sin(a) * d
        for j in range(3):
            b = rng.uniform(0, math.tau)
            ln = rng.uniform(1.4, 2.6)
            x, y = cx + rng.uniform(-1.5, 1.5), cy + rng.uniform(-1.5, 1.5)
            c, s = math.cos(b) * ln / 2, math.sin(b) * ln / 2
            g.add(tube([(x - c, y - s, 0.2), (x, y, 0.15), (x + c, y + s, 0.2)], [0.3, 0.15, 0.3], 5), "bone")
        if k % 2 == 0:
            g.blob(rng, (cx, cy, 0.55), 0.75, "bone", (1, 1.25, 0.9), sub=1, lump=0.1)
    a = rng.uniform(0, math.tau)  # a great ribcage
    cx, cy = math.cos(a) * (r - 14), math.sin(a) * (r - 14)
    for j in range(6):
        x = cx + (j - 2.5) * 1.3 * math.cos(a + math.pi / 2)
        y = cy + (j - 2.5) * 1.3 * math.sin(a + math.pi / 2)
        hgt = 3.2 - abs(j - 2.5) * 0.4
        g.add(tube([(x + math.cos(a) * 2.5, y + math.sin(a) * 2.5, -0.2), (x + math.cos(a) * 1.6, y + math.sin(a) * 1.6, hgt),
                    (x, y, hgt + 0.5), (x - math.cos(a) * 1.6, y - math.sin(a) * 1.6, hgt), (x - math.cos(a) * 2.5, y - math.sin(a) * 2.5, -0.2)],
                   [0.25, 0.22, 0.2, 0.22, 0.25], 5), "bone")
    return g


def signpost(V, rng):
    """Two meshes: the post, and the board (the largest part, which carries the sign text)."""
    post = Geo().add(cyl(6, 0.55, 0.45, 11), "plank_dark", M((0, 0, -0.3)))
    post.add(cyl(4, 0.8, 0, 0.6), "plank_dark", M((0, 0, 10.7), (0, 0, math.pi / 4)))
    post.blob(rng, (0.8, 0.5, 0.1), 0.7, "stone", sub=1, lump=0.3)
    post.blob(rng, (-0.6, -0.7, 0.1), 0.5, "stone_dark", sub=1, lump=0.3)
    plaque = [(-6, 6.9), (-5.6, 6.5), (5.6, 6.5), (6, 6.9), (6, 10.1), (5.6, 10.5), (-5.6, 10.5), (-6, 10.1)]
    board = Geo().add(prism(plaque, -0.85, -0.25), "sign_board")
    board.add(box(12.4, 0.2, 0.3), "plank_dark", M((0, -0.55, 6.35)))
    return [("Vale_Signpost", post), ("Vale_Signpost_Board", board)]


# name -> builder. Exported once each; placements() puts them on the map.
BUILDERS = {"Vale_Bridge": bridge, "Vale_Dock": dock, "Vale_ArrivalArch": arrival_arch, "Vale_Arena": arena, "Vale_Signpost": signpost}


def placements(V):
    """[(asset, x, y, rotZ)] in Blender space (ground is y = 0 at all of these)."""
    out = [("Vale_Bridge", V.bridge[0], V.bridge[1], 0.0), ("Vale_ArrivalArch", V.gate[0], V.gate[1], 0.0),
           ("Vale_Arena", V.arena[0][0], V.arena[0][1], 0.0)]
    out += [("Vale_Dock", x, y, 0.0 if x < V.river["x"] else math.pi) for x, y in V.docks]
    out += [("Vale_Signpost", x, y, 0.0) for (x, y), _ in V.signs]
    return out
