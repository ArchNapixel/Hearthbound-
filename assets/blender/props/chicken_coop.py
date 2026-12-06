"""Chicken coop on legs with a ramp and a few hens: 6 x 5, 5 high."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    for sx in (-1, 1):
        for sy in (-1, 1):
            g.add(box(0.5, 0.5, 1.6), "timber", M((sx * 2.4, sy * 1.8, 0)))
    g.add(box(6, 4.6, 2.6), "plank", M((0, 0, 1.6)))
    g.add(box(1.2, 0.3, 1.4), "timber_dark", M((1.6, -2.35, 2.0)))
    g.add(box(1.3, 3.2, 0.2), "wood_light", M((1.6, -3.6, 1.2), (0.45, 0, 0)))
    g.add(box(7, 5.6, 0.4), "roof_tile", M((0, 0, 4.2), (0, 0.18, 0)))
    g.add(box(7, 5.6, 0.4), "roof_tile", M((0, 0, 4.2), (0, -0.18, 0)))
    for x, y in ((-1.4, -4.2), (0.4, -5.0), (3.2, -2.6)):
        g.blob(rng, (x, y, 0.6), 0.6, mixed(rng, ["sq_cream", "apple", "hay_dark"]), (1, 1.3, 1), sub=1, lump=0.05)
        g.add(OCTA, "flower_orange", M((x, y - 0.7, 0.8), s=0.18))
    return g
