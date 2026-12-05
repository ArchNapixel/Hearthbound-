"""The farmer's handcart loaded with veg: two spoked wheels, handles to -X. 10 x 6 x 5."""
import math

from geo import Geo, M, box, cyl

VEG = [("apple", 0.5), ("flower_orange", 0.45), ("leaf_bright", 0.7), ("hay", 0.45), ("roof_plum", 0.5)]


def build(rng):
    g = Geo()
    g.add(box(7, 4.4, 0.4), "plank", M((0.5, 0, 2.2)))
    for y in (-2.2, 2.2):
        g.add(box(7, 0.3, 1.4), "plank_dark", M((0.5, y, 2.6)))
    for x in (-3.0, 4.0):
        g.add(box(0.3, 4.4, 1.4), "plank_dark", M((x, 0, 2.6)))
    for y in (-1.6, 1.6):  # handles
        g.add(box(4.5, 0.3, 0.3), "plank_dark", M((-4.6, y, 2.6), (0, 0.12, 0)))
    for y in (-2.6, 2.6):  # wheels: rim, hub, spokes
        g.add(cyl(10, 1.9, 1.9, 0.35), "plank_dark", M((1.0, y - 0.17, 1.9), (math.pi / 2, 0, 0)))
        g.add(cyl(6, 0.5, 0.5, 0.6), "metal", M((1.0, y - 0.3, 1.9), (math.pi / 2, 0, 0)))
        for k in range(3):
            g.add(box(0.2, 0.2, 3.4), "plank", M((1.0, y, 0.2 + 1.7), (0, k * math.pi / 3, 0)) @ M((0, 0, -1.7)))
    g.add(box(0.3, 0.3, 2.2), "plank_dark", M((-2.8, 0, 0)))  # prop leg
    for k in range(14):  # the load
        col, r = rng.choice(VEG)
        g.blob(rng, (rng.uniform(-2.2, 3.4), rng.uniform(-1.6, 1.6), 2.9 + rng.uniform(0, 0.9)), r, col, sub=1, lump=0.2)
    return g
