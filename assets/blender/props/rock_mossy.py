"""Moss-covered boulder (Whisperwood / Old Grove)."""
from geo import Geo, by_height


def build(rng):
    col = by_height(-0.5, 5.5, ["stone_dark", "stone_dark", "moss_dark", "moss"])
    g = Geo().blob(rng, (0, 0, 1.8), 3.4, col, (1.2, 1, 0.75), lump=0.22)
    return g.blob(rng, (-2.6, 1.6, 0.6), 1.5, col, lump=0.25)
