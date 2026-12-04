"""Small rock, half sunk."""
from geo import Geo, by_height


def build(rng):
    return Geo().blob(rng, (0, 0, 0.35), 1.3, by_height(-0.5, 1.4, ["stone_dark", "stone", "stone_light"]), (1.2, 1, 0.7), lump=0.25)
