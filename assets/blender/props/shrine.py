"""Small forgotten forest shrine: mossy plinth, roofed niche, offering bowl and a glowing candle. ~6 studs."""
from geo import Geo, M, box, by_height, cyl


def build(rng):
    stone = by_height(0, 6, ["stone_dark", "stone", "stone", "moss"])
    g = Geo()
    g.add(box(4.2, 3.2, 0.6), "stone_dark")
    g.add(box(3.4, 2.6, 1.6), stone, M((0, 0, 0.6)))
    for x in (-1.3, 1.3):
        g.add(box(0.6, 0.6, 2.4), stone, M((x, 0.8, 2.2)))
    g.add(box(3.4, 2.4, 0.3), "stone", M((0, 0.5, 2.2)))
    g.add(box(4.0, 2.6, 0.5), "moss", M((0, 0.6, 4.6), (0.08, 0, 0)))
    g.add(box(3.0, 1.8, 0.5), "moss_dark", M((0, 0.6, 5.1), (0.08, 0, 0)))
    g.add(cyl(8, 0.6, 0.4, 0.3), "stone_light", M((-0.4, 0.3, 2.5)))
    g.add(cyl(6, 0.18, 0.18, 0.7), "stem", M((0.6, 0.4, 2.5)))
    g.add(cyl(5, 0.14, 0, 0.35), "glow_lantern", M((0.6, 0.4, 3.2)))
    return g
