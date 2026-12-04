"""Broken column: base, two offset drums, fallen capital beside it."""
from geo import Geo, M, box, cyl


def build(rng):
    g = Geo().add(box(3.2, 3.2, 0.8), "stone_grove_dark", M((0, 0, -0.2)))
    g.add(cyl(8, 1.1, 1.0, 3.2), "stone_grove", M((0, 0, 0.6)))
    g.add(cyl(8, 1.0, 0.95, 2.4), "stone_grove", M((0.1, 0.05, 3.8), (0.06, 0, 0)))
    g.add(cyl(8, 0.97, 0.9, 0.3), "moss_grove", M((0.12, 0.2, 6.15), (0.06, 0, 0)))
    g.add(box(2.6, 2.6, 0.9), "stone_grove_dark", M((2.8, -1.6, -0.2), (0.15, 0.2, 0.4)))
    return g
