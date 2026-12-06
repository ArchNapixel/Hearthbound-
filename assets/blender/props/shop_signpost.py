"""Free-standing shop sign: a post with an arm and a hanging board, 10 high. The board is two-sided."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    g.add(box(0.7, 0.7, 10), "timber")
    g.add(box(0.5, 5, 0.5), "timber", M((0, -2.6, 9)))
    g.add(box(0.2, 0.2, 1.6), "rope", M((0, -4.6, 7.5)))
    g.add(box(0.4, 3.4, 2.6), "plank", M((0, -3.0, 5.2)))
    for s in (-1, 1):
        g.add(OCTA, rng.choice(["apple", "honey", "flower_blue", "sq_gold"]), M((s * 0.3, -3.0, 6.5), s=0.8))
    g.add(box(1.8, 1.8, 0.8), "stone", M((0, 0, 0)))
    return g
