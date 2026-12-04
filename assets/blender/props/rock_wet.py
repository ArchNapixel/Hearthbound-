"""Wet dark rock for the shallows; mostly under the waterline."""
from geo import Geo, by_height


def build(rng):
    return Geo().blob(rng, (0, 0, 0), 2.2, by_height(-1.5, 1.6, ["stone_wet", "stone_wet", "stone_dark"]), (1.3, 1, 0.7), lump=0.25)
