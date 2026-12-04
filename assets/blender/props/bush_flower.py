"""Flowering bush (Meadow accent: white and yellow blossoms)."""
import math

from geo import OCTA, Geo, M, by_height


def build(rng):
    col = by_height(0, 4, ["leaf_dark", "leaf", "leaf_bright"])
    g = Geo().blob(rng, (0, 0, 1.5), 2.2, col, (1.1, 1, 0.75))
    g.blob(rng, (1.6, -0.8, 1.1), 1.5, col)
    for i in range(10):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(1.2, 2.3)
        g.add(OCTA, rng.choice(["flower_white", "flower_yellow"]), M((math.cos(a) * r, math.sin(a) * r, rng.uniform(1.8, 3.0)), s=0.35))
    return g
