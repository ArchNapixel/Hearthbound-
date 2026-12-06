"""Dovecote on a post: 8 high, box 3.4 wide with a pointed roof, perches and doves."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    g.add(box(0.9, 0.9, 8), "timber")
    g.add(box(3.6, 3.6, 3), "plank", M((0, 0, 8)))
    for k in range(3):
        g.add(box(0.8, 0.3, 0.8), "timber_dark", M((-1.0 + k * 1.0, -1.85, 9.1)))
        g.add(box(0.3, 0.8, 0.2), "timber", M((-1.0 + k * 1.0, -2.3, 8.7)))
    g.add(cyl(4, 3.4, 0, 2.6), "roof_tile", M((0, 0, 11), (0, 0, math.pi / 4)))
    g.add(box(4.6, 4.6, 0.5), "timber", M((0, 0, 7.6)))
    for x, y in ((-1.6, -2.6), (0.6, -2.3), (1.7, 2.0)):
        g.blob(rng, (x, y, 8.4), 0.45, "white", (1, 1.3, 0.9), sub=1, lump=0.05)
    g.blob(rng, (0.4, 0, 13.9), 0.5, "white", (1, 1.3, 0.9), sub=1, lump=0.05)
    return g
