"""Emberhollow skyline landmarks (HUB_DESIGN.md Part 2, step 3): Clock Tower, Chapel, Windmill, Watchtower.
Same frame as every landmark: base centre at the origin, front on -Y, base at z = 0, 5k triangle budget.
They are for wayfinding and skyline, not enterable (greybox/colliders come with the block fill)."""
import math

from geo import OCTA, Geo, M, box, cyl


def _lm():
    from hub import landmarks as L
    return L


def pyramid(g, w, h, col, z, x=0, y=0):
    """Square pyramid of base width w (axis aligned) from height z."""
    g.add(cyl(4, w / math.sqrt(2), 0, h), col, M((x, y, z), (0, 0, math.pi / 4)))


def clock_face(g, m, z, r=5.4):
    """Lit clock on the wall whose outside is m's local -y."""
    g.add(cyl(16, r + 0.8, r + 0.8, 0.5), "metal", m @ M((0, 0.1, z), (math.pi / 2, 0, 0)))
    g.add(cyl(16, r, r, 0.5), "glow_window", m @ M((0, -0.2, z), (math.pi / 2, 0, 0)))
    for k in range(12):
        a = k / 12 * math.tau
        g.add(OCTA, "metal", m @ M((math.sin(a) * (r - 0.9), -0.9, z + math.cos(a) * (r - 0.9)), s=0.28))
    g.add(box(0.5, 0.4, r - 1.2), "metal", m @ M((0, -0.9, z)))
    g.add(box(0.6, 0.4, r - 2.2), "metal", m @ M((0, -1.0, z), (0, math.radians(110), 0)))
    g.add(OCTA, "sq_gold", m @ M((0, -1.1, z), s=0.5))


