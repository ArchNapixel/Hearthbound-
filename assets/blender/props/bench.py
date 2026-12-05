"""Wooden park bench with a backrest; front (seat edge) faces -Y. 7 x 3 x 3."""
from geo import Geo, M, box


def build(rng):
    g = Geo()
    for x in (-3, 3):
        g.add(box(0.4, 2.4, 1.5), "metal", M((x, 0, 0)))
        g.add(box(0.4, 0.4, 1.6), "metal", M((x, 1.0, 1.5), (-0.15, 0, 0)))
    for y in (-0.8, 0, 0.8):
        g.add(box(7, 0.7, 0.25), "plank", M((0, y, 1.5)))
    for z in (2.1, 2.7):
        g.add(box(7, 0.25, 0.45), "plank", M((0, 1.2, z), (-0.15, 0, 0)))
    return g
