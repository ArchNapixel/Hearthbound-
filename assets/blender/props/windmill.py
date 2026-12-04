"""Windmill silhouette for the Meadow border hills; sails face -Y (south). ~26 studs."""
import math

from geo import Geo, M, box, cyl


def build(rng):
    g = Geo().add(cyl(8, 4.2, 3.0, 16), lambda vs: "stone" if min(v[2] for v in vs) < 1 else "stone_light")
    g.add(cyl(8, 3.6, 0, 5), "roof", M((0, 0, 16)))
    g.add(box(1.6, 0.4, 2.8), "plank_dark", M((0, -4.0, 0)))
    g.add(cyl(6, 0.6, 0.6, 1.6), "plank_dark", M((0, -3.0, 16.5), (math.pi / 2, 0, 0)))
    for i in range(4):
        a = i * math.pi / 2 + 0.3
        m = M((0, -4.7, 16.5), (0, a, 0))
        g.add(box(0.4, 0.3, 11), "plank", m)
        g.add(box(2.6, 0.12, 8.5), "cloth", m @ M((1.5, 0, 2.5)))
    return g