def clock_tower(rng):
    L = _lm()
    g = Geo()
    w, h1, h2 = 18, 52, 14
    g.add(box(w + 2, w + 2, 3), "stone_dark")
    g.add(box(w, w, h1), "stone_light", M((0, 0, 3)))
    for z in (14, 28, 42):
        g.add(box(w + 1, w + 1, 1.1), "stone", M((0, 0, z)))
    for sx in (-1, 1):  # corner buttresses
        for sy in (-1, 1):
            g.add(box(3, 3, 44), "stone", M((sx * w / 2, sy * w / 2, 3)))
            pyramid(g, 3.6, 4, "stone_dark", 47, sx * w / 2, sy * w / 2)
    for side, (m, ln) in L.sides(w, w).items():
        mm = L.face(m)
        for z in (20, 34):
            L.window(g, 0, 1.8, z, z + 6, mm, None, "stone_dark", pane_y=-0.8)
    fm = L.face(L.sides(w, w)["front"][0])
    L._door(g, fm, 0, "plank_dark", 5.6, 9)
    g.add(box(8, 3, 0.6), "stone_light", M((0, -w / 2 - 1.8, 3)))
    zb = 3 + h1
    g.add(box(w + 3, w + 3, 1.4), "timber", M((0, 0, zb)))
    g.add(box(w - 1, w - 1, h2), "plaster_yellow", M((0, 0, zb + 1.4)))
    for side, (m, ln) in L.sides(w - 1, w - 1).items():
        clock_face(g, L.face(m), zb + 1.4 + h2 / 2)
    g.add(box(w + 2.4, w + 2.4, 1.2), "timber", M((0, 0, zb + 1.4 + h2)))
    pyramid(g, w + 4.6, 22, "roof_teal", zb + 2.6 + h2)
    zt = zb + 2.6 + h2 + 22
    g.add(cyl(6, 0.45, 0.45, 6), "sq_gold", M((0, 0, zt - 0.5)))
    g.add(OCTA, "sq_gold", M((0, 0, zt + 5.2), s=1.1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            g.add(cyl(6, 0.5, 0.5, 2.6), "metal", M((sx * (w / 2 + 0.5), sy * (w / 2 + 0.5), zb + 1.4 + h2 + 1.2)))
            L.lantern(g, sx * (w / 2 + 0.5), sy * (w / 2 + 0.5), zb + 1.4 + h2 + 3.2, 1.0)
    return [("Hub_ClockTower", g)]


def chapel(rng):
    L = _lm()
    g = Geo()
    w, d, h = 22, 36, 14
    g.add(box(w + 1.5, d + 1.5, 1.2), "stone_dark")
    g.add(box(w, d, h), "plaster", M((0, 0, 1.2)))
    for side, (m, ln) in L.sides(w, d).items():
        mm = L.face(m)
        if side in ("left", "right"):
            for x in (-11, 0, 11):
                L.window(g, x, 2.8, 5, 13.5, mm, None, "stone_light", pane_y=-0.8)
        for x in (-ln / 2 + 0.2, ln / 2 - 0.2):  # buttresses
            g.add(box(1.6, 1.6, h), "stone", mm @ M((x, -0.7, 1.2)))
    L.gable_roof(g, w, d, h + 1.2, 12, "roof_slate", "plaster", over=1.8)
    tw, y0 = 14, -d / 2 - 3
    g.add(box(tw, tw, 36), "stone_light", M((0, y0, 1.2)))
    for z in (14, 27):
        g.add(box(tw + 1, tw + 1, 1.1), "stone", M((0, y0, z)))
    tm = L.face(L.sides(tw, tw)["front"][0]) @ M((0, 0, 0))
    tm = M((0, y0, 0)) @ tm
    L._door(g, tm, 0, "plank_dark", 5.2, 9)
    g.add(box(8, 3, 0.6), "stone_light", M((0, y0 - tw / 2 - 1.8, 1.2)))
    g.add(cyl(16, 3.8, 3.8, 0.5), "glow_window", tm @ M((0, -0.2, 22), (math.pi / 2, 0, 0)))  # rose window
    g.add(cyl(16, 4.6, 4.6, 0.4), "stone_dark", tm @ M((0, 0.1, 22), (math.pi / 2, 0, 0)))
    for k in range(8):
        a = k / 8 * math.tau
        g.add(OCTA, "stone_dark", tm @ M((math.sin(a) * 2.2, -0.7, 22 + math.cos(a) * 2.2), s=0.3))
    for side, (m, ln) in L.sides(tw, tw).items():  # belfry louvres
        L.window(g, 0, 3, 31, 36, M((0, y0, 0)) @ L.face(m), None, "stone", pane_y=-0.8)
    g.add(box(tw + 1.8, tw + 1.8, 1.2), "timber", M((0, y0, 37.2)))
    g.add(cyl(8, 9.6, 0, 30), "roof_slate", M((0, y0, 38.4), (0, 0, math.pi / 8)))
    for sx in (-1, 1):
        for sy in (-1, 1):
            g.add(cyl(4, 1.8, 0, 6), "stone_dark", M((sx * 6.6, y0 + sy * 6.6, 37.2), (0, 0, math.pi / 4)))
    g.add(box(0.5, 0.5, 6), "sq_gold", M((0, y0, 67.4)))  # cross
    g.add(box(3, 0.5, 0.5), "sq_gold", M((0, y0, 71.2)))
    g.add(OCTA, "glow_window", M((0, y0 - 7.4, 33), s=0.6))
    return [("Hub_Chapel", g)]


def windmill(rng):
    L = _lm()
    g = Geo()
    g.add(cyl(14, 12.6, 12.0, 3), "stone_dark")
    g.add(cyl(14, 12, 10.6, 13), "stone_light", M((0, 0, 3)))
    g.add(cyl(14, 10.6, 8.6, 20), "plaster_yellow", M((0, 0, 16)))
    for z in (8, 20, 30):
        g.add(cyl(14, 11.2 - z * 0.08, 11.2 - z * 0.08, 0.8), "timber", M((0, 0, z)))
    g.add(box(5, 0.6, 8.5), "plank_dark", M((0, -11.8, 3)))  # door
    g.add(box(6.4, 0.7, 0.8), "timber", M((0, -11.9, 11.5)))
    g.add(box(6, 3, 0.6), "stone_light", M((0, -13, 3)))
    for z, x in ((18, 0), (25, -4), (25, 4)):
        L.window(g, x, 2.4, z, z + 3.6, M((0, -9.2, 0)), "roof_teal", pane_y=0, frame="timber")
    g.add(cyl(14, 10.4, 10.4, 0.8), "timber", M((0, 0, 36)))  # gallery floor
    for k in range(14):
        a = k / 14 * math.tau
        g.add(box(0.4, 0.4, 2.4), "timber", M((math.cos(a) * 10.4, math.sin(a) * 10.4, 36.8)))
    g.add(cyl(14, 9.2, 0, 11), "roof_tile", M((0, 0, 36.8)))
    g.add(cyl(8, 0.6, 0.6, 5), "metal", M((0, 0, 47)))
    hub = M((0, -9.6, 42))
    g.add(cyl(10, 2, 1.4, 3.2), "metal", hub @ M((0, 0.6, 0), (math.pi / 2, 0, 0)))
    for k in range(4):
        arm = hub @ M((0, -1.4, 0), (0, math.radians(30 + 90 * k), 0))
        g.add(box(0.9, 0.9, 36), "timber", arm @ M((0, 0, -4)))
        for r in range(7):
            g.add(box(0.5, 0.5, 0.5), "timber", arm @ M((0, 0.3, 4 + r * 4.4)))
        g.add(box(5.6, 0.3, 21), "sq_cream", arm @ M((3.2, 0.6, 6)))
        g.add(box(0.7, 0.8, 22), "timber", arm @ M((6.2, 0.3, 6)))
        for z in (9, 14, 19, 24):
            g.add(box(5.8, 0.5, 0.4), "timber", arm @ M((3.2, 0.5, z)))
    return [("Hub_Windmill", g)]


def watchtower(rng):
    L = _lm()
    g = Geo()
    w, h = 14, 46
    g.add(box(w + 4, w + 4, 4), "stone_dark")
    g.add(box(w, w, h), "stone", M((0, 0, 4)))
    for z in (16, 30):
        g.add(box(w + 1, w + 1, 1), "stone_dark", M((0, 0, z)))
    for side, (m, ln) in L.sides(w, w).items():
        mm = L.face(m)
        for z in (12, 24, 36):
            L.window(g, 0, 1.4, z, z + 5, mm, None, "stone_dark", pane_y=-0.8)
    fm = L.face(L.sides(w, w)["front"][0])
    L._door(g, fm, 0, "plank_dark", 4.4, 7.5)
    zp = 4 + h
    g.add(box(w + 5, w + 5, 1.4), "timber", M((0, 0, zp)))
    for k in range(5):  # merlons round the platform edge
        for s in (-1, 1):
            x = -(w + 5) / 2 + 1 + k * (w + 3) / 4
            g.add(box(2.2, 1.6, 2.2), "stone", M((x, s * (w + 5) / 2 - s * 0.8, zp + 1.4)))
            g.add(box(1.6, 2.2, 2.2), "stone", M((s * (w + 5) / 2 - s * 0.8, x, zp + 1.4)))
    for sx in (-1, 1):
        for sy in (-1, 1):
            g.add(box(1.2, 1.2, 8), "timber", M((sx * 5.6, sy * 5.6, zp + 1.4)))
    g.add(cyl(8, 11.5, 0, 11), "roof_plum", M((0, 0, zp + 9.4), (0, 0, math.pi / 8)))
    g.add(box(w - 2, 0.6, 3.4), "plank_dark", M((0, -6.6, zp + 1.4)))  # lookout rail boards
    g.add(box(0.5, 0.5, 14), "timber", M((8.4, -8.4, zp)))  # banner pole + banner
    g.add(box(0.3, 5, 3.4), "banner", M((8.4, -10.6, zp + 9.6)))
    g.blob(rng, (-8.4, -8.4, zp + 3.6), 1.2, "glow_fire", sub=1, lump=0.05)  # signal fire
    g.add(cyl(6, 1.4, 1.0, 2.2), "metal", M((-8.4, -8.4, zp + 1.4)))
    return [("Hub_Watchtower", g)]


BUILDERS = {"Hub_ClockTower": (clock_tower, 5000), "Hub_Chapel": (chapel, 5000),
            "Hub_Windmill": (windmill, 5000), "Hub_Watchtower": (watchtower, 5000)}
