"""Two-wheeled hand cart with a load of sacks and crates. 7 long (y), 4 wide; handles toward -y."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    g.add(box(4, 5, 0.5), "plank", M((0, 0.4, 2.6)))
    for s in (-1, 1):
        g.add(box(0.4, 5, 1.4), "plank_dark", M((s * 1.8, 0.4, 3.0)))
    g.add(box(4, 0.4, 1.4), "plank_dark", M((0, 2.8, 3.0)))
    wheel(g, -2.4, 0.4, 1.8, 1.8)
    wheel(g, 2.4, 0.4, 1.8, 1.8)
    g.add(box(0.5, 0.5, 0.5), "timber", M((0, 0.4, 1.8)))
    for s in (-1, 1):
        g.add(box(0.4, 3.6, 0.4), "timber", M((s * 1.2, -4.0, 2.7), (0.12, 0, 0)))
    g.add(box(2.6, 0.4, 0.4), "timber", M((0, -5.7, 2.9)))
    g.add(box(2, 2, 1.8), "plank", M((-0.8, 1.4, 3.1)))
    g.blob(rng, (1.0, 0.2, 4.0), 1.3, mixed(rng, ["cloth", "hay"]), (1, 1.3, 0.9), sub=1)
    g.blob(rng, (0.8, 2.0, 4.0), 1.1, "cloth", (1, 1, 0.9), sub=1)
    return g
