"""Scattered bones and a skull (Old Grove, near the arena)."""
import math

from geo import Geo, M, tube


def build(rng):
    g = Geo()
    for i in range(5):
        a = rng.uniform(0, math.tau)
        x, y, L = rng.uniform(-2, 2), rng.uniform(-2, 2), rng.uniform(1.4, 2.4)
        c, s = math.cos(a) * L / 2, math.sin(a) * L / 2
        g.add(tube([(x - c, y - s, 0.2), (x, y, 0.15), (x + c, y + s, 0.2)], [0.28, 0.14, 0.28], 5), "bone")
    g.blob(rng, (0.6, -0.4, 0.55), 0.7, lambda vs: "bone", (1, 1.25, 0.9), lump=0.1)
    g.blob(rng, (0.6, -1.15, 0.45), 0.25, "claw")
    return g
