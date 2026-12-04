"""Red-capped mushroom cluster with white spots."""
import math

from geo import OCTA, Geo, M, cyl


def build(rng):
    g = Geo()
    for x, y, h, r in ((0, 0, 1.6, 1.0), (1.2, 0.5, 1.0, 0.7), (-0.8, 0.9, 0.8, 0.55), (0.4, -1.1, 1.2, 0.75)):
        g.add(cyl(6, r * 0.32, r * 0.25, h), "stem", M((x, y, 0)))
        cap = rng.choice(["cap_red", "cap_red", "cap_brown"])
        g.add(cyl(8, r, r * 0.55, r * 0.35), cap, M((x, y, h - 0.1)))
        g.add(cyl(8, r * 0.55, 0, r * 0.35), cap, M((x, y, h - 0.1 + r * 0.35)))
        if cap == "cap_red":
            a = rng.uniform(0, math.tau)
            g.add(OCTA, "flower_white", M((x + math.cos(a) * r * 0.5, y + math.sin(a) * r * 0.5, h + r * 0.35), s=0.15))
    return g
