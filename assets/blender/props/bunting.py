"""A sagging string of flags, 20 long, ends at the origin height + 2 (the scatter hangs it at the right
height between two posts or eaves). Flags hang below the string in alternating bright colours."""
import math

from geo import Geo, M, prism, tube
from hub.landmarks import ccw

COLS = ["banner", "awning_gold", "roof_teal", "flower_blue", "sq_cream", "roof_plum", "flower_orange"]


def build(rng):
    g = Geo()
    z = lambda x: 2.0 - 1.0 * math.cos(x / 10 * math.pi / 2)  # noqa: E731  (2 at the ends, 1 in the middle)
    xs = [-10 + i * 2.5 for i in range(9)]
    g.add(tube([(x, 0, z(x)) for x in xs], [0.06] * len(xs), 3), "rope")
    for k in range(12):
        x = -9.2 + k * 1.67
        top = z(x)
        g.add(prism(ccw([(-0.6, top), (0.6, top), (0, top - 1.3)]), -0.05, 0.05), COLS[k % len(COLS)], M((x, 0, 0)))
    return g
