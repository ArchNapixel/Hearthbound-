"""Build entry point, used by the live-reload add-on and the CLI:
  blender --background --python assets/blender/lib/build.py -- vale|all|<zone>|<landmark>|<prop>|calibrate

  vale        build the whole map, export FBX + vale_scatter.json / vale_landmarks.json / vale_assets.json,
              render a top-down overview
  all         vale + every zone's previews (top-down + three 3/4 views) + an asset contact sheet
  <zone>      build one zone and render its previews (no export)
  <landmark>  / <prop>: build it at the origin, export its FBX, render a preview
Builders only ever create objects inside the collection they are handed ("Generated")."""
import importlib
import json
import math
import os
import random
import sys

import bpy

LIB = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.dirname(LIB)
for p in (LIB, BLENDER_DIR):
    if p not in sys.path:
        sys.path.insert(0, p)

import export  # noqa: E402
import layout  # noqa: E402
import palette  # noqa: E402
import render  # noqa: E402
from vale import build_vale, landmarks  # noqa: E402
from vale.terrain import Vale  # noqa: E402

GENERATED = "Generated"
PROP_TRIS, LANDMARK_TRIS, TILE_TRIS = 2000, 5000, 10000


def prop_names():
    d = os.path.join(BLENDER_DIR, "props")
    return sorted(f[:-3] for f in os.listdir(d) if f.endswith(".py") and not f.startswith("_"))


def zone_names():
    return [z["id"] for z in layout.load()["zones"]] if os.path.exists(layout.PATH) else []


def targets():
    """Dropdown / CLI targets: whole Vale, each zone, each prop, each landmark. Landmarks go last:
    the add-on's pre-load list stops before them, and Blender stores the choice by position."""
    return ["vale"] + zone_names() + prop_names() + list(landmarks.BUILDERS)


def asset_parts(name, V):
    """[(object name, Geo)] for a prop or landmark, budget-checked."""
    rng = random.Random(name)
    if name in landmarks.BUILDERS:
        res, budget = landmarks.BUILDERS[name](V, rng), LANDMARK_TRIS
    else:
        res, budget = importlib.import_module("props." + name).build(rng), PROP_TRIS
    parts = res if isinstance(res, list) else [(name, res)]
    n = sum(g.tris() for _, g in parts)
    if n > budget:
        raise ValueError("%s: %d triangles (limit %d)" % (name, n, budget))
    return parts


def make_asset(name, lib, V):
    c = bpy.data.collections.new("A_" + name)
    lib.children.link(c)
    for objname, g in asset_parts(name, V):
        g.objects(c, objname)
    return c


def build(target, coll):
    """Live-view entry: build target into coll. Returns a status line."""
    palette.material()  # refresh the palette image (it may have changed)
    data = layout.load()
    if target == "vale" or target in data["vale"]["zones"]:
        out = build_vale.build(coll, data, None if target == "vale" else target, make_asset)
        return "%s: %s" % (target, build_vale.summary(out))
    if target in landmarks.BUILDERS or target in prop_names():
        objs = [o for objname, g in asset_parts(target, Vale(data)) for o in g.objects(coll, objname)]
        return "%s: %d triangles" % (target, sum(export.tris(o) for o in objs))
    raise ValueError("unknown target %r, have: %s" % (target, ", ".join(targets())))


# --- headless ----------------------------------------------------------------------------------------
def to_world(V, x, y, z):
    ox, oy, oz = V.data["vale"]["origin"]
    return round(x + ox, 2), round(z + oy, 2), round(-y + oz, 2)


def write_json(name, data):
    path = os.path.join(export.OUT, name)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=0, separators=(",", ":"))
    print("wrote", path)


