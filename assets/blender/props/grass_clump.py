"""Grass clump: nine blades of mixed height."""
import math

from geo import Geo, M, blade


def build(rng):
    g = Geo()
    for i in range(9):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0, 0.8)
        g.add(blade(0.5, rng.uniform(1.2, 2.3), rng.uniform(-0.3, 0.3)), rng.choice(["grass", "grass", "grass_dark", "leaf_bright"]),
              M((math.cos(a) * r, math.sin(a) * r, 0), (rng.uniform(-0.25, 0.25), 0, rng.uniform(0, math.tau))))
    return g
