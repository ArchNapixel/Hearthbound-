"""Round bush, three soft lobes."""
from geo import Geo, by_height


def build(rng):
    col = by_height(0, 4, ["leaf_dark", "leaf", "leaf"])
    g = Geo().blob(rng, (0, 0, 1.6), 2.2, col, (1, 1, 0.8))
    g.blob(rng, (1.8, 0.6, 1.2), 1.6, col)
    return g.blob(rng, (-1.4, 1.2, 1.1), 1.5, col)
