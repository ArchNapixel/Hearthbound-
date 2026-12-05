"""Intact garden fence, 8 long: two posts, two rails, pickets with pointed tops. 8 x 3 x 1."""
from geo import Geo, M, box, cyl


def build(rng):
    g = Geo()
    for x in (-4, 4):
        g.add(box(0.6, 0.6, 3.2), "plank_dark", M((x, 0, 0)))
    for z in (0.8, 2.2):
        g.add(box(8, 0.25, 0.4), "plank", M((0, 0.3, z)))
    for k in range(7):
        x = -3 + k
        g.add(box(0.5, 0.15, 2.4), "plank", M((x, 0.0, 0.2)))
        g.add(cyl(4, 0.35, 0, 0.4), "plank", M((x, 0.0, 2.6), (0, 0, 0.785)))
    return g
