"""Town flagpole: stone base, 24-high pole, banner and a gold ball."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    g.add(cyl(8, 2.2, 1.6, 1.6), "stone")
    g.add(cyl(6, 0.35, 0.25, 24), "metal", M((0, 0, 1.4)))
    g.add(OCTA, "sq_gold", M((0, 0, 25.6), s=0.6))
    g.add(box(0.15, 6, 3.6), "banner", M((0, -3.2, 20)))
    g.add(box(0.2, 6.2, 0.4), "sq_gold", M((0, -3.2, 23.6)))
    g.add(box(0.2, 5, 0.3), "sq_gold", M((0, -3.0, 20.1)))
    return g
