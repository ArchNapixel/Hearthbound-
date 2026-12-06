"""Ladder leaning on a wall at +y: 9 long, tilted 12 degrees."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    for s in (-1, 1):
        g.add(box(0.4, 0.4, 9), "timber", M((s * 1.0, 0, 0), (-0.21, 0, 0)))
    for k in range(8):
        z = 0.8 + k * 1.0
        g.add(box(2.0, 0.3, 0.3), "wood_light", M((0, 0.21 * z, z)))
    return g
