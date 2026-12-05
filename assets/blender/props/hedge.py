"""Trimmed garden hedge, 8 long, with a few flowers peeking out. 8 x 3 x 2."""
from geo import Geo, M, box


def build(rng):
    g = Geo()
    g.add(box(7.6, 1.8, 2.6), lambda vs: rng.choice(["leaf", "leaf", "leaf_dark"]))
    for k in range(4):
        g.blob(rng, (-3 + k * 2, rng.uniform(-0.2, 0.2), 2.5), 1.2, rng.choice(["leaf", "leaf_bright"]), (1, 0.8, 0.5), sub=1, lump=0.1)
    for k in range(5):
        g.blob(rng, (rng.uniform(-3.4, 3.4), -0.95, rng.uniform(1.0, 2.6)), 0.3, rng.choice(["flower_white", "flower_pink", "flower_yellow"]), sub=1)
    return g
