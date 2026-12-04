"""Wildflower patch (Meadow accent: yellow and white heads on short stems)."""
import math

from geo import OCTA, Geo, M, blade


def build(rng):
    g = Geo()
    for i in range(14):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0, 2.6)
        x, y = math.cos(a) * r, math.sin(a) * r
        h = rng.uniform(1.0, 1.8)
        g.add(blade(0.25, h, 0), "grass", M((x, y, 0), (0, 0, rng.uniform(0, math.tau))))
        g.add(OCTA, rng.choice(["flower_yellow", "flower_yellow", "flower_white"]), M((x, y, h), s=(0.6, 0.6, 0.35)))
    for i in range(5):
        a = rng.uniform(0, math.tau)
        g.add(blade(0.5, rng.uniform(0.8, 1.3), 0.2), "grass_dark", M((math.cos(a) * 1.2, math.sin(a) * 1.2, 0), (0, 0, a)))
    return g
