"""Stone/wood water trough on posts, 8 long (x), 3 high."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    g.add(box(8, 2.6, 1.8), "plank_dark", M((0, 0, 1.4)))
    g.add(box(7.2, 1.9, 0.2), "river_water", M((0, 0, 3.0)))
    for x in (-3.4, 3.4):
        g.add(box(0.8, 2.8, 1.6), "timber", M((x, 0, 0)))
    g.add(box(0.4, 0.4, 3), "metal", M((0, 1.9, 0)))
    g.add(box(0.4, 1.4, 0.4), "metal", M((0, 1.2, 2.8)))
    return g
