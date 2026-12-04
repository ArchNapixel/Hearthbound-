"""Tall craggy rock for the valley borders. ~20 studs."""
from geo import Geo, by_height


def build(rng):
    col = by_height(0, 20, ["cliff_0", "cliff_1", "cliff_1", "cliff_2"])
    g = Geo().blob(rng, (0, 0, 5), 7, col, (1, 0.9, 0.9), lump=0.2)
    g.blob(rng, (1.5, -0.8, 13), 5, col, (0.9, 0.8, 1.2), lump=0.25)
    return g.blob(rng, (-5, 3, 2.5), 3.5, col, lump=0.25)
