"""Hub lamp post: iron post on a stone foot, scrolled arm, warm lantern (-> Neon), gold finial. 12 high."""
import math

from geo import OCTA, Geo, M, box, cyl, tube
from hub.landmarks import lantern


def build(rng):
    g = Geo().add(cyl(6, 0.9, 0.8, 0.8), "stone")
    g.add(cyl(6, 0.3, 0.22, 10.4), "metal", M((0, 0, 0.8)))
    g.add(cyl(6, 0.45, 0.45, 0.4), "sq_gold", M((0, 0, 3)))
    g.add(tube([(0, 0, 10.4), (0.6, 0, 11.0), (1.2, 0, 10.8), (1.3, 0, 10.2)], [0.12] * 4, 4), "metal")
    lantern(g, 1.3, 0, 8.6, 1.3)
    g.add(OCTA, "sq_gold", M((0, 0, 11.4), s=0.35))
    g.add(cyl(6, 0.7, 0.5, 0.5), "plank_dark", M((-0.9, 0, 6.5)))  # little hanging flower basket
    for k in range(3):
        a = k / 3 * math.tau
        g.blob(rng, (-0.9 + math.cos(a) * 0.4, math.sin(a) * 0.4, 7.1), 0.4, rng.choice(["flower_pink", "flower_yellow", "flower_blue"]), sub=1)
    g.add(box(0.12, 0.12, 0.6), "metal", M((-0.9, 0, 7.0)))
    return g
