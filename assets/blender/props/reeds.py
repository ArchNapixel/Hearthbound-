"""Reeds and cattails for the waterline."""
import math

from geo import Geo, M, blade, cyl


def build(rng):
    g = Geo()
    for i in range(11):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0, 1.6)
        g.add(blade(0.45, rng.uniform(3.5, 5.5), rng.uniform(-0.5, 0.5)), rng.choice(["reed", "reed", "grass_dark"]),
              M((math.cos(a) * r, math.sin(a) * r, -0.5), (0, 0, rng.uniform(0, math.tau))))
    for i in range(4):
        a = rng.uniform(0, math.tau)
        x, y, h = math.cos(a) * 1.0, math.sin(a) * 1.0, rng.uniform(4.5, 6)
        g.add(cyl(4, 0.08, 0.08, h, caps=False), "reed", M((x, y, -0.5)))
        g.add(cyl(6, 0.3, 0.3, 1.1), "cattail", M((x, y, h - 0.9)))
    return g
