"""Low garden wall 10 long (x), 3 high, with a cat sitting on it."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    g.add(box(10, 1.6, 3), mixed(rng, ["stone", "stone_light"]))
    g.add(box(10.6, 2.2, 0.5), "stone_dark", M((0, 0, 3)))
    for k in range(5):
        g.add(box(1.8, 1.7, 0.1), "stone_dark", M((-4 + k * 2, 0, 1.5)))
    g.blob(rng, (2.4, 0, 4.4), 0.8, "flower_orange", (1, 1.2, 1), sub=1, lump=0.05)
    g.blob(rng, (2.4, -0.7, 5.3), 0.5, "flower_orange", sub=1, lump=0.05)
    for s in (-1, 1):
        g.add(cyl(3, 0.22, 0, 0.5), "flower_orange", M((2.4 + s * 0.25, -0.7, 5.6)))
    g.add(box(0.2, 1.4, 0.2), "flower_orange", M((2.9, 0.9, 3.9), (0.4, 0, 0.3)))
    return g
