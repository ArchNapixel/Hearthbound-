"""Old Grove's still black lake: flat dark surface at WATER_Y over the carved bowl (terrain.height)."""
import math

from geo import Geo
from vale.terrain import WATER_Y


def water(V):
    (cx, cy), r = V.lake
    vs = [(cx + math.cos(i / 32 * math.tau) * (r + 6), cy + math.sin(i / 32 * math.tau) * (r + 6), WATER_Y) for i in range(32)]
    return Geo().add((vs, [tuple(range(32))]), "lake_water")
