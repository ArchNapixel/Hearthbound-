"""River water surface: a flat capsule at WATER_Y over the carved bed (the carve itself is in
terrain.height). Exported as its own mesh so Roblox can make it translucent."""
import math

from geo import Geo
from vale.terrain import WATER_Y


def water(V):
    r = V.river
    hw = r["w"] / 2 + 9  # covers the meander + uneven banks; the banks hide the overlap
    y0, y1 = r["y0"] + r["w"] / 2, r["y1"] - r["w"] / 2
    vs = []
    for i in range(13):  # north cap, then south cap, CCW from above
        a = i / 12 * math.pi
        vs.append((r["x"] + math.cos(a) * hw, y1 + math.sin(a) * hw, WATER_Y))
    for i in range(13):
        a = math.pi + i / 12 * math.pi
        vs.append((r["x"] + math.cos(a) * hw, y0 + math.sin(a) * hw, WATER_Y))
    return Geo().add((vs, [tuple(range(len(vs)))]), "river_water")
