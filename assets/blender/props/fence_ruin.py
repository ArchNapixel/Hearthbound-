"""Ruined farm fence segment: leaning posts, one broken rail. 8 studs long."""
from geo import Geo, M, box


def build(rng):
    g = Geo()
    for x, lean, h in ((-4, 0.08, 3.4), (0, -0.12, 3.0), (4, 0.18, 2.2)):
        g.add(box(0.5, 0.5, h), "plank_dark", M((x, 0, -0.3), (0, lean, rng.uniform(-0.1, 0.1))))
    g.add(box(8.4, 0.25, 0.45), "plank", M((0, 0.3, 2.2), (0, 0.03, 0)))
    g.add(box(4.4, 0.25, 0.45), "plank", M((-2, 0.3, 1.1), (0, -0.04, 0)))
    g.add(box(4.0, 0.25, 0.45), "plank", M((2.6, 0.3, 0.5), (0, 0.38, 0.1)))  # broken rail hanging down
    return g