def export_vale(out):
    V = out["V"]
    manifest = {}
    export.check(out["tiles"] + out["borders"] + out["water"], TILE_TRIS)
    for objs, name in ((out["tiles"], "Vale_Tiles"), (out["borders"], "Vale_Border"), (out["water"], "Vale_Water")):
        export.export_fbx(objs, name)
        manifest.update({o.name: {**export.info(o), "file": name, "frame": "vale_origin"} for o in objs})
    lib = next(c for c in bpy.data.collections if c.name.startswith(build_vale.LIB))
    build_vale._layer(bpy.context.view_layer.layer_collection, lib).exclude = False  # selectable for export
    for name, c in out["lib"].items():
        objs = list(c.objects)
        export.export_fbx(objs, name)
        manifest.update({o.name: {**export.info(o), "file": name, "frame": "asset"} for o in objs})
    build_vale._layer(bpy.context.view_layer.layer_collection, lib).exclude = True
    write_json("vale_assets.json", manifest)
    write_json("vale_scatter.json", [
        dict(zip(("x", "y", "z"), to_world(V, x, y, z)), asset=a, rotY=round(math.degrees(r) % 360, 1), scale=round(s, 3))
        for a, x, y, z, r, s in out["scatter"]])
    write_json("vale_landmarks.json", [
        dict(zip(("x", "y", "z"), to_world(V, x, y, z)), asset=a, rotY=round(math.degrees(r) % 360, 1))
        for a, x, y, z, r in out["landmarks"]])

    # Compact copy for the game (Rojo turns it into a ModuleScript ValeBuilder requires).
    # bounds: one box per registry asset (all its parts), Roblox axes, in its own frame
    # (tiles/borders/water: Vale-origin space; props/landmarks: origin = base centre).
    bounds = {}
    groups = [(out["tiles"], "Vale_Tiles"), (out["borders"], "Vale_Border"), (out["water"], "Vale_Water")]
    for objs, key in groups + [(list(c.objects), n) for n, c in out["lib"].items()]:  # one box per uploaded Model
        for o in objs:
            e = export.info(o)
            b = bounds.setdefault(key, e["min"] + e["max"])
            bounds[key] = [min(b[k], e["min"][k]) for k in range(3)] + [max(b[3 + k], e["max"][k]) for k in range(3)]
    # Rows are numbers only (asset = 1-based index into `assets`): Luau type-checks this module.
    names = sorted({a for a, *_ in out["landmarks"]} | {a for a, *_ in out["scatter"]})
    idx = {n: i + 1 for i, n in enumerate(names)}
    used = {o.name.split("__", 1)[1] for objs, _ in groups for o in objs if "__" in o.name}
    art = {
        "origin": V.data["vale"]["origin"],
        "colors": {n: list(palette.RGB[n]) for n in sorted(used)},  # solid colours of the ground pieces
        "bounds": bounds,
        "assets": names,
        "landmarks": [[idx[a], *to_world(V, x, y, z), round(math.degrees(r) % 360, 1)] for a, x, y, z, r in out["landmarks"]],
        "scatter": [[idx[a], *to_world(V, x, y, z), round(math.degrees(r) % 360, 1), round(s, 3)] for a, x, y, z, r, s in out["scatter"]],
    }
    path = os.path.join(export.ROOT, "src", "server", "Data", "ValeArt.json")
    with open(path, "w", encoding="utf-8") as f:
        json.dump(art, f, separators=(",", ":"))
    print("wrote", path)


def main(target):
    if target == "calibrate":
        return calibrate()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    coll = bpy.data.collections.new(GENERATED)
    bpy.context.scene.collection.children.link(coll)
    palette.material()
    data = layout.load()
    render.setup()
    if target in landmarks.BUILDERS or target in prop_names():
        objs = [o for n, g in asset_parts(target, Vale(data)) for o in g.objects(coll, n)]
        export.export_fbx(objs, target)
        r = max(max(abs(c) for c in o.dimensions) for o in objs)
        render.shot("asset_" + target, (r * 1.3, -r * 1.6, r * 0.9), (0, 0, r * 0.3), lens=35)
        return
    zone = target if target in data["vale"]["zones"] else None
    if zone is None and target not in ("vale", "all"):
        sys.exit("unknown target %r, have: all, %s" % (target, ", ".join(targets())))
    out = build_vale.build(coll, data, zone, make_asset)
    print("built", target, build_vale.summary(out))
    V = out["V"]
    if zone:
        render.zone(V, zone)
        return
    print("walkable check: %d points flat at y = 0" % V.check_walkable())
    export_vale(out)
    render.top(V, "vale_top", -1100, -1100, 1100, 1100)
    if target == "all":
        for z in V.zones:
            render.zone(V, z)
        lib = {**out["lib"]}
        names = list(landmarks.BUILDERS) + prop_names()
        lib_coll = next(c for c in bpy.data.collections if c.name.startswith(build_vale.LIB))

        def inst(n, x, y):
            if n not in lib:
                lib[n] = make_asset(n, lib_coll, V)
            build_vale.instance(coll, lib[n], "sheet_" + n, x, y, V.height(x, y) if abs(x) < 1000 else 0, 0.0, 1.0)

        render.sheet(V, names, inst)


def calibrate():
    """1x1x1 cube + axis block 4 (X) x 2 (up) x 1. In Studio: Calib_Cube 1,1,1 and the block 4,2,1."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0.5))
    cube = bpy.context.active_object
    cube.name = "Calib_Cube"
    bpy.ops.mesh.primitive_cube_add(size=1, location=(4, 0, 1))
    axis = bpy.context.active_object
    axis.name = "Calib_AxisX4_Up2_Z1"
    axis.scale = (4, 1, 2)
    export.export_fbx([cube, axis], "calib_cube")


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    main(args[0] if args else "vale")
