"""Bulging wooden barrel with two iron hoops. 3 x 4 x 3."""
from geo import Geo, M, cyl


def build(rng):
    g = Geo().add(cyl(8, 1.3, 1.5, 2), "plank")
    g.add(cyl(8, 1.5, 1.3, 2), "plank", M((0, 0, 2)))
    for z in (0.5, 3.2):
        g.add(cyl(8, 1.42, 1.42, 0.25), "metal", M((0, 0, z)))
    g.add(cyl(8, 1.22, 1.22, 0.05), "plank_dark", M((0, 0, 4)))
    return g
