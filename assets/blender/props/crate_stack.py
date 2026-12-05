"""Two or three wooden crates with darker edge boards, one stamped with a coloured mark. ~5 x 5 x 4."""
from geo import Geo, M, box


def crate(g, x, y, z, s, rot, mark=None):
    g.add(box(s, s, s), "plank", M((x, y, z), (0, 0, rot)))
    for dz in (0, s - 0.3):
        g.add(box(s + 0.1, s + 0.1, 0.3), "plank_dark", M((x, y, z + dz), (0, 0, rot)))
    if mark:
        g.add(box(s * 0.4, 0.1, s * 0.4), mark, M((x, y, z + s * 0.3), (0, 0, rot)) @ M((0, -s / 2 - 0.05, 0)))


def build(rng):
    g = Geo()
    crate(g, -1.2, 0, 0, 2.4, rng.uniform(-0.1, 0.1), "banner")
    crate(g, 1.3, 0.3, 0, 2.2, rng.uniform(-0.2, 0.2))
    if rng.random() < 0.7:
        crate(g, -0.6, 0.1, 2.4, 1.8, rng.uniform(-0.3, 0.3), "roof_teal")
    return g
