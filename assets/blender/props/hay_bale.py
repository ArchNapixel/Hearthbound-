"""Round hay bale lying on its side (axis X), two rope bands, darker spiral ends."""
import math

from geo import Geo, M, cyl

ENDS = lambda vs: "hay_dark" if all(abs(v[0]) > 1.55 for v in vs) else "hay"  # noqa: E731


def build(rng):
    g = Geo().add(cyl(10, 1.9, 1.9, 3.2), ENDS, M((-1.6, 0, 1.9), (0, math.pi / 2, 0)))
    for x in (-0.9, 0.9):
        g.add(cyl(10, 1.95, 1.95, 0.25), "rope", M((x - 0.12, 0, 1.9), (0, math.pi / 2, 0)))
    return g
