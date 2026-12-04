"""Meadow / general oak: chunky trunk, soft three-lobe canopy. ~22 studs tall."""
import math

from geo import Geo, by_height, cyl, tube


def build(rng):
    g = Geo()
    g.add(cyl(7, 1.6, 1.0, 11), "bark")
    for a in (0.3, 2.4, 4.3):
        g.add(tube([(math.cos(a), math.sin(a), 1.2), (math.cos(a) * 2.8, math.sin(a) * 2.8, -0.2)], [0.7, 0.35], 5), "bark_dark")
    for a, h in ((0.8, 8), (3.6, 9)):
        g.add(tube([(0, 0, h), (math.cos(a) * 3.2, math.sin(a) * 3.2, h + 3)], [0.6, 0.35], 5), "bark")
    leaf = by_height(10, 22, ["leaf_dark", "leaf", "leaf", "leaf_bright"])
    g.blob(rng, (0, 0, 16.5), 6.5, leaf, (1, 1, 0.8))
    for a in (0.8, 2.9, 4.9):
        g.blob(rng, (math.cos(a) * 4.4, math.sin(a) * 4.4, 13.5 + rng.uniform(0, 2)), 4.3, leaf, (1, 1, 0.85))
    return g
