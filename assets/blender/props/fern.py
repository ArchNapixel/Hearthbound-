"""Fern: eight arching fronds."""
import math

from geo import Geo, M, blade


def build(rng):
    g = Geo()
    for i in range(8):
        a = i / 8 * math.tau + rng.uniform(-0.2, 0.2)
        g.add(blade(1.1, rng.uniform(2.6, 3.6), 0.6), rng.choice(["fern", "fern", "grass_dark"]), M(r=(0.9, 0, a)))
    return g
