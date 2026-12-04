"""Dead tree for the black lake's edge: pale, twisted, bare forked branches. ~16 studs."""
import math

from geo import Geo, tube


def build(rng):
    g = Geo()
    g.add(tube([(0, 0, -0.3), (0.6, 0.3, 4), (-0.2, 0.5, 9), (0.4, 0, 13)], [1.2, 0.9, 0.6, 0.3], 6), "bark_pale")
    for a, h in ((0.4, 7), (2.5, 9), (4.3, 11), (1.6, 12)):
        mid = (math.cos(a) * 2.5, math.sin(a) * 2.5, h + 2)
        g.add(tube([(0, 0.3, h), mid, (math.cos(a) * 4.5, math.sin(a) * 4.5, h + 5)], [0.45, 0.3, 0.12], 5), "bark_pale")
        g.add(tube([mid, (math.cos(a + 0.7) * 4, math.sin(a + 0.7) * 4, h + 3)], [0.25, 0.1], 4), "bark_pale")
    return g
