"""Old Whisperwood tree with wild beehives hanging from its branches. ~28 studs."""
import math

from geo import Geo, M, by_height, cyl, tube


def build(rng):
    g = Geo()
    g.add(tube([(0, 0, -0.3), (0.4, 0.2, 7), (0, 0, 14)], [2.2, 1.6, 1.2], 8), "bark_dark")
    for a, h in ((0.3, 11), (3.3, 12)):
        tip = (math.cos(a) * 6, math.sin(a) * 6, h + 3)
        g.add(tube([(0, 0, h), tip], [0.7, 0.4], 5), "bark")
        for k, (r, z) in enumerate(((0.9, -1.2), (1.3, -2.2), (1.2, -3.2), (0.8, -4.0))):
            g.add(cyl(8, r, r, 0.9), "honey" if k % 2 == 0 else "hay_dark", M((tip[0] * 0.85, tip[1] * 0.85, tip[2] + z)))
    leaf = by_height(14, 29, ["forest_dark", "forest", "forest", "forest_light"])
    g.blob(rng, (0, 0, 21), 6.5, leaf, (1, 1, 0.8))
    for a in (1.6, 4.8):
        g.blob(rng, (math.cos(a) * 4.5, math.sin(a) * 4.5, 18), 4.2, leaf)
    return g
