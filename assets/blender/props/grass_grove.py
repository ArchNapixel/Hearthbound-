"""Old Grove grass: darker, taller and sparser."""
import math

from geo import Geo, M, blade


def build(rng):
    g = Geo()
    for i in range(7):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0, 0.9)
        g.add(blade(0.5, rng.uniform(1.8, 3.0), rng.uniform(-0.4, 0.4)), rng.choice(["grass_grove", "grass_grove", "moss_grove"]),
              M((math.cos(a) * r, math.sin(a) * r, 0), (rng.uniform(-0.3, 0.3), 0, rng.uniform(0, math.tau))))
    return g
