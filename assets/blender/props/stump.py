"""Tree stump with rings and roots."""
import math

from geo import Geo, M, cyl, tube


def build(rng):
    g = Geo().add(cyl(8, 1.7, 1.5, 1.6), lambda vs: "wood_light" if min(v[2] for v in vs) > 1.5 else "bark")
    for a in (0.5, 2.2, 4.0, 5.4):
        g.add(tube([(math.cos(a), math.sin(a), 0.8), (math.cos(a) * 2.6, math.sin(a) * 2.6, -0.2)], [0.5, 0.25], 5), "bark_dark")
    return g
