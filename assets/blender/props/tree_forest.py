"""Whisperwood oak: tall, darker stacked canopy that leaves the trunk readable. ~31 studs."""
import math

from geo import Geo, by_height, cyl, tube


def build(rng):
    g = Geo()
    g.add(cyl(7, 1.8, 1.1, 16), "bark_dark")
    for a in (0.2, 1.9, 3.5, 5.0):
        g.add(tube([(math.cos(a) * 1.2, math.sin(a) * 1.2, 1.5), (math.cos(a) * 3.2, math.sin(a) * 3.2, -0.2)], [0.8, 0.35], 5), "bark_dark")
    for a, h in ((0.5, 12), (2.6, 14), (4.4, 13)):
        g.add(tube([(0, 0, h), (math.cos(a) * 4, math.sin(a) * 4, h + 4)], [0.6, 0.3], 5), "bark")
    leaf = by_height(14, 32, ["forest_dark", "forest_dark", "forest", "forest_light"])
    g.blob(rng, (0, 0, 25), 6, leaf, (1, 1, 0.9))
    g.blob(rng, (0.5, -0.5, 29), 4, leaf)
    for a in (0.5, 2.6, 4.4):
        g.blob(rng, (math.cos(a) * 4.5, math.sin(a) * 4.5, 19.5 + rng.uniform(0, 2)), 4.6, leaf, (1, 1, 0.8))
    return g
