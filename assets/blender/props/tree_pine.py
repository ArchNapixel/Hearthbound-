"""Pine: four slightly crooked tiers, dark at the bottom. ~27 studs."""
from geo import Geo, M, cyl


def build(rng):
    g = Geo()
    g.add(cyl(6, 1.1, 0.6, 7), "bark_dark")
    tiers = [(4, 7.0, 8, "pine_dark"), (9, 5.8, 7.5, "pine_dark"), (14, 4.4, 7, "pine"), (19, 3.0, 8, "pine")]
    for z, r, h, col in tiers:
        tilt = (rng.uniform(-0.06, 0.06), rng.uniform(-0.06, 0.06), rng.uniform(0, 1))
        g.add(cyl(8, r, 0, h), col, M((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), z), tilt))
    return g
