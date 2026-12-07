"""Build entry point, used by the live-reload add-on and the CLI:
  blender --background --python assets/blender/lib/build.py -- vale|all|hub|<zone>|<landmark>|<prop>|calibrate

  vale        build the whole map, export FBX + vale_scatter.json / vale_landmarks.json / vale_assets.json,
              render a top-down overview
  all         vale + every zone's previews (top-down + three 3/4 views) + an asset contact sheet
  hub         build Emberhollow from hub_layout.json, export Hub_Ground / Hub_Border FBX, render hub_top.png + views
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
import creatures  # noqa: E402
from hub import build_hub  # noqa: E402
from hub import landmarks as hub_landmarks  # noqa: E402
from hub import scatter  # noqa: E402
from tavern import build_tavern  # noqa: E402
from tavern import kit as tavern_kit  # noqa: E402
from tavern import interior as tavern_interior  # noqa: E402
from tavern import stations as tavern_stations  # noqa: E402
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
    return (["vale", "hub", "tavern"] + zone_names() + prop_names() + list(landmarks.BUILDERS) + list(hub_landmarks.BUILDERS)
            + list(tavern_kit.BUILDERS) + list(tavern_stations.BUILDERS) + list(creatures.BUILDERS) + ["creatures"])


def asset_parts(name, V):
    """[(object name, Geo)] for a prop or landmark, budget-checked."""
    rng = random.Random(name)
    if name in landmarks.BUILDERS:
        res, budget = landmarks.BUILDERS[name](V, rng), LANDMARK_TRIS
    elif name in hub_landmarks.BUILDERS:
        fn, budget = hub_landmarks.BUILDERS[name]
        res = fn(rng)
    elif name in tavern_kit.BUILDERS:
        fn, budget = tavern_kit.BUILDERS[name]
        res = fn(rng)
    elif name in tavern_stations.BUILDERS:
        fn, budget = tavern_stations.BUILDERS[name]
        res = fn(rng)
    elif name in creatures.BUILDERS:
        fn, budget = creatures.BUILDERS[name]
        res = fn()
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
    if target == "hub":
        return "hub: " + build_hub.summary(build_hub.build(coll, layout.load_hub(), lambda n, lib: make_asset(n, lib, None)))
    if target == "tavern":
        return "tavern: " + build_tavern.summary(build_tavern.build(coll, lambda n, lib: make_asset(n, lib, None)))
    data = layout.load()
    if target == "vale" or target in data["vale"]["zones"]:
        out = build_vale.build(coll, data, None if target == "vale" else target, make_asset)
        return "%s: %s" % (target, build_vale.summary(out))
    if target in hub_landmarks.BUILDERS or target in tavern_kit.BUILDERS or target in tavern_stations.BUILDERS:
        objs = [o for objname, g in asset_parts(target, None) for o in g.objects(coll, objname)]
        return "%s: %d triangles" % (target, sum(export.tris(o) for o in objs))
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


def export_lib(lib_assets, prefix=""):
    """Export each library asset (prop / landmark, all its parts) as its own FBX. Returns manifest rows."""
    manifest = {}
    lib = next(c for c in bpy.data.collections if c.name.startswith(build_vale.LIB))
    build_vale._layer(bpy.context.view_layer.layer_collection, lib).exclude = False  # selectable for export
    for name, c in lib_assets.items():
        objs = list(c.objects)
        export.export_fbx(objs, prefix + name)
        manifest.update({o.name: {**export.info(o), "file": name, "frame": "asset"} for o in objs})
    build_vale._layer(bpy.context.view_layer.layer_collection, lib).exclude = True
    return manifest


def art_json(origin, groups, out, world):
    """Compact copy for the game (Rojo turns it into a ModuleScript the builder requires).
    bounds: one box per registry asset (all its parts), Roblox axes, in its own frame
    (ground groups: map-origin space; props/landmarks: origin = base centre).
    Rows are numbers only (asset = 1-based index into `assets`): Luau type-checks this module."""
    bounds = {}
    for objs, key in groups + [(list(c.objects), n) for n, c in out["lib"].items()]:  # one box per uploaded Model
        for o in objs:
            e = export.info(o)
            b = bounds.setdefault(key, e["min"] + e["max"])
            bounds[key] = [min(b[k], e["min"][k]) for k in range(3)] + [max(b[3 + k], e["max"][k]) for k in range(3)]
    names = sorted({a for a, *_ in out["landmarks"]} | {a for a, *_ in out["scatter"]})
    idx = {n: i + 1 for i, n in enumerate(names)}
    used = {o.name.split("__", 1)[1] for objs, _ in groups for o in objs if "__" in o.name}
    return {
        "origin": origin,
        "colors": {n: list(palette.RGB[n]) for n in sorted(used)},  # solid colours of the ground pieces
        "bounds": bounds,
        "assets": names,
        "landmarks": [[idx[a], *world(x, y, z), round(math.degrees(r) % 360, 1)] for a, x, y, z, r in out["landmarks"]],
        "scatter": [[idx[a], *world(x, y, z), round(math.degrees(r) % 360, 1), round(s, 3)] for a, x, y, z, r, s in out["scatter"]],
    }


def export_vale(out):
    V = out["V"]
    manifest = {}
    export.check(out["tiles"] + out["borders"] + out["water"], TILE_TRIS)
    for objs, name in ((out["tiles"], "Vale_Tiles"), (out["borders"], "Vale_Border"), (out["water"], "Vale_Water")):
        export.export_fbx(objs, name)
        manifest.update({o.name: {**export.info(o), "file": name, "frame": "vale_origin"} for o in objs})
    manifest.update(export_lib(out["lib"]))
    write_json("vale_assets.json", manifest)
    write_json("vale_scatter.json", [
        dict(zip(("x", "y", "z"), to_world(V, x, y, z)), asset=a, rotY=round(math.degrees(r) % 360, 1), scale=round(s, 3))
        for a, x, y, z, r, s in out["scatter"]])
    write_json("vale_landmarks.json", [
        dict(zip(("x", "y", "z"), to_world(V, x, y, z)), asset=a, rotY=round(math.degrees(r) % 360, 1))
        for a, x, y, z, r in out["landmarks"]])

    groups = [(out["tiles"], "Vale_Tiles"), (out["borders"], "Vale_Border"), (out["water"], "Vale_Water")]
    art = art_json(V.data["vale"]["origin"], groups, out, lambda x, y, z: to_world(V, x, y, z))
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
    render.setup()
    if target == "hub":
        return build_hub_target(coll)
    if target == "tavern":
        return build_tavern_target(coll)
    if target == "creatures":
        return build_creatures_target(coll)
    if target in creatures.BUILDERS:
        objs = [o for n, g in asset_parts(target, None) for o in g.objects(coll, n)]
        export.export_fbx(objs, creatures.folder(target) + "/" + target)
        r = max(max(abs(c) for c in o.dimensions) for o in objs)
        render.shot("creature_" + target, (r * 1.3, r * 1.6, r * 0.7), (0, 0, r * 0.4), lens=35)
        return
    if target in tavern_kit.BUILDERS or target in tavern_stations.BUILDERS:
        objs = [o for n, g in asset_parts(target, None) for o in g.objects(coll, n)]
        export.export_fbx(objs, (tavern_stations.folder(target) + "/" if target in tavern_stations.BUILDERS else "tavern/") + target)
        r = max(max(abs(c) for c in o.dimensions) for o in objs)
        render.shot("tavern_" + target, (r * 1.3, -r * 1.6, r * 0.9), (0, 0, r * 0.3), lens=35)
        if target in tavern_stations.BUILDERS:
            render.shot("tavern_" + target + "_front", (0, -r * 2.4, r * 0.7), (0, 0, r * 0.3), lens=35)
        return
    data = layout.load()
    if target in landmarks.BUILDERS or target in prop_names() or target in hub_landmarks.BUILDERS:
        objs = [o for n, g in asset_parts(target, None if target in hub_landmarks.BUILDERS else Vale(data)) for o in g.objects(coll, n)]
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


def build_hub_target(coll):
    out = build_hub.build(coll, layout.load_hub(), lambda n, lib: make_asset(n, lib, None))
    H = out["H"]
    print("built hub", build_hub.summary(out))
    print("walkable check: %d points flat at y = 0" % H.check_walkable())
    export.check(out["tiles"] + out["borders"], TILE_TRIS)
    for objs, name in ((out["tiles"], "Hub_Ground"), (out["borders"], "Hub_Border")):
        export.export_fbx(objs, name)
    export_lib(out["lib"])
    groups = [(out["tiles"], "Hub_Ground"), (out["borders"], "Hub_Border")]
    art = art_json([0, 0, 0], groups, out, lambda x, y, z: (round(x, 2), round(z, 2), round(-y, 2)))
    # colliders: [assetIndex, shape (1 upright cylinder, 2 tilted box), x, y, z, sizeX, sizeY, sizeZ, rotY, tilt]
    idx = {n: i + 1 for i, n in enumerate(art["assets"])}
    art["colliders"] = []
    for name, x, y, _, rot in out["landmarks"]:
        for shape, lx, ly, lz, sx, sy, sz, tilt in hub_landmarks.COLLIDERS.get(name, []):
            wx, wy = x + lx * math.cos(rot) - ly * math.sin(rot), y + lx * math.sin(rot) + ly * math.cos(rot)
            art["colliders"].append([idx[name], hub_landmarks.SHAPES[shape], round(wx, 2), lz, round(-wy, 2), sx, sy, sz,
                                     round(math.degrees(rot) % 360, 1), tilt])
    for name, shape, x, zc, y, sx, sy, sz in scatter.place.last.colliders:  # houses and skyline landmarks (hub/town.py)
        art["colliders"].append([idx[name], shape, round(x, 2), zc, round(-y, 2), round(sx, 2), round(sy, 2), round(sz, 2), 0.0, 0])
    path = os.path.join(export.ROOT, "src", "server", "Data", "HubArt.json")
    with open(path, "w", encoding="utf-8") as f:
        json.dump(art, f, separators=(",", ":"))
    print("wrote", path)
    render.top(H, "hub_top", *build_hub.bounds(H), light="FLAT")
    for name, eye, look in (("hub_view1", (6, -50), (0, 203, 14)),  # spawn, looking up the road to the Waygate
                            ("hub_view2", (45, 45), (0, -250)),  # square corner, down to the tavern street
                            ("hub_view3", (-215, -250), (60, -245)),  # tavern street from the west end
                            ("hub_view4", (-150, 240), (40, -60))):  # north-west corner over the town
        render.ground_shot(H, name, eye, look, eye_h=40 if name == "hub_view4" else 12)
    lib = {**out["lib"]}
    lib_coll = next(c for c in bpy.data.collections if c.name.startswith(build_vale.LIB))

    def inst(n, x, y):
        if n not in lib:
            lib[n] = make_asset(n, lib_coll, None)
        build_vale.instance(coll, lib[n], "sheet_" + n, x, y, 0, 0.0, 1.0)

    for name, names, step, cols in (("hub_houses", build_hub.HOUSES, 40, 3), ("hub_props", build_hub.PROPS, 14, 7)):
        x0, y0 = 6000, 2000 if name == "hub_houses" else 3000  # far from the map, one area per sheet
        for i, n in enumerate(names):
            inst(n, x0 + (i % cols) * step, y0 - (i // cols) * step)
        rows = (len(names) + cols - 1) // cols
        cx, cy = x0 + step * (cols - 1) / 2, y0 - step * (rows - 1) / 2
        span = step * cols
        render.shot(name, (cx + span * 0.3, cy - span * 0.95, span * 0.7), (cx, cy, step * 0.12), lens=35)


def build_creatures_target(coll):
    """Every monster and boss FBX (assets/out/fbx/Monsters|Bosses/<Name>.fbx) plus a contact sheet."""
    names = list(creatures.BUILDERS)
    for n in names:
        objs = [o for on, g in asset_parts(n, None) for o in g.objects(coll, on)]
        export.export_fbx(objs, creatures.folder(n) + "/" + n)
        for o in objs:
            bpy.data.objects.remove(o)
    cols = 10
    for i, n in enumerate(names):
        x, y = (i % cols) * 24 + 8000, (i // cols) * 30 + 8000
        for on, g in asset_parts(n, None):
            g.objects(coll, on, loc=(x, y, 0))
    render.shot("creatures_sheet", (8000 + cols * 12, 8000 - 150, 70), (8000 + cols * 12, 8000 + 80, 6), lens=50)
    print("built creatures:", len(names))


def build_tavern_target(coll):
    """Kit FBX files (assets/out/fbx/tavern/<piece>.fbx), the assembled default tavern, renders."""
    out = build_tavern.build(coll, lambda n, lib: make_asset(n, lib, None))
    print("built tavern", build_tavern.summary(out))
    export_lib(out["lib"], "tavern/")
    for n, c in out["stations"].items():  # fitted by AssetLoader, so no bounds; import into ServerStorage.Art/<folder>
        export_lib({n: c}, tavern_stations.folder(n) + "/")
    # bounds: each piece's box in Roblox axes (as authored, before the import turn), origin = its anchor.
    bounds = {}
    for n, c in out["lib"].items():
        infos = [export.info(o) for o in c.objects]
        bounds[n] = [min(i["min"][k] for i in infos) for k in range(3)] + [max(i["max"][k] for i in infos) for k in range(3)]
    path = os.path.join(export.ROOT, "src", "server", "Data", "TavernArt.json")
    with open(path, "w", encoding="utf-8") as f:
        json.dump({"bounds": bounds}, f, separators=(",", ":"))
    print("wrote", path)
    # The street (Roblox -Z) is Blender +Y here.
    render.shot("tavern_front", (78, 120, 46), (0, 0, 20), lens=30)
    render.shot("tavern_back", (-85, -110, 52), (0, 0, 18), lens=30)
    render.shot("tavern_street", (-18, 64, 8), (0, 20, 14), lens=26)  # a player walking up the front path
    for o in out["placed"]:
        o.hide_render = o.name.startswith(build_tavern.SHELL_ONLY) or o.name.startswith("FloorUpper")
    render.shot("tavern_cutaway", (40, 75, 95), (0, 0, 0), lens=30)  # roof, upper storey and corners off
    # Eye level inside (Roblox tavern-local (x, y, z) = Blender (x, -z, y)), roof still off for daylight.
    render.shot("tavern_dining", (30, 32, 9), (-28, 0, 4), lens=24)  # from the front-east corner toward the hearth
    render.shot("tavern_kitchen", (22, -14, 9), (-30, -30, 4), lens=24)  # from the kitchen door side toward the pantry
    for o in out["placed"]:
        o.hide_render = True
    lib_coll = next(c for c in bpy.data.collections if c.name.startswith(build_vale.LIB))
    small = [n for n in tavern_kit.BUILDERS if not n.startswith("Roof") and n not in ("Porch", "Chimney") and n not in tavern_interior.BUILDERS]
    x0, step, cols = 3000, 18, 7
    spots = [(n, x0 + (i % cols) * step, -(i // cols) * 26) for i, n in enumerate(small)]
    spots += [("RoofSlope", x0 - 20, -95), ("RoofGable", x0 + 40, -75), ("RoofRidge", x0 + 100, -85),
              ("Porch", x0 + 130, -40), ("Chimney", x0 + 150, -10)]  # big ones in a row in front
    for n, x, y in spots:
        if n not in out["lib"]:
            out["lib"][n] = make_asset(n, lib_coll, None)
        build_vale.instance(coll, out["lib"][n], "sheet_" + n, x, y, 0, 0.0, 1.0)
    render.shot("tavern_kit", (x0 + 40, -260, 110), (x0 + 40, -40, 6), lens=30)
    # Furniture sheet: hung pieces dropped to the floor so they line up.
    drop = {"Chandelier": -10, "Lantern": -12, "PotRack": -11, "HerbHang": -12, "Trophy": -10, "WallShelf": -7, "KitchenShelf": -8, "Tapestry": -4}
    x1 = 4000
    for i, n in enumerate(tavern_interior.BUILDERS):
        build_vale.instance(coll, out["lib"][n], "sheet_" + n, x1 + (i % 5) * 14, -(i // 5) * 14, drop.get(n, 0), 0.0, 1.0)
    render.shot("tavern_furniture", (x1 + 28, -95, 45), (x1 + 28, -20, 2), lens=35)
    # Station sheet, fronts (-y) to the camera; the Pass gets its own row.
    x2 = 5000
    for i, n in enumerate(n for n in tavern_stations.BUILDERS if n != "Pass"):
        build_vale.instance(coll, out["stations"][n], "sheet_" + n, x2 + (i % 5) * 12, -(i // 5) * 12, 0, 0.0, 1.0)
    build_vale.instance(coll, out["stations"]["Pass"], "sheet_Pass", x2 + 24, 14, 0, 0.0, 1.0)
    render.shot("tavern_stations", (x2 + 24, -70, 32), (x2 + 24, 0, 2), lens=35)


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
