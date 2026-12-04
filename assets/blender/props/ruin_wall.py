"""Broken ruin wall: stacked blocks with a jagged mossy top. ~10 studs long."""
from geo import Geo, M, box


def build(rng):
    g = Geo()
    heights = [5.5, 6.5, 4.5, 3.0, 4.0, 2.0, 1.2]
    for i, top in enumerate(heights):
        x = -4.5 + i * 1.5
        z = 0
        while z < top:
            h = rng.uniform(0.9, 1.3)
            col = "moss_grove" if z + h >= top else rng.choice(["stone_grove", "stone_grove", "stone_grove_dark"])
            g.add(box(1.45, 1.6, min(h, top - z + 0.2)), col, M((x, rng.uniform(-0.08, 0.08), z - 0.3)))
            z += h
    g.add(box(1.5, 1.3, 1.0), "stone_grove_dark", M((6.5, 1.5, -0.3), (0.2, 0.1, 0.6)))
    return g
