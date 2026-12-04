"""Boulder pair, chunky and soft."""
from geo import Geo, by_height


def build(rng):
    col = by_height(-0.5, 7, ["stone_dark", "stone", "stone", "stone_light"])
    g = Geo().blob(rng, (0, 0, 2.2), 4, col, (1.15, 1, 0.8), lump=0.2)
    return g.blob(rng, (3.6, 1.8, 1.0), 2.2, col, (1, 1.1, 0.75), lump=0.25)
