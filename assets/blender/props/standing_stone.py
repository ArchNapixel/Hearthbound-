"""Standing stone: tall weathered slab, mossy foot. ~9 studs."""
from geo import Geo, M, by_height, cyl, lumpy


def build(rng):
    v, f = cyl(5, 1.6, 1.0, 9)
    v = [(x * 1.4, y * 0.8, z) for x, y, z in lumpy(v, rng, 0.12)]
    return Geo().add((v, f), by_height(-0.5, 9, ["moss_grove", "stone_grove", "stone_grove", "stone_grove_dark"]), M((0, 0, -0.5), (0.05, 0.04, 0)))
