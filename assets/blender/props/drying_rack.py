"""Fish / herb drying rack: two A-frames and two rails, 8 long (x), 6 high."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    for x in (-4, 4):
        for s in (-1, 1):
            g.add(box(0.5, 0.5, 6.4), "timber", M((x, s * 1.2, 0), (-0.2 * s, 0, 0)))
    for z in (4.4, 5.6):
        g.add(box(8.8, 0.4, 0.4), "timber", M((0, 0, z)))
    for k in range(7):
        c = rng.choice(["leaf", "stem", "flower_pink", "honey", "hay_dark"])
        g.add(box(0.6, 0.4, rng.uniform(1.4, 2.4)), c, M((-3.6 + k * 1.2, 0, 2.7 + (k % 2) * 1.2)))
    return g
