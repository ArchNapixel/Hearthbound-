"""Washing line, 20 long along x: a pole at each end (9 high) with a sagging line and clothes. Stands in the
stoop zone either side of a lane and spans it overhead."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    for x in (-10, 10):
        g.add(box(0.8, 0.8, 10), "timber", M((x, 0, 0)))
        g.add(box(0.5, 0.5, 1.6), "timber", M((x, 0, 9.4), (0, 0.7 * (1 if x < 0 else -1), 0)))
    xs = [-10 + i * 2.5 for i in range(9)]
    z = lambda x: 9.6 - 1.3 * math.cos(x / 10 * math.pi / 2)  # noqa: E731
    g.add(tube([(x, 0, z(x)) for x in xs], [0.08] * 9, 3), "rope")
    cols = ["sq_cream", "flower_blue", "banner", "awning_gold", "plaster_peach", "roof_teal", "leaf_bright", "roof_plum"]
    x = -8.6
    while x < 8.5:
        w = rng.uniform(1.6, 2.6)
        h = rng.uniform(2.2, 3.6)
        g.add(box(w, 0.12, h), rng.choice(cols), M((x + w / 2, 0, z(x) - h)))
        x += w + rng.uniform(0.5, 1.2)
    return g
