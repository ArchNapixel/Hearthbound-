"""Iron brazier on a tripod with a glowing fire, 6 high."""
import math

from geo import OCTA, Geo, M, box, cyl, mixed, tube


def wheel(g, x, y, z, r, t=0.5):
    g.add(cyl(10, r, r, t), "plank_dark", M((x - t / 2, y, z), (0, math.pi / 2, 0)))
    g.add(cyl(6, r * 0.28, r * 0.28, t + 0.3), "metal", M((x - t / 2 - 0.15, y, z), (0, math.pi / 2, 0)))


def build(rng):
    g = Geo()
    for k in range(3):
        a = k / 3 * math.tau
        g.add(box(0.4, 0.4, 3.4), "metal", M((math.cos(a) * 0.9, math.sin(a) * 0.9, 0), (math.sin(a) * 0.25, -math.cos(a) * 0.25, 0)))
    g.add(cyl(8, 1.9, 1.0, 1.4), "metal", M((0, 0, 3.2)))
    g.add(cyl(8, 2.0, 2.0, 0.25), "metal", M((0, 0, 4.5)))
    g.blob(rng, (0, 0, 5.0), 1.3, "glow_fire", (1, 1, 0.9), sub=1, lump=0.1)
    return g
