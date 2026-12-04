"""Lily pads with one blossom; placed on the water surface."""
import math

from geo import OCTA, Geo, M, cyl


def build(rng):
    g = Geo()
    for x, y, r in ((0, 0, 1.4), (2.2, 0.8, 1.0), (0.6, -2.0, 0.9)):
        g.add(cyl(9, r, r, 0.1), "lily", M((x, y, 0), (0, 0, rng.uniform(0, math.tau))))
    g.add(OCTA, "flower_pink", M((0.2, 0.1, 0.35), s=(0.5, 0.5, 0.35)))
    return g
