"""Stacked logs: bark sides, pale cut ends facing -X. 6 x 3 x 3."""
import math

from geo import Geo, M, cyl



def build(rng):
    g = Geo()
    for z, n in ((0.55, 4), (1.5, 3), (2.4, 2)):
        for i in range(n):
            y = (i - (n - 1) / 2) * 1.05
            g.add(cyl(6, 0.55, 0.55, 5.6 + rng.uniform(-0.3, 0.3)), lambda vs: rng.choice(["bark", "bark_dark"]),
                  M((-2.8 + rng.uniform(-0.2, 0.2), y, z), (0, math.pi / 2, 0)))
            g.add(cyl(6, 0.45, 0.45, 0.06), "wood_light", M((-2.86, y, z), (0, math.pi / 2, 0)))
    return g
