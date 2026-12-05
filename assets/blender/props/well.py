"""Roofed stone well: round wall, two timber posts, terracotta gable roof, crank and bucket. 7 x 9 x 7."""
import math

from geo import Geo, M, box, cyl, prism
from hub.landmarks import ccw, ring_wall


def build(rng):
    g = Geo()
    ring_wall(g, 2.4, 3.3, 0, 2.6, lambda vs: rng.choice(["stone", "stone_light", "stone"]), 10)
    ring_wall(g, 2.3, 3.5, 2.6, 3.0, "stone_light", 10)
    g.add(cyl(10, 2.4, 2.4, 0.2), "lake_water", M((0, 0, 1.6)))
    for x in (-3, 3):
        g.add(box(0.6, 0.6, 7), "timber", M((x, 0, 0)))
    g.add(cyl(6, 0.3, 0.3, 6.4), "plank_dark", M((-3.2, 0, 5.2), (0, math.pi / 2, 0)))  # windlass
    g.add(box(0.2, 0.2, 1.2), "metal", M((3.4, 0, 4.6)))
    g.add(box(0.2, 0.2, 2.4), "rope", M((0, 0, 2.9)))
    g.add(cyl(6, 0.6, 0.5, 0.9), "plank", M((0, 0, 2.9)))
    for s in (-1, 1):
        g.add(prism(ccw([(0, 9), (s * 4.2, 6.6), (s * 4.2, 7.0), (0, 9.4)]), -3.8, 3.8), "roof_tile", M(r=(0, 0, math.pi / 2)))
    g.add(prism(ccw([(-3, 7), (3, 7), (0, 9)]), -0.2, 0.2), "timber")
    return g
