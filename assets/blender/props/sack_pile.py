"""Grain sacks slumped together, tied tops. 4 x 2 x 4."""
from geo import Geo, M, cyl


def build(rng):
    g = Geo()
    for x, y, z, r in ((-1.0, 0.4, 0.8, 1.0), (0.9, 0.5, 0.8, 1.0), (0, -0.6, 0.75, 0.95), (0.1, 0.3, 2.0, 0.85)):
        g.blob(rng, (x, y, z), r, rng.choice(["cloth", "hay", "cloth"]), (1, 0.9, 0.85), sub=1, lump=0.12)
        g.add(cyl(5, 0.3, 0.2, 0.5), "rope", M((x, y, z + r * 0.75)))
    return g
