"""Fallen hollow log, mossy on top, with shelf fungi. ~10 studs long."""
import math

from geo import Geo, M, by_height, cyl


def build(rng):
    n, ro, ri, L = 10, 1.6, 1.05, 10
    v, f = [], []
    for x in (-L / 2, L / 2):
        for r in (ro, ri):
            for i in range(n):
                a = i / n * math.tau
                k = 1 + rng.uniform(-0.06, 0.06) if r == ro else 1
                v.append((x, math.cos(a) * r * k, 1.35 + math.sin(a) * r * k))
    o0, i0, o1, i1 = 0, n, 2 * n, 3 * n
    for i in range(n):
        j = (i + 1) % n
        f.append((o0 + i, o0 + j, o1 + j, o1 + i))  # outside
        f.append((i0 + j, i0 + i, i1 + i, i1 + j))  # inside, facing in
        f.append((o0 + j, o0 + i, i0 + i, i0 + j))  # end rings
        f.append((o1 + i, o1 + j, i1 + j, i1 + i))
    g = Geo().add((v, f), by_height(0, 3, ["bark_dark", "bark", "moss", "moss"]))
    for x, a in ((-2, 0.3), (1.5, 2.6), (3, 0.9)):
        g.add(cyl(6, 0.7, 0.5, 0.2), "cap_brown", M((x, math.cos(a) * 1.5, 1.35 + math.sin(a) * 1.5), (0, 0, a)))
    return g
