"""Flower box: painted planter heaped with bright flowers and leaves. 6 x 2 x 2."""
from geo import Geo, M, box

COLS = ["flower_pink", "flower_yellow", "flower_blue", "flower_orange", "flower_white", "roof_plum"]


def build(rng):
    g = Geo().add(box(6, 1.8, 1.1), rng.choice(["roof_teal", "plank_dark", "sq_terracotta"]))
    g.add(box(6.3, 2.1, 0.25), "plank", M((0, 0, 1.1)))
    for k in range(5):
        g.blob(rng, (-2.4 + k * 1.2, rng.uniform(-0.3, 0.3), 1.4), 0.75, rng.choice(["leaf", "leaf_bright"]), (1, 1, 0.7), sub=1)
    for k in range(7):
        g.blob(rng, (-2.6 + k * 0.87, rng.uniform(-0.5, 0.5), 1.9 + rng.uniform(0, 0.3)), 0.4, rng.choice(COLS), sub=1)
    return g
