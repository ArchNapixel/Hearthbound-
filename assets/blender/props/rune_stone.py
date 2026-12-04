"""Rune stone (Old Grove accent): standing stone with pale teal glowing runes (-> Neon)."""
from geo import Geo, M, box, by_height, cyl, lumpy


def build(rng):
    v, f = cyl(5, 1.5, 1.0, 8)
    v = [(x * 1.4, y * 0.8, z) for x, y, z in lumpy(v, rng, 0.1)]
    g = Geo().add((v, f), by_height(-0.5, 8, ["moss_grove", "stone_grove_dark", "stone_grove_dark"]), M((0, 0, -0.5)))
    for z, w, h in ((5.4, 1.3, 0.3), (4.5, 0.3, 1.5), (3.3, 1.1, 0.3), (2.4, 0.3, 1.1), (1.8, 0.9, 0.3)):
        for side in (-1, 1):
            g.add(box(w, 0.12, h), "glow_rune", M((rng.uniform(-0.2, 0.2), side * (0.85 - z * 0.03), z)))
    return g
