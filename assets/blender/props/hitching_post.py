"""Hitching rail: two posts with a rail and iron rings, 8 long (x), 4 high."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    for x in (-3.6, 3.6):
        g.add(box(0.8, 0.8, 4), "timber", M((x, 0, 0)))
        g.add(OCTA, "sq_gold", M((x, -0.5, 4.2), s=0.3))
    g.add(box(8, 0.5, 0.6), "wood_light", M((0, 0, 3)))
    for x in (-1.5, 1.5):
        g.add(cyl(8, 0.5, 0.5, 0.15), "metal", M((x, -0.35, 2.2), (math.pi / 2, 0, 0)))
    return g
