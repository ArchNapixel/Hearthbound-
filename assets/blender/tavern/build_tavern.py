"""Builds the player tavern kit (tavern/kit.py) and assembles the default tavern from
data/tavern_layout.json (written from Data/TavernLayout.luau by tools/export_layout), on a 120 x 120 plot.

Tavern-local Roblox (x, y, z) -> Blender (x, -z, y). A piece with layout rot r is turned r + 180 degrees
about Z: Studio's importer turns the geometry half a turn (ArtPlacer.IMPORT_TURN), so this is how it
will stand in the game. Pieces without a builder yet are skipped and listed."""
import json
import math
import os

from geo import M, Geo, box
from tavern import kit, stations
from vale import build_vale

PATH = os.path.join(os.path.dirname(__file__), "..", "data", "tavern_layout.json")
SHELL_ONLY = ("Roof", "Upper", "Corner", "Dormer", "Chimney")  # hidden in the cutaway render


def load():
    with open(PATH, encoding="utf-8") as f:
        return json.load(f)["tavern"]


def build(coll, make_asset):
    """make_asset(name, lib) -> collection. Returns {lib, placed, skipped}."""
    data = load()
    lib = build_vale.library(coll)
    out = {"lib": {}, "placed": [], "skipped": set()}
    for e in data["list"]:
        name = e["piece"]
        if name not in kit.BUILDERS:
            out["skipped"].add(name)
            continue
        if name not in out["lib"]:
            out["lib"][name] = make_asset(name, lib)
        z = 1 + data["STOREY"] * e["storey"]
        o = build_vale.instance(coll, out["lib"][name], name, e["x"], -e["z"], z, math.radians(e["rot"]) + math.pi, 1.0)
        out["placed"].append(o)
    for i in range(4):  # dining tables + chairs (TavernBuilder.tableAt; the count follows the seat upgrades)
        x, z = -24 + i * 14, -4
        for name, dz in (("DiningTable", 0), ("Chair", -5)):
            if name not in out["lib"]:
                out["lib"][name] = make_asset(name, lib)
            out["placed"].append(build_vale.instance(coll, out["lib"][name], name, x, -(z + dz), 1, math.pi, 1.0))
    out["stations"] = {}
    for name, x, z, rot in stations.PLACES:  # stations front -y = the cook side (Roblox -Z), hence the half turn
        if name not in out["stations"]:
            out["stations"][name] = make_asset(name, lib)
        out["placed"].append(build_vale.instance(coll, out["stations"][name], name, x, -z, 1, math.radians(rot) + math.pi, 1.0))
    for name in stations.BUILDERS:
        if name not in out["stations"]:
            out["stations"][name] = make_asset(name, lib)
    for name in kit.BUILDERS:  # every piece gets exported, placed or not
        if name not in out["lib"]:
            out["lib"][name] = make_asset(name, lib)
    # The east yard gate (PlotService): plot z 18 = tavern z 12, x 51. Symmetric, so no turn.
    out["placed"].append(build_vale.instance(coll, out["lib"]["YardGate"], "YardGate", 51, -12, 0, 0.0, 1.0))
    g = Geo()
    g.add(box(120, 120, 0.6), "hubgrass_2", M((0, 6, 0)))  # the plot lot (tavern set back 6 from its centre; street at +Y)
    g.add(box(14, 30, 0.05), "path_0", M((0, 51, 0.6)))  # front path, door to the street
    g.objects(coll, "TavernPlot")
    return out


def summary(out):
    return "%d pieces placed (%d kinds); skipped (no model yet): %s" % (
        len(out["placed"]), len(out["lib"]), ", ".join(sorted(out["skipped"])) or "none")
