"""Ember-crest banner on a pole: red cloth, gold trim, glowing ember (-> Neon). 3 x 16 x 1."""
from geo import OCTA, Geo, M, box, cyl, prism
from hub.landmarks import ccw


def build(rng):
    g = Geo().add(cyl(6, 0.8, 0.7, 0.6), "stone")
    g.add(cyl(6, 0.25, 0.2, 15.4), "metal", M((0, 0, 0.6)))
    g.add(OCTA, "sq_gold", M((0, 0, 16.2), s=0.5))
    g.add(box(3.4, 0.3, 0.3), "metal", M((1.3, 0, 14.8)))
    g.add(prism(ccw([(0, 6.8), (2.8, 6.8), (2.8, 14.6), (0, 14.6)]), -0.1, 0.1), "banner")
    g.add(prism(ccw([(0, 5.8), (1.4, 6.8), (0, 6.8)]), -0.1, 0.1), "banner")
    g.add(prism(ccw([(1.4, 6.8), (2.8, 5.8), (2.8, 6.8)]), -0.1, 0.1), "banner")
    g.add(box(2.8, 0.3, 0.5), "sq_gold", M((1.4, 0, 13.6)))
    g.add(OCTA, "glow_fire", M((1.4, -0.15, 10.4), s=(0.9, 0.25, 1.4)))
    g.add(OCTA, "sq_gold", M((1.4, -0.12, 10.4), s=(1.2, 0.2, 1.8)))
    return g
