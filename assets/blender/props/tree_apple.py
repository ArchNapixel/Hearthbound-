"""Apple tree: short, round and bright, with red apples. ~15 studs."""
import math

from geo import OCTA, Geo, M, by_height, tube


def build(rng):
    g = Geo()
    g.add(tube([(0, 0, 0), (0.4, 0.2, 4), (0.2, 0.1, 7)], [1.2, 0.9, 0.7], 6), "bark")
    for a in (1.0, 3.3, 5.2):
        g.add(tube([(0.2, 0.1, 6), (math.cos(a) * 3, math.sin(a) * 3, 8.5)], [0.5, 0.3], 5), "bark")
    leaf = by_height(6, 15, ["leaf", "leaf", "leaf_bright", "leaf_bright"])
    g.blob(rng, (0, 0, 10.5), 5.2, leaf, (1.15, 1.15, 0.75))
    g.blob(rng, (2.2, 1.0, 9), 3.4, leaf)
    g.blob(rng, (-2.0, -1.4, 9.3), 3.2, leaf)
    for i in range(8):
        a = i / 8 * math.tau + rng.uniform(-0.3, 0.3)
        r = rng.uniform(4.2, 5.6)
        g.add(OCTA, "apple", M((math.cos(a) * r, math.sin(a) * r, rng.uniform(7.5, 11)), s=0.6))
    return g
