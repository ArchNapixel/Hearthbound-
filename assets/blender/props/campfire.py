"""Campfire site: stone ring, crossed logs, ash and glowing embers (-> Neon)."""
import math

from geo import Geo, M, by_height, cyl


def build(rng):
    g = Geo().add(cyl(10, 2.0, 2.0, 0.08), "ash")
    for i in range(9):
        a = i / 9 * math.tau
        g.blob(rng, (math.cos(a) * 2.2, math.sin(a) * 2.2, 0.2), 0.55, by_height(0, 0.7, ["stone_dark", "stone"]), lump=0.3)
    for a in (0.3, 1.9, 3.4):
        g.add(cyl(6, 0.3, 0.3, 3.0), "bark", M((-math.cos(a) * 1.4, -math.sin(a) * 1.4, 0.2), (1.2, 0, a + math.pi / 2)))
    g.add(cyl(5, 0.8, 0, 1.6), "glow_fire", M((0, 0, 0.1)))
    g.add(cyl(5, 0.5, 0, 1.1), "glow_fire", M((0.5, 0.3, 0.1), (0, 0, 0.5)))
    return g
