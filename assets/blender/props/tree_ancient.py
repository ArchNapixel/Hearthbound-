"""Old Grove ancient tree: huge twisted trunk, exposed arching roots, dark wide canopy. ~45 studs."""
import math

from geo import Geo, by_height, tube


def build(rng):
    g = Geo()
    bark = by_height(0, 26, ["moss_grove", "bark_ancient", "bark_ancient", "bark_ancient"])
    pts = [(math.cos(k * 0.9) * 1.2, math.sin(k * 0.9) * 1.2, k * 4.5) for k in range(6)]
    g.add(tube(pts, [5.5, 4.4, 3.8, 3.4, 3.0, 2.6], 9), bark)
    for i in range(6):
        a = i / 6 * math.tau + rng.uniform(-0.25, 0.25)
        r = rng.uniform(9, 12)
        c, s = math.cos(a), math.sin(a)
        g.add(tube([(c * 3, s * 3, 4), (c * r * 0.55, s * r * 0.55, 3.2), (c * r, s * r, -0.6)], [1.9, 1.3, 0.8], 6), bark)
    for i, a in enumerate((0.6, 2.7, 4.6)):
        tip = (math.cos(a) * 11, math.sin(a) * 11, 33 + i * 2)
        g.add(tube([(0, 0, 20 + i * 2), (math.cos(a) * 5, math.sin(a) * 5, 27 + i * 2), tip], [1.8, 1.2, 0.7], 6), "bark_ancient")
        g.blob(rng, tip, 7.5, by_height(28, 46, ["ancient_dark", "ancient", "ancient_light"]), (1, 1, 0.7))
    g.blob(rng, (0, 0, 39), 9, by_height(32, 48, ["ancient_dark", "ancient", "ancient_light"]), (1.1, 1.1, 0.6))
    return g
