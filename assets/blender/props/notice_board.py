"""Notice board: plank board on two posts with a small roof, pinned notices in bright paper. Front -Y. 8 x 8 x 2."""
import math

from geo import Geo, M, box, prism
from hub.landmarks import ccw

PAPER = ["white", "sq_cream", "plaster_yellow", "plaster_peach", "flower_blue"]


def build(rng):
    g = Geo()
    for x in (-3.6, 3.6):
        g.add(box(0.6, 0.6, 7), "timber", M((x, 0, 0)))
    g.add(box(7, 0.5, 4.2), "plank", M((0, 0, 2.4)))
    g.add(box(7.4, 0.7, 0.4), "timber", M((0, 0, 2.2)))
    for s in (-1, 1):
        g.add(prism(ccw([(0, 8), (s * 1.3, 7.0), (s * 1.3, 7.3), (0, 8.3)]), -4.4, 4.4), "roof_tile", M(r=(0, 0, math.pi / 2)))
    for k in range(7):
        w, h = rng.uniform(1.0, 1.8), rng.uniform(1.0, 1.6)
        g.add(box(w, 0.1, h), rng.choice(PAPER), M((rng.uniform(-2.6, 2.6), -0.3, rng.uniform(2.7, 5.6 - h)), (0, rng.uniform(-0.15, 0.15), 0)))
    for k in range(4):  # red pins
        g.add(box(0.25, 0.2, 0.25), "banner", M((-2.4 + k * 1.6, -0.4, 5.4)))
    return g
