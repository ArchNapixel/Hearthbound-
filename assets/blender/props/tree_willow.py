"""Willow: leans toward +X (scatter turns +X to face the water), weeping strands. ~19 studs."""
import math

from geo import Geo, by_height, tube


def build(rng):
    g = Geo()
    g.add(tube([(0, 0, -0.3), (0.8, 0, 5), (2.6, 0.2, 10), (4.5, 0, 13)], [1.4, 1.1, 0.8, 0.6], 7), "bark")
    leaf = by_height(4, 19, ["willow_dark", "willow_dark", "willow", "willow"])
    g.blob(rng, (4.5, 0, 15), 5.5, leaf, (1.2, 1.2, 0.6))
    for i in range(10):
        a = i / 10 * math.tau + rng.uniform(-0.2, 0.2)
        r = rng.uniform(4.5, 6.2)
        c = (4.5 + math.cos(a) * r, math.sin(a) * r, rng.uniform(9, 11))
        g.blob(rng, c, 1.3, leaf, (0.8, 0.8, 3.4), lump=0.1)
    return g
