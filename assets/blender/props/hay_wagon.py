"""Hay wagon: 12 long (y), 6 wide, load of hay 8 high, shafts toward -y."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    g.add(box(6, 11, 0.6), "plank_dark", M((0, 1, 2.4)))
    for s in (-1, 1):
        g.add(box(0.5, 11, 2), "plank", M((s * 2.8, 1, 3.0)))
        wheel(g, s * 3.4, 3.5, 2.2, 2.2, 0.6)
        wheel(g, s * 3.4, -1.5, 1.8, 1.8, 0.6)
    g.add(box(6, 0.5, 2), "plank", M((0, 6.3, 3.0)))
    g.add(box(6, 0.5, 2), "plank", M((0, -4.3, 3.0)))
    g.add(box(0.4, 0.4, 0.4), "metal", M((0, 1, 1.8)))
    for s in (-1, 1):
        g.add(box(0.4, 6, 0.4), "timber", M((s * 1.0, -7.4, 2.4), (0.1, 0, 0)))
    for k in range(5):
        g.blob(rng, (rng.uniform(-1.2, 1.2), -2.4 + k * 2.3, 4.6 + rng.uniform(0, 1.3)), rng.uniform(2.2, 2.8), mixed(rng, ["hay", "hay", "hay_dark"]), (1.2, 1, 0.9), sub=1, lump=0.2)
    return g
