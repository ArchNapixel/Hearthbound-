"""Rain barrel under a downspout: 3.6 wide, 8 high including the pipe on the +y side (stands against a wall)."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    g.add(cyl(10, 1.7, 1.9, 3.4), "plank_dark")
    for z in (0.5, 2.6):
        g.add(cyl(10, 1.95, 1.95, 0.3), "metal", M((0, 0, z)))
    g.add(cyl(10, 1.5, 1.5, 0.15), "river_water", M((0, 0, 3.3)))
    g.add(box(0.5, 0.5, 8), "metal", M((0, 2.2, 0)))
    g.add(box(0.5, 1.6, 0.5), "metal", M((0, 1.5, 7.6)))
    g.add(box(0.5, 0.5, 0.6), "metal", M((0, 0.8, 3.4)))
    return g
